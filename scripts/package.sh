#!/usr/bin/env bash
set -euo pipefail
target=$1
version=${GITHUB_REF_NAME#v}
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+ ]] || version=0.0.0
name="Bloodnote-$version-$target"
mkdir -p dist
out=$PWD/dist
cd "$RUNNER_TEMP"
if [[ $target == macos-arm64 ]]; then
  app="Bloodnote.app"
  bin="$app/Contents/MacOS"
  mkdir -p "$bin"
  cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>bloodnote</string>
<key>CFBundleIconFile</key><string>Bloodnote.icns</string>
<key>CFBundleName</key><string>Bloodnote</string>
<key>CFBundleIdentifier</key><string>dev.jtcorrin.bloodnotes</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>${version%%-*}</string>
<key>CFBundleVersion</key><string>$GITHUB_RUN_NUMBER</string>
<key>LSMinimumSystemVersion</key><string>15.0</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
  cp bloodnote "$bin/"
  mkdir -p "$app/Contents/Resources"
  cp -R toolchain "$app/Contents/Resources/"
  mkdir Bloodnote.iconset
  for size in 16 32 128 256 512; do
    icon="Bloodnote.iconset/icon_${size}x${size}"
    sips -z "$size" "$size" "$GITHUB_WORKSPACE/brand/bloodnote.png" --out "$icon.png" >/dev/null
    sips -z "$((size*2))" "$((size*2))" "$GITHUB_WORKSPACE/brand/bloodnote.png" --out "$icon@2x.png" >/dev/null
  done
  iconutil -c icns Bloodnote.iconset -o "$app/Contents/Resources/Bloodnote.icns"
  codesign --force --sign - "$app"
  codesign --verify "$app"
  "$bin/bloodnote" --smoke
  ditto -c -k --keepParent "$app" "$out/$name.zip"
else
  mkdir "$name"
  cp "$GITHUB_WORKSPACE/scripts/wgpu-native.LICENSE" "$GITHUB_WORKSPACE/brand/bloodnote.svg" "$name/"
  (cd "$GITHUB_WORKSPACE" && python3 -m zipfile -c "$out/Bloodnote-$version-brand.zip" brand)
  cp -R toolchain bloodnote /usr/local/lib/libwgpu_native.so "$name/"
  patchelf --set-rpath '$ORIGIN' "$name/bloodnote"
  ldd "$name/bloodnote" | grep libwgpu_native
  "$name/bloodnote" --smoke
  tar czf "$out/$name.tar.gz" "$name"
fi
