#!/usr/bin/env python3
"""Puts a build already uploaded to Google Play on a track (production by
default), with the Google Play Developer API: any versionCode uploaded by
the pipeline can be released, even when its testing track has moved on to
a newer build since.

The release notes of the 8 languages come from the store listing of that
build (changelogs/default.txt). When Google refuses to send the changes for
review automatically, the edit is committed without sending them for
review: result=not-sent-for-review in $GITHUB_OUTPUT (the owner then
selects "Send for review" in the Play Console). Otherwise result=published.

The service account key is signed with openssl (no extra Python package).

Environment: PLAY_JSON (service account key), PACKAGE_NAME.
Usage:
    python3 tool/play_release.py --version-code 87 [--track production|beta|alpha]
        [--metadata fastlane/metadata/android] [--rollout 0.2]
"""

import argparse
import base64
import json
import os
import pathlib
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request

API = "https://androidpublisher.googleapis.com/androidpublisher/v3/applications/"
SCOPE = "https://www.googleapis.com/auth/androidpublisher"
NOTES_LIMIT = 500


def b64url(data):
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode()


def signed_jwt(account, now=None):
    """JWT asking for a Play Developer API token, signed RS256 with openssl."""
    now = int(now if now is not None else time.time())
    header = b64url(json.dumps({"alg": "RS256", "typ": "JWT"}).encode())
    claims = b64url(json.dumps({
        "iss": account["client_email"],
        "scope": SCOPE,
        "aud": account.get("token_uri", "https://oauth2.googleapis.com/token"),
        "iat": now,
        "exp": now + 3600,
    }).encode())
    unsigned = f"{header}.{claims}".encode()
    with tempfile.NamedTemporaryFile("w", suffix=".pem", delete=False) as key_file:
        key_file.write(account["private_key"])
    try:
        signature = subprocess.run(
            ["openssl", "dgst", "-sha256", "-sign", key_file.name],
            input=unsigned, capture_output=True, check=True).stdout
    finally:
        os.unlink(key_file.name)
    return f"{header}.{claims}.{b64url(signature)}"


def release_notes(metadata):
    """Release notes of every listing language: [{language, text}]."""
    notes = []
    for path in sorted(pathlib.Path(metadata).glob("*/changelogs/default.txt")):
        text = path.read_text(encoding="utf-8").strip()
        if text:
            notes.append({"language": path.parent.parent.name, "text": text[:NOTES_LIMIT]})
    return notes


def track_body(track, version_code, notes, rollout=None):
    release = {"versionCodes": [str(version_code)], "releaseNotes": notes}
    if rollout:
        release.update(status="inProgress", userFraction=rollout)
    else:
        release["status"] = "completed"
    return {"track": track, "releases": [release]}


class PlayApi:
    def __init__(self, account, package):
        account = json.loads(account) if isinstance(account, str) else account
        data = urllib.parse.urlencode({
            "grant_type": "urn:ietf:params:oauth:grant-type:jwt-bearer",
            "assertion": signed_jwt(account),
        }).encode()
        token_uri = account.get("token_uri", "https://oauth2.googleapis.com/token")
        with urllib.request.urlopen(urllib.request.Request(token_uri, data=data),
                                    timeout=60) as response:
            self.token = json.load(response)["access_token"]
        print(f"::add-mask::{self.token}")
        self.base = API + package

    def call(self, method, path, body=None):
        data = json.dumps(body).encode() if body is not None else None
        request = urllib.request.Request(self.base + path, data=data, method=method, headers={
            "Authorization": f"Bearer {self.token}",
            "Content-Type": "application/json",
        })
        try:
            with urllib.request.urlopen(request, timeout=120) as response:
                text = response.read().decode()
        except urllib.error.HTTPError as error:
            raise ApiError(error.code, error.read().decode(errors="replace")) from None
        return json.loads(text) if text.strip() else {}


class ApiError(Exception):
    def __init__(self, code, body):
        super().__init__(f"HTTP {code}: {body}")
        self.code, self.body = code, body


def output(**values):
    path = os.environ.get("GITHUB_OUTPUT")
    if path:
        with open(path, "a", encoding="utf-8") as file:
            for key, value in values.items():
                file.write(f"{key}={value}\n")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--version-code", type=int, required=True)
    parser.add_argument("--track", default="production")
    parser.add_argument("--metadata", default="fastlane/metadata/android")
    parser.add_argument("--rollout", type=float, help="staged rollout fraction (0 to 1)")
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()
    if args.rollout is not None and not 0 < args.rollout < 1:
        parser.error("--rollout must be between 0 and 1 (excluded)")

    body = track_body(args.track, args.version_code, release_notes(args.metadata), args.rollout)
    if args.dry_run:
        print(json.dumps(body, ensure_ascii=False, indent=2))
        return 0

    for name in ("PLAY_JSON", "PACKAGE_NAME"):
        if not os.environ.get(name):
            sys.exit(f"Missing {name} (see README, Play Store).")
    api = PlayApi(os.environ["PLAY_JSON"], os.environ["PACKAGE_NAME"])
    edit = api.call("POST", "/edits")["id"]
    try:
        api.call("PUT", f"/edits/{edit}/tracks/{args.track}", body)
    except ApiError as error:
        sys.exit(f"Could not put versionCode {args.version_code} on {args.track}: {error}")
    result = "published"
    try:
        api.call("POST", f"/edits/{edit}:commit")
    except ApiError as error:
        if "changesNotSentForReview" not in error.body:
            sys.exit(f"Commit failed: {error}")
        print("::warning::Google Play does not accept sending these changes for review "
              "automatically: committing them without sending them for review. Send "
              "them from the Play Console (Publishing overview).")
        api.call("POST", f"/edits/{edit}:commit?changesNotSentForReview=true")
        result = "not-sent-for-review"
    print(f"versionCode {args.version_code} released on {args.track} ({result})")
    output(result=result)
    return 0


if __name__ == "__main__":
    sys.exit(main())
