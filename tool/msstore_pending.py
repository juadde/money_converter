#!/usr/bin/env python3
"""Checks whether the app already has a Microsoft Store submission in progress.

The Store accepts one pending submission per app: while one is in
certification or being published, a new upload fails. This script asks
the Microsoft Store submission API and writes `skip=true` to
$GITHUB_OUTPUT in that case, with a workflow warning and the reason
(`reason=...`), so the pipeline skips the upload and opens an issue
instead of failing. A draft (PendingCommit) does
not skip: `msstore publish` takes care of it.

If the check itself fails (network, credentials), it only warns and lets
the upload try, so the publish step reports the real error.

Environment: TENANT_ID, CLIENT_ID, CLIENT_SECRET, PRODUCT_ID (Store ID).
"""

import json
import os
import sys
import urllib.parse
import urllib.request

API = "https://manage.devcenter.microsoft.com/v1.0/my/"
IN_PROGRESS = {"CommitStarted", "PreProcessing", "Certification", "Release", "Publishing"}
FAILED = {"CommitFailed", "PreProcessingFailed", "CertificationFailed",
          "ReleaseFailed", "PublishFailed"}


def token(tenant, client_id, secret):
    data = urllib.parse.urlencode({
        "grant_type": "client_credentials",
        "client_id": client_id,
        "client_secret": secret,
        "resource": "https://manage.devcenter.microsoft.com",
    }).encode()
    request = urllib.request.Request(
        f"https://login.microsoftonline.com/{tenant}/oauth2/token", data=data)
    with urllib.request.urlopen(request, timeout=60) as response:
        return json.load(response)["access_token"]


def get(path, access_token):
    request = urllib.request.Request(
        API + path, headers={"Authorization": f"Bearer {access_token}"})
    with urllib.request.urlopen(request, timeout=60) as response:
        return json.load(response)


def decide(status):
    """Returns (skip, message) for the status of the pending submission."""
    if status is None:
        return False, "No pending Microsoft Store submission: publishing."
    if status in IN_PROGRESS:
        return True, (f"A Microsoft Store submission is already in progress ({status}): "
                      "this version is not uploaded. The next push on main, or a manual "
                      "run of the Pipeline workflow, will send a new one once it is "
                      "published. To replace it now, cancel its certification in "
                      "Partner Center and run the Pipeline workflow by hand.")
    if status in FAILED:
        return True, (f"The pending Microsoft Store submission is in state {status}: "
                      "this version is not uploaded. Open it in Partner Center to read "
                      "the report, then delete it so the next run can send a new one.")
    return False, f"Pending Microsoft Store submission in state {status}: publishing."


def main():
    env = os.environ
    status = None
    try:
        access_token = token(env["TENANT_ID"], env["CLIENT_ID"], env["CLIENT_SECRET"])
        print(f"::add-mask::{access_token}")
        product = env["PRODUCT_ID"]
        pending = get(f"applications/{product}", access_token).get(
            "pendingApplicationSubmission")
        if pending:
            submission = get(f"applications/{product}/submissions/{pending['id']}",
                             access_token)
            status = submission.get("status") or "unknown"
    except Exception as error:  # the upload step reports the real problem
        print(f"::warning::Could not check the pending Microsoft Store submission "
              f"({type(error).__name__}): trying to publish anyway.")
        return write_output(False, "")

    skip, message = decide(status)
    print(f"::warning::{message}" if skip else message)
    if skip and env.get("GITHUB_STEP_SUMMARY"):
        with open(env["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as summary:
            summary.write(f"### Microsoft Store\n\n{message}\n")
    return write_output(skip, message)


def write_output(skip, reason):
    output = os.environ.get("GITHUB_OUTPUT")
    if output:
        with open(output, "a", encoding="utf-8") as file:
            file.write(f"skip={'true' if skip else 'false'}\n")
            file.write(f"reason={reason}\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
