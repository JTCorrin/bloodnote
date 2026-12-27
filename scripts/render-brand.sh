#!/usr/bin/env bash
# Run from the repository root with ffmpeg (librsvg), DejaVu Sans and FreeSans.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
render() {
  ffmpeg -loglevel error -y -i "$1" -frames:v 1 -pix_fmt rgb24 "$2"
}
render brand/bloodnote.svg brand/bloodnote.png
# Keep the white hairlines visible after downsampling to 16–64 px. Leave
# the red signature untouched and derive both sizes from the same artwork.
sed -e 's/width="1024" height="1024"/width="128" height="128"/' \
    -e 's/<g fill="#fff"/<g fill="#fff" stroke="#fff" stroke-width="7" stroke-linejoin="round"/' \
    -e 's/<g fill="#f00826"/<g stroke="none" fill="#f00826"/' \
    brand/bloodnote.svg > "$tmp/small.svg"
render "$tmp/small.svg" brand/icon-small.png
{
  cat <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" width="1280" height="640" viewBox="0 0 1280 640">
  <rect width="1280" height="640" fill="black"/>
  <g transform="translate(104 122) scale(0.315)">
SVG
  sed '1,/<rect /d; /<\/svg>/d' brand/bloodnote.svg
  cat <<'SVG'
  </g>
  <text x="535" y="346" fill="white" font-family="FreeSans" font-size="132" font-weight="bold" letter-spacing="-5">Bloodnote</text>
  <text x="542" y="416" fill="#d4d4d4" font-family="DejaVu Sans" font-size="32">A native notebook for Blood</text>
</svg>
SVG
} > "$tmp/social.svg"
render "$tmp/social.svg" brand/social.png
