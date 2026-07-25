#!/usr/bin/env bash
#
# finish_submission.sh — completes Lampa's App Store submission.
#
# EVERYTHING here works with the API key (no 2FA) EXCEPT creating the app
# record, which Apple only allows via an Apple ID + 2FA session. Do that one
# step first (interactive), then run this script.
#
# STEP 0 (one time, interactive — needs a 2FA code from a trusted device):
#   asc apps create --name "Lampa" --bundle-id "com.mitre88.lampa" \
#     --sku "lampa-ios-2026" --primary-locale "en-US" --platform IOS \
#     --apple-id "<APPLE_ID_EMAIL>"
#
# Then grab the numeric app id and run this script:
#   ASC_APP_ID=$(asc apps list --bundle-id com.mitre88.lampa --output json \
#     | python3 -c 'import sys,json;print(json.load(sys.stdin)["data"][0]["id"])')
#   ASC_APP_ID="$ASC_APP_ID" ./store/finish_submission.sh
#
set -euo pipefail
export PATH="$HOME/.local/bin:$PATH"
: "${ASC_APP_ID:?Set ASC_APP_ID (see header)}"

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
IPA="$ROOT/build/export/Lampa.ipa"
VERSION="1.0"
SHOTS="$ROOT/screenshots/en/iPhone-6.9"

echo "== 1. Upload build, create version $VERSION, attach (wait for processing) =="
asc publish appstore --app "$ASC_APP_ID" --ipa "$IPA" --version "$VERSION" --wait

echo "== 2. Push localized metadata (name, subtitle, description, keywords, URLs, what's new) =="
# Canonical file workflow. Pull to establish structure, then our store/metadata/en-US
# values are copied in and pushed. Confirm field mapping with: asc metadata --help
asc metadata pull --app "$ASC_APP_ID" --version "$VERSION" --dir "$ROOT/store/.asc-metadata" || true
echo "   -> copy values from store/metadata/en-US/*.txt into the canonical files, then:"
echo "      asc metadata push --app \"$ASC_APP_ID\" --version \"$VERSION\" --dir \"$ROOT/store/.asc-metadata\""

echo "== 3. Category / age rating / encryption / pricing (confirm flags with --help) =="
echo "   asc categories set    --app \"$ASC_APP_ID\" --primary PHOTO_AND_VIDEO"
echo "   asc age-rating set    --app \"$ASC_APP_ID\" ...   # answer all 'none' -> 4+"
echo "   # Encryption: Info.plist already declares ITSAppUsesNonExemptEncryption=false"
echo "   asc pricing set       --app \"$ASC_APP_ID\" --free"

echo "== 4. Upload 6.9\" screenshots =="
echo "   LOC=\$(asc localizations list --version <VERSION_ID> ...)   # get version-localization id"
echo "   asc screenshots sizes            # confirm the 6.9\" device-type token (e.g. IPHONE_69)"
echo "   asc screenshots upload --version-localization \"\$LOC\" --path \"$SHOTS\" --device-type IPHONE_69"

echo "== 5. Submit for review =="
echo "   asc publish appstore --app \"$ASC_APP_ID\" --ipa \"$IPA\" --version \"$VERSION\" --submit --confirm"
echo ""
echo "Steps 2-5 print the exact commands rather than firing blind so nothing"
echo "irreversible runs without the flags being confirmed against this asc build."
