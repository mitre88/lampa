# Lampa — App Store submission

The app is built, signed, and ready. The only step that cannot be automated
headlessly is **creating the app record**, which Apple gates behind an Apple ID
2FA session (the public API returns `403 apps does not allow CREATE`, and both
`asc apps create` and `asc web apps create` require a live 2FA code).

## Artifacts
- Signed IPA: `build/export/Lampa.ipa` (iPhone Distribution, 8UTGJ9D5B6)
- Screenshots (6.9", 1320×2868, no alpha): `screenshots/en/iPhone-6.9/*.png`
- App icon (1024, opaque): `Lampa/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png`
- Metadata (App Store copy): `store/metadata/en-US/*.txt`

## Facts
- Bundle ID: `com.mitre88.lampa` (App ID registered: `BCAMRFUFJS`, team `8UTGJ9D5B6`)
- Category: Photo & Video · Age: 4+ · Price: Free · Encryption: exempt (declared in Info.plist)
- Privacy: Data Not Collected (no accounts, no analytics, on-device only)

## Placeholders to replace before review
Apple checks that the Support URL loads. `support_url.txt` / `marketing_url.txt`
point at `https://mitre88.github.io/lampa*` — publish that page (or swap in a
live one) before submitting.

## Step 0 — create the app record (one time, interactive, needs 2FA)
```
asc apps create --name "Lampa" --bundle-id "com.mitre88.lampa" \
  --sku "lampa-ios-2026" --primary-locale "en-US" --platform IOS \
  --apple-id "<APPLE_ID_EMAIL>"
```
Approve the 2FA prompt on a trusted device and enter the code.

## Step 1 — finish everything else (API key, no 2FA)
```
ASC_APP_ID=$(asc apps list --bundle-id com.mitre88.lampa --output json \
  | python3 -c 'import sys,json;print(json.load(sys.stdin)["data"][0]["id"])')
ASC_APP_ID="$ASC_APP_ID" ./store/finish_submission.sh
```
The script uploads the build, creates version 1.0, and prints the exact
metadata / screenshot / submit commands to run (it stops short of firing
irreversible steps blind).
