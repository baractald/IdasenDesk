#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_BUNDLE="$ROOT_DIR/dist/IdasenDesk.app"
DMG_PATH="$ROOT_DIR/dist/IdasenDesk.dmg"
TEMP_ZIP="$(mktemp -t IdasenDesk-notary-XXXXXX).zip"
STAGE_DIR="$(mktemp -d -t IdasenDesk-dmg-stage-XXXXXX)"

cleanup() {
    rm -f "$TEMP_ZIP"
    rm -rf "$STAGE_DIR"
}
trap cleanup EXIT

NOTARY_PROFILE="${NOTARY_PROFILE:-work.oneman.applenotary}"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --profile)
            NOTARY_PROFILE="${2:-}"
            shift 2
            ;;
        -h|--help)
            echo "Usage: $0 [--profile <notarytool-keychain-profile>]"
            echo "   or: NOTARY_PROFILE=<profile> $0"
            echo "Default profile: work.oneman.applenotary"
            exit 0
            ;;
        *)
            echo "Unknown option: $1" >&2
            exit 1
            ;;
    esac
done

if [[ -z "$NOTARY_PROFILE" ]]; then
    cat >&2 <<'EOF'
Error: missing notarytool keychain profile name.

Usage:
  ./scripts/notarize.sh --profile <your-profile-name>
  # or
  NOTARY_PROFILE=<your-profile-name> ./scripts/notarize.sh

If you have not saved a profile yet, create one interactively with:
  xcrun notarytool store-credentials "work.oneman.applenotary" \
    --team-id "<YOUR_TEAM_ID>"
EOF
    exit 1
fi

if [[ ! -d "$APP_BUNDLE" ]]; then
    echo "Error: $APP_BUNDLE not found. Run ./scripts/build-app.sh first." >&2
    exit 1
fi

SIGN_INFO="$(codesign -dv --verbose=4 "$APP_BUNDLE" 2>&1)"
if ! grep -q "Developer ID Application" <<< "$SIGN_INFO"; then
    echo "Error: $APP_BUNDLE is not signed with a Developer ID Application certificate." >&2
    exit 1
fi
if ! grep -q "flags=.*(runtime)" <<< "$SIGN_INFO"; then
    echo "Error: $APP_BUNDLE does not have Hardened Runtime enabled." >&2
    exit 1
fi

SIGN_IDENTITY="$(grep -m1 '^Authority=Developer ID Application:' <<< "$SIGN_INFO" | sed 's/^Authority=//')"

rm -f "$ROOT_DIR/dist/IdasenDesk.zip" "$ROOT_DIR/dist/IdasenDesk-notarized.zip" "$DMG_PATH"

echo "1/6 Packaging temporary upload archive for $APP_BUNDLE..."
ditto -c -k --keepParent "$APP_BUNDLE" "$TEMP_ZIP"

echo "2/6 Submitting IdasenDesk.app to Apple Notary Service (profile: $NOTARY_PROFILE)..."
xcrun notarytool submit "$TEMP_ZIP" --keychain-profile "$NOTARY_PROFILE" --wait

echo "3/6 Stapling notarization ticket to IdasenDesk.app..."
xcrun stapler staple "$APP_BUNDLE"
xcrun stapler validate "$APP_BUNDLE"
spctl --assess --type execute --verbose=4 "$APP_BUNDLE"

echo "4/6 Creating and signing IdasenDesk.dmg..."
ditto "$APP_BUNDLE" "$STAGE_DIR/IdasenDesk.app"
ln -s /Applications "$STAGE_DIR/Applications"
hdiutil create -volname "IdasenDesk" -srcfolder "$STAGE_DIR" -ov -format UDZO "$DMG_PATH"
codesign --force --timestamp --sign "$SIGN_IDENTITY" "$DMG_PATH"

echo "5/6 Submitting IdasenDesk.dmg to Apple Notary Service..."
xcrun notarytool submit "$DMG_PATH" --keychain-profile "$NOTARY_PROFILE" --wait

echo "6/6 Stapling notarization ticket to IdasenDesk.dmg..."
xcrun stapler staple "$DMG_PATH"
xcrun stapler validate "$DMG_PATH"
spctl --assess --type open --context context:primary-signature --verbose=4 "$DMG_PATH"

echo "Notarization complete:"
echo "  App: $APP_BUNDLE"
echo "  DMG: $DMG_PATH"
