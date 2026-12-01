#!/usr/bin/env bash
# Uploads the Android App Bundle and the whole store listing to Google Play
# with fastlane supply.
#
# When Google refuses to send the changes for review automatically (app
# under review requirements, managed publishing, or changes pending in the
# Play Console), the upload is retried with the changes left in the Play
# Console: result=not-sent-for-review in $GITHUB_OUTPUT, the owner then
# clicks "Send for review". Otherwise result=published.
#
# Environment: PLAY_JSON (service account key), AAB, TRACK, STATUS, PACKAGE_NAME.
set -euo pipefail
cd "$(dirname "$0")/.."

key="$RUNNER_TEMP/play.json"
log="$RUNNER_TEMP/supply.log"
trap 'rm -f "$key"' EXIT
printf '%s' "$PLAY_JSON" > "$key"

supply() {
  # Texts, release notes (changelogs/default.txt), icon, feature graphic and
  # screenshots; only the changed images are re-uploaded.
  fastlane supply \
    --package_name "$PACKAGE_NAME" \
    --aab "$AAB" \
    --track "$TRACK" \
    --release_status "$STATUS" \
    --json_key "$key" \
    --metadata_path fastlane/metadata/android \
    --sync_image_upload true \
    "$@" 2>&1 | tee "$log"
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
