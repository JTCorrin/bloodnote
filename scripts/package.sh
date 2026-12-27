#!/usr/bin/env bash
set -euo pipefail
target=$1
version=${GITHUB_REF_NAME#v}
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+ ]] || version=0.0.0
name="Blood-Notes-$version-$target"
mkdir -p dist
out=$PWD/dist
cd "$RUNNER_TEMP"
if [[ $target == macos-arm64 ]]; then
  app="Blood Notes.app"
  bin="$app/Contents/MacOS"
  mkdir -p "$bin"
  cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>blood-notes</string>
<key>CFBundleName</key><string>Blood Notes</string>
<key>CFBundleIdentifier</key><string>dev.jtcorrin.bloodnotes</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>${version%%-*}</string>
<key>CFBundleVersion</key><string>$GITHUB_RUN_NUMBER</string>
<key>LSMinimumSystemVersion</key><string>15.0</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
  cp blood-notes "$bin/"
  mkdir -p "$app/Contents/Resources"
  cp -R toolchain "$app/Contents/Resources/"
  codesign --force --sign - "$app"
  codesign --verify "$app"
  "$bin/blood-notes" --smoke
  ditto -c -k --keepParent "$app" "$out/$name.zip"
else
  mkdir "$name"
  cp "$GITHUB_WORKSPACE/scripts/wgpu-native.LICENSE" "$name/"
  cp -R toolchain blood-notes /usr/local/lib/libwgpu_native.so "$name/"
  patchelf --set-rpath '$ORIGIN' "$name/blood-notes"
  ldd "$name/blood-notes" | grep libwgpu_native
  "$name/blood-notes" --smoke
  tar czf "$out/$name.tar.gz" "$name"
fi
