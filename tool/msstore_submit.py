#!/usr/bin/env python3
"""Sends a new Microsoft Store submission with the Microsoft Store submission
API: the MSIX package and the whole store listing of the 8 languages (texts,
release notes, features, search terms, screenshots with their captions and
logos), then commits it for certification.

The texts come from tool/msstore_listing.py (Google Play texts plus the
Store-only fields); the images from the folder it writes (--listing), with
the screenshots of the day.

The Store accepts one pending submission per app. When one is already
pending (in certification, being published, failed and left pending, or a
draft opened in Partner Center), nothing is sent: `result=skipped` and the
reason go to $GITHUB_OUTPUT, so the pipeline opens an issue instead of
failing. Otherwise `result=published`.

Environment: TENANT_ID, CLIENT_ID, CLIENT_SECRET (Microsoft Entra ID app
with the Manager role in Partner Center), PRODUCT_ID (Store ID).

Usage:
    python3 tool/msstore_submit.py --package app.msix --listing build/msstore/msstore-listing
    python3 tool/msstore_submit.py --listing build/msstore/msstore-listing --dry-run
The dry run checks the listing and the files without calling the API.
"""

import argparse
import io
import json
import os
import pathlib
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
                      "so this version is not sent. The next push on main, or a manual "
                      "run of the Pipeline workflow, sends a new one once it is "
                      "published. To replace it now, cancel its certification in "
                      "Partner Center and run the Pipeline workflow by hand.")
    if status in FAILED:
        return True, (f"The pending Microsoft Store submission is in state {status}, so "
                      "this version is not sent. Open it in Partner Center to read the "
                      "report, then delete it so the next run can send a new one.")
    if status == "PendingCommit":
        return True, ("A draft submission is open in Partner Center, so this version is "
                      "not sent (it would replace the draft). Submit or delete the draft "
                      "in Partner Center; the next run then sends a new one.")
    return True, f"The pending Microsoft Store submission is in state {status}: not sent."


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

    def call(self, method, path, body=None):
        data = json.dumps(body).encode() if body is not None else None
        request = urllib.request.Request(API + path, data=data, method=method, headers={
            "Authorization": f"Bearer {self.token}",
            "Content-Type": "application/json",
        })
        try:
            with urllib.request.urlopen(request, timeout=120) as response:
                text = response.read().decode()
        except urllib.error.HTTPError as error:
            sys.exit(f"{method} {path}: HTTP {error.code}\n{error.read().decode(errors='replace')}")
        return json.loads(text) if text.strip() else {}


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
    parser.add_argument("--listing", type=pathlib.Path, required=True,
                        help="msstore-listing folder written by tool/msstore_listing.py")
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()

    if args.dry_run:
        submission = {"applicationPackages": [], "listings": {}}
        files = fill(submission, args.listing, args.package)
        size = len(archive(files))
        print(f"Dry run: {len(submission['listings'])} listings, {len(files)} files, "
              f"ZIP archive of {size / 1e6:.1f} MB")
        return 0

    env = os.environ
    for name in ("TENANT_ID", "CLIENT_ID", "CLIENT_SECRET", "PRODUCT_ID"):
        if not env.get(name):
            sys.exit(f"Missing {name} (see README, Microsoft Store).")
    if not args.package or not args.package.is_file():
        sys.exit(f"Package not found: {args.package}")
    api = Api(env["TENANT_ID"], env["CLIENT_ID"], env["CLIENT_SECRET"], env["PRODUCT_ID"])

    pending = api.call("GET", api.app).get("pendingApplicationSubmission")
    status = None
    if pending:
        status = api.call("GET", f"{api.app}/submissions/{pending['id']}").get("status") or "unknown"
    skip, message = decide(status)
    if skip:
        print(f"::warning::{message}")
        summary(message)
        output(result="skipped", reason=message)
        return 0
    print(message)

    submission = api.call("POST", f"{api.app}/submissions")
    submission_id, upload_url = submission["id"], submission["fileUploadUrl"]
    print(f"Submission {submission_id} created")
    files = fill(submission, args.listing, args.package)
    api.call("PUT", f"{api.app}/submissions/{submission_id}", submission)
    data = archive(files)
    print(f"Uploading {len(files)} files ({len(data) / 1e6:.1f} MB)")
    upload(upload_url, data)
    api.call("POST", f"{api.app}/submissions/{submission_id}/commit")

    for _ in range(90):
        state = api.call("GET", f"{api.app}/submissions/{submission_id}/status")
        current = state.get("status")
        if current != "CommitStarted":
            break
        time.sleep(10)
    details = state.get("statusDetails") or {}
    for warning in details.get("warnings") or []:
        print(f"::warning::{warning.get('code')}: {warning.get('details')}")
    if current in FAILED or current == "CommitStarted":
        for error in details.get("errors") or []:
            print(f"::error::{error.get('code')}: {error.get('details')}")
        sys.exit(f"Submission {submission_id}: {current}")
    text = f"Submission {submission_id} sent with the listing of 8 languages: {current}."
    print(text)
    summary(text)
    output(result="published", reason="")
    return 0


if __name__ == "__main__":
    sys.exit(main())
