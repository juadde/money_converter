#!/usr/bin/env bash
# Sends to Google Play with fastlane supply, in one of two modes (MODE):
#
# - testing (default): uploads the Android App Bundle to the TRACK testing
#   track with its release notes (changelogs/default.txt), without touching
#   the store listing, which is shared by every track;
# - listing: uploads the whole store listing (texts, icon, feature graphic
#   and screenshots of the 8 languages) without any bundle; used with a
#   production release (tool/play_release.py).
#
# When Google refuses to send the changes for review automatically (app
# under review requirements, managed publishing, or changes pending in the
# Play Console), the upload is retried with the changes left in the Play
# Console: result=not-sent-for-review in $GITHUB_OUTPUT, the owner then
# clicks "Send for review". Otherwise result=published.
#
# Environment: PLAY_JSON (service account key), PACKAGE_NAME, MODE, and for
# the testing mode AAB, TRACK, STATUS.
set -euo pipefail
cd "$(dirname "$0")/.."

mode="${MODE:-testing}"
key="$RUNNER_TEMP/play.json"
log="$RUNNER_TEMP/supply.log"
trap 'rm -f "$key"' EXIT
printf '%s' "$PLAY_JSON" > "$key"

case "$mode" in
  testing)
    if [ "${TRACK:-}" = production ]; then
      echo "::error::Production releases go through the Production workflow (play/ tags), not the testing upload." >&2
      exit 1
    fi
    args=(--aab "$AAB" --track "$TRACK" --release_status "$STATUS"
          --skip_upload_metadata true --skip_upload_images true
          --skip_upload_screenshots true)
    ;;
  listing)
    args=(--skip_upload_apk true --skip_upload_aab true --skip_upload_changelogs true
          --sync_image_upload true)
    ;;
  *)
    echo "Unknown MODE: $mode" >&2
    exit 2
    ;;
esac

supply() {
  fastlane supply \
    --package_name "$PACKAGE_NAME" \
    --json_key "$key" \
    --metadata_path fastlane/metadata/android \
    "${args[@]}" "$@" 2>&1 | tee "$log"
}

if supply; then
  result=published
elif grep -q 'changesNotSentForReview' "$log"; then
  echo "::warning::Google Play does not accept sending these changes for review automatically: uploading them without sending them for review. Send them from the Play Console (Publishing overview)."
  supply --changes_not_sent_for_review true
  result=not-sent-for-review
else
  exit 1
fi
echo "result=$result" >> "${GITHUB_OUTPUT:-/dev/null}"
