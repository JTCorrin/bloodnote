#!/usr/bin/env bash
# Called only on version tags. Never execute the app while credentials are present.
set -euo pipefail

keys=(APPLE_CERTIFICATE_BASE64 APPLE_CERTIFICATE_PASSWORD APPLE_ID APPLE_TEAM_ID APPLE_APP_PASSWORD)
missing=()
for key in "${keys[@]}"; do
  if [[ -z ${!key:-} ]]; then missing+=("$key"); fi
done
if [[ ${#missing[@]} == ${#keys[@]} ]]; then
  echo "No Developer ID configured. Keeping the ad hoc preview."
  exit 0
fi
if [[ ${#missing[@]} != 0 ]]; then
  echo "Incomplete Apple signing configuration. Missing ${missing[*]}" >&2
  exit 1
fi

app="$RUNNER_TEMP/Bloodnote.app"
temp=$(mktemp -d "$RUNNER_TEMP/sign.XXXXXXXX")
chain="$temp/signing.keychain-db"
cleanup() {
  security delete-keychain "$chain" >/dev/null 2>&1 || true
  rm -rf "$temp"
}
trap cleanup EXIT
password=$(openssl rand -hex 32)
printf '%s' "$APPLE_CERTIFICATE_BASE64" | base64 -D > "$temp/developer.p12"
security create-keychain -p "$password" "$chain"
security unlock-keychain -p "$password" "$chain"
security import "$temp/developer.p12" -k "$chain" -P "$APPLE_CERTIFICATE_PASSWORD" -T /usr/bin/codesign
security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$password" "$chain" >/dev/null
security list-keychains -d user -s "$chain" "$HOME/Library/Keychains/login.keychain-db"
identity=$(security find-identity -v -p codesigning "$chain" | awk '/Developer ID Application:/ {print $2; exit}')
[[ -n $identity ]] || { echo "No Developer ID Application certificate found" >&2; exit 1; }
sign() {
  codesign --force --options runtime --timestamp --keychain "$chain" --sign "$identity" "$1"
  codesign --verify --strict "$1"
}
# Sign the bundled compiler, development runner and runtime libraries first.
while IFS= read -r -d '' binary; do
  case "$(file -b "$binary")" in
    *Mach-O*executable*|*Mach-O*"dynamically linked shared library"*) sign "$binary" ;;
  esac
done < <(find "$app/Contents/Resources/toolchain" -type f \( -perm -111 -o -name '*.dylib' \) -print0)
sign "$app"
notarize() {
  xcrun notarytool submit "$1" --wait --output-format json \
    --apple-id "$APPLE_ID" --password "$APPLE_APP_PASSWORD" --team-id "$APPLE_TEAM_ID" > "$temp/result.json"
  if [[ $(plutil -extract status raw "$temp/result.json") != Accepted ]]; then
    cat "$temp/result.json" >&2
    exit 1
  fi
}
ditto -c -k --keepParent "$app" "$temp/submit.zip"
notarize "$temp/submit.zip"
xcrun stapler staple "$app"
xcrun stapler validate "$app"
spctl --assess --type execute --verbose "$app"
# The app keeps its own ticket after it is dragged out. The disk image needs one to open cleanly.
bash scripts/make-dmg.sh "$app" "$temp/final.dmg"
codesign --timestamp --keychain "$chain" --sign "$identity" "$temp/final.dmg"
notarize "$temp/final.dmg"
xcrun stapler staple "$temp/final.dmg"
xcrun stapler validate "$temp/final.dmg"
mv "$temp/final.dmg" "dist/Bloodnote-${GITHUB_REF_NAME#v}-macos-arm64.dmg"
touch dist/notarized
