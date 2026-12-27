# Bloodnote artwork

| File | Use |
| --- | --- |
| bloodnote.svg | Scalable artwork for websites, print and Linux launchers |
| bloodnote.png | 1024 × 1024 profile image and source for the macOS app icon |
| icon-small.png | 128 × 128 artwork with reinforced hairlines for display at 16–64 pixels |
| social.png | 1280 × 640 social preview with the wordmark |

Keep the black background and space around the pages. The palette is black
`#000000`, white `#FFFFFF` and crimson `#F00826`. The book identifies the app.
The drop inside a notebook runs a cell.

To regenerate the PNGs from the SVG, run `bash scripts/render-brand.sh` from the
repository root with FFmpeg's librsvg decoder, FreeSans and DejaVu Sans installed.
