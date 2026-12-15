#!/usr/bin/env python3
"""Sends a new Microsoft Store submission with the Microsoft Store submission
API, then commits it for certification:

- production (default): the MSIX package and the whole store listing of the
  8 languages (texts, release notes, features, search terms, screenshots
  with their captions and logos);
- production to part of the customers (--rollout PERCENT, the preprod
  level): the same, as a gradual package rollout;
- package flight (--flight ID, the Store's beta channel for a group of
  testers): the MSIX package only, as flights have no listing of their own.

With --build N (production), a gradual rollout already in progress is
handled first: when it carries build N (the preprod of that build), it is
finalized (100 % of the customers, no new certification) instead of sending
a new submission; when it carries another build, nothing is sent
(result=skipped): finalize or halt it first.

The texts come from tool/msstore_listing.py (Google Play texts plus the
Store-only fields); the images from the folder it writes (--listing), with
the screenshots of the day.

The Store accepts one pending submission per app. When one is already
pending (in certification, being published, failed and left pending, or a
draft opened in Partner Center), nothing is sent: `result=skipped` and the
reason go to $GITHUB_OUTPUT, so the pipeline opens an issue instead of
failing. Otherwise `result=published`. In a package flight, a draft
(PendingCommit) left by the API is deleted and replaced: a flight holds only
the package of the pipeline. A draft opened in Partner Center (it opens one
when a flight is created) cannot be replaced by the API: result=skipped, with
the link to it.

Environment: TENANT_ID, CLIENT_ID, CLIENT_SECRET (Microsoft Entra ID app
with the Manager role in Partner Center), PRODUCT_ID (Store ID).

Usage:
    python3 tool/msstore_submit.py --package app.msix --listing build/msstore/msstore-listing
    python3 tool/msstore_submit.py --package app.msix --listing <folder> --rollout 50 --build 120
    python3 tool/msstore_submit.py --package app.msix --listing <folder> --build 120
    python3 tool/msstore_submit.py --package app.msix --flight "<flight name or ID>"
    python3 tool/msstore_submit.py --listing build/msstore/msstore-listing --dry-run
The dry run checks the listing and the files without calling the API.
"""

import argparse
import io
import json
import os
import pathlib
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
import zipfile

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import msstore_listing  # noqa: E402

API = "https://manage.devcenter.microsoft.com/v1.0/my/"
IN_PROGRESS = {"CommitStarted", "PreProcessing", "Certification", "Release",
               "Publishing", "PendingPublication"}
FAILED = {"CommitFailed", "PreProcessingFailed", "CertificationFailed",
          "ReleaseFailed", "PublishFailed"}


def decide(status):
    """Returns (skip, message) for the status of the pending submission."""
    if status is None:
        return False, "No pending Microsoft Store submission: sending a new one."
    if status in IN_PROGRESS:
        return True, (f"A Microsoft Store submission is already in progress ({status}), "
                      "so this version is not sent. Once it is published, the next "
                      "run sends a new one. To replace it now, cancel its "
                      "certification in Partner Center and run the workflow again.")
    if status in FAILED:
        return True, (f"The pending Microsoft Store submission is in state {status}, so "
                      "this version is not sent. Open it in Partner Center to read the "
                      "report, then delete it so the next run can send a new one.")
    if status == "PendingCommit":
        return True, ("A draft submission is open in Partner Center, so this version is "
                      "not sent (it would replace the draft). Submit or delete the draft "
                      "in Partner Center; the next run then sends a new one.")
    return True, f"The pending Microsoft Store submission is in state {status}: not sent."


def manual_draft_message(product, submission_id):
    """What to do with a flight draft opened in Partner Center (the API cannot replace it)."""
    return ("The package flight has a draft submission opened in Partner Center, which the "
            "submission API cannot replace (Partner Center opens one when a flight is created). "
            "Open it, upload the MSIX of this build (artifact `windows` of its pipeline run) and "
            "select Submit to the Store, or delete it; the next promotions then go through the "
            "pipeline: https://partner.microsoft.com/dashboard/products/"
            f"{product}/submissions/{submission_id}")


def replaces_draft(status, flight):
    """Whether the pending submission is a flight draft to delete and replace."""
    return flight and status == "PendingCommit"


class Api:
    def __init__(self, tenant, client_id, secret, product):
        data = urllib.parse.urlencode({
            "grant_type": "client_credentials",
            "client_id": client_id,
            "client_secret": secret,
            "resource": "https://manage.devcenter.microsoft.com",
        }).encode()
        with urllib.request.urlopen(urllib.request.Request(
                f"https://login.microsoftonline.com/{tenant}/oauth2/token", data=data),
                timeout=60) as response:
            self.token = json.load(response)["access_token"]
        print(f"::add-mask::{self.token}")
        self.app = f"applications/{product}"

    def call(self, method, path, body=None, fail=True):
        """The JSON answer; with fail=False, None instead of exiting on an HTTP error."""
        data = json.dumps(body).encode() if body is not None else None
        request = urllib.request.Request(API + path, data=data, method=method, headers={
            "Authorization": f"Bearer {self.token}",
            "Content-Type": "application/json",
        })
        try:
            with urllib.request.urlopen(request, timeout=120) as response:
                text = response.read().decode()
        except urllib.error.HTTPError as error:
            if not fail:
                print(f"{method} {path}: HTTP {error.code}\n{error.read().decode(errors='replace')}")
                return None
            sys.exit(f"{method} {path}: HTTP {error.code}\n{error.read().decode(errors='replace')}")
        return json.loads(text) if text.strip() else {}


GUID = re.compile(r"^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$")


def match_flight(flights, wanted):
    """The ID of the package flight named or identified by `wanted`, among
    the flights listed by the API ({"flightId", "friendlyName"})."""
    if GUID.match(wanted):
        return wanted
    names = {f.get("friendlyName", "").strip().casefold(): f["flightId"] for f in flights}
    found = names.get(wanted.strip().casefold())
    if not found:
        known = ", ".join(f'"{f.get("friendlyName")}"' for f in flights) or "none"
        sys.exit(f'No package flight named "{wanted}" (flights: {known}).')
    return found


def package_builds(submission):
    """Build numbers of the packages of a submission (MSIX versions are
    major.minor.build.0, see ci.yml)."""
    builds = set()
    for package in submission.get("applicationPackages", []):
        if package.get("fileStatus") == "PendingDelete":
            continue
        parts = str(package.get("version", "")).split(".")
        if len(parts) == 4 and parts[2].isdigit():
            builds.add(int(parts[2]))
    return builds


def rollout_action(rollout, builds, build):
    """What a production promotion of `build` does about the gradual rollout
    of the last published submission: ("submit", None), ("finalize", None) or
    ("skip", reason)."""
    if not rollout or not rollout.get("isPackageRollout") \
            or rollout.get("packageRolloutStatus") != "PackageRolloutInProgress":
        return "submit", None
    if build in builds:
        return "finalize", None
    held = ", ".join(map(str, sorted(builds))) or "another build"
    percent = rollout.get("packageRolloutPercentage")
    return "skip", (f"A gradual rollout of build {held} is in progress ({percent} % of the customers): "
                    f"promote that build to prod to finalize it, or halt it in Partner Center, "
                    f"before sending build {build}.")


def set_rollout(submission, percent):
    """Gradual package rollout of a production submission (percent of the
    customers), or none."""
    options = submission.setdefault("packageDeliveryOptions", {})
    options["packageRollout"] = {
        "isPackageRollout": percent is not None,
        "packageRolloutPercentage": float(percent or 0),
    }


def fill(submission, listing_dir, package):
    """Puts the package and the listing in a submission (the copy of the last
    published one), and returns the files of the ZIP archive to upload."""
    files = {}
    if package:
        for old in submission.get("applicationPackages", []):
            old["fileStatus"] = "PendingDelete"
        submission.setdefault("applicationPackages", []).append({
            "fileName": package.name,
            "fileStatus": "PendingUpload",
            "minimumDirectXVersion": "None",
            "minimumSystemRam": "None",
        })
        files[package.name] = package

    listings = submission.setdefault("listings", {})
    for column, data in msstore_listing.listings().items():
        key = next((k for k in listings if k.lower() == column), column)
        base = listings.setdefault(key, {}).setdefault("baseListing", {})
        listings[key].setdefault("platformOverrides", {})
        base.update(data["texts"])
        base.setdefault("title", msstore_listing.TITLE)
        images = [dict(image, fileStatus="PendingDelete")
                  for image in base.get("images", []) if image.get("id")]
        for name, caption in zip(msstore_listing.SCREENSHOTS, data["captions"]):
            path = f"images/{data['locale']}/{name}.png"
            files[path] = listing_dir / data["locale"] / f"{name}.png"
            images.append({"fileName": path, "fileStatus": "PendingUpload",
                           "imageType": "Screenshot", "description": caption})
        for logo, image_type in msstore_listing.LOGOS.items():
            path = f"images/{logo}"
            files[path] = listing_dir / logo
            images.append({"fileName": path, "fileStatus": "PendingUpload",
                           "imageType": image_type})
        base["images"] = images

    missing = [str(path) for path in files.values() if not path.is_file()]
    if missing:
        sys.exit("Missing files (run the screenshot test and tool/msstore_listing.py):\n"
                 + "\n".join(missing))
    return files


def fill_flight(submission, package):
    """Replaces the package of a flight submission (the copy of the last
    published one), and returns the files of the ZIP archive to upload."""
    for old in submission.get("flightPackages", []):
        old["fileStatus"] = "PendingDelete"
    submission.setdefault("flightPackages", []).append({
        "fileName": package.name,
        "fileStatus": "PendingUpload",
        "minimumDirectXVersion": "None",
        "minimumSystemRam": "None",
    })
    return {package.name: package}


# Warnings of the API that need no action: shown as notices.
QUIET_WARNINGS = {"SalesUnsupportedWarning"}


def archive(files):
    buffer = io.BytesIO()
    with zipfile.ZipFile(buffer, "w", zipfile.ZIP_DEFLATED) as zip_file:
        for name, path in files.items():
            zip_file.write(path, name)
    return buffer.getvalue()


def upload(url, data):
    request = urllib.request.Request(url, data=data, method="PUT", headers={
        "x-ms-blob-type": "BlockBlob",
        "Content-Type": "application/zip",
    })
    with urllib.request.urlopen(request, timeout=600) as response:
        response.read()


def output(**values):
    path = os.environ.get("GITHUB_OUTPUT")
    if path:
        with open(path, "a", encoding="utf-8") as file:
            for key, value in values.items():
                file.write(f"{key}={value}\n")


def summary(text):
    path = os.environ.get("GITHUB_STEP_SUMMARY")
    if path:
        with open(path, "a", encoding="utf-8") as file:
            file.write(f"### Microsoft Store\n\n{text}\n")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--package", type=pathlib.Path)
    parser.add_argument("--listing", type=pathlib.Path,
                        help="msstore-listing folder written by tool/msstore_listing.py")
    parser.add_argument("--flight", help="package flight, by ID or by name: send the package to this flight")
    parser.add_argument("--rollout", type=float,
                        help="production only: offer it to this percentage of the customers")
    parser.add_argument("--build", type=int,
                        help="production: build number, to finalize its gradual rollout if in progress")
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()
    if not args.flight and not args.listing:
        parser.error("--listing is required for a production submission")
    if args.flight and args.rollout is not None:
        parser.error("--rollout applies to production submissions, not to flights")
    if args.rollout is not None and not 0 < args.rollout < 100:
        parser.error("--rollout must be between 0 and 100 (excluded)")

    if args.dry_run:
        if args.flight:
            files = fill_flight({}, args.package or pathlib.Path("app.msix"))
            print(f"Dry run: flight {args.flight}, {len(files)} file")
            return 0
        submission = {"applicationPackages": [], "listings": {}}
        files = fill(submission, args.listing, args.package)
        size = len(archive(files))
        print(f"Dry run: {len(submission['listings'])} listings, {len(files)} files, "
              f"ZIP archive of {size / 1e6:.1f} MB")
        return 0

    env = os.environ
    for name in ("TENANT_ID", "CLIENT_ID", "CLIENT_SECRET", "PRODUCT_ID"):
        if not env.get(name):
            sys.exit(f"Missing {name} (see docs/MAINTAINING.md, Microsoft Store).")
    if not args.package or not args.package.is_file():
        sys.exit(f"Package not found: {args.package}")
    api = Api(env["TENANT_ID"], env["CLIENT_ID"], env["CLIENT_SECRET"], env["PRODUCT_ID"])

    if args.flight:
        flights = api.call("GET", f"{api.app}/listflights?top=100").get("value", [])
        args.flight = match_flight(flights, args.flight)
        base, pending_key = f"{api.app}/flights/{args.flight}", "pendingFlightSubmission"
        target = f"package flight {args.flight}"
    else:
        base, pending_key = api.app, "pendingApplicationSubmission"
        target = "production"

    pending = api.call("GET", base).get(pending_key)
    status = None
    if pending:
        status = api.call("GET", f"{base}/submissions/{pending['id']}").get("status") or "unknown"
    if replaces_draft(status, bool(args.flight)):
        if api.call("DELETE", f"{base}/submissions/{pending['id']}", fail=False) is None:
            message = manual_draft_message(env["PRODUCT_ID"], pending["id"])
            print(f"::warning::{message}")
            summary(message)
            output(result="skipped", reason=message)
            return 0
        text = f"Draft submission {pending['id']} of the flight deleted: replaced by this build."
        print(f"::notice::{text}")
        summary(text)
        status = None
    skip, message = decide(status)
    if skip:
        print(f"::warning::{message}")
        summary(message)
        output(result="skipped", reason=message)
        return 0
    print(message)

    # Production: a gradual rollout in progress (preprod) is finalized when
    # it is this build, and blocks any other build.
    if not args.flight and args.build is not None:
        last = (api.call("GET", base).get("lastPublishedApplicationSubmission") or {}).get("id")
        if last:
            rollout = api.call("GET", f"{base}/submissions/{last}/packagerollout")
            builds = package_builds(api.call("GET", f"{base}/submissions/{last}"))
            action, reason = rollout_action(rollout, builds, args.build)
            if action == "skip":
                print(f"::warning::{reason}")
                summary(reason)
                output(result="skipped", reason=reason)
                return 0
            if action == "finalize":
                api.call("POST", f"{base}/submissions/{last}/finalizepackagerollout")
                text = (f"Gradual rollout of build {args.build} finalized: "
                        "every customer gets it (no new certification).")
                print(text)
                summary(text)
                output(result="published", reason="")
                return 0

    submission = api.call("POST", f"{base}/submissions")
    submission_id, upload_url = submission["id"], submission["fileUploadUrl"]
    print(f"Submission {submission_id} created ({target})")
    if args.flight:
        files = fill_flight(submission, args.package)
    else:
        files = fill(submission, args.listing, args.package)
        set_rollout(submission, args.rollout)
    api.call("PUT", f"{base}/submissions/{submission_id}", submission)
    data = archive(files)
    print(f"Uploading {len(files)} files ({len(data) / 1e6:.1f} MB)")
    upload(upload_url, data)
    api.call("POST", f"{base}/submissions/{submission_id}/commit")

    for _ in range(90):
        state = api.call("GET", f"{base}/submissions/{submission_id}/status")
        current = state.get("status")
        if current != "CommitStarted":
            break
        time.sleep(10)
    details = state.get("statusDetails") or {}
    for warning in details.get("warnings") or []:
        level = "notice" if warning.get("code") in QUIET_WARNINGS else "warning"
        print(f"::{level}::{warning.get('code')}: {warning.get('details')}")
    if current in FAILED or current == "CommitStarted":
        for error in details.get("errors") or []:
            print(f"::error::{error.get('code')}: {error.get('details')}")
        sys.exit(f"Submission {submission_id}: {current}")
    if args.flight:
        text = f"Submission {submission_id} sent to the {target}: {current}."
    elif args.rollout is not None:
        text = (f"Submission {submission_id} sent with the listing of 8 languages, "
                f"to {args.rollout:g} % of the customers: {current}.")
    else:
        text = f"Submission {submission_id} sent with the listing of 8 languages: {current}."
    print(text)
    summary(text)
    output(result="published", reason="")
    return 0


if __name__ == "__main__":
    sys.exit(main())
