# mVIEW

## About

mVIEW is a lightweight, multi-window image viewer for macOS, part of the **DESKTOP MAC TOOLKIT**. Open an image and browse its folder; every image lives in its own window with its own zoom, position and rotation, and windows can be tiled or linked to compare details.

- JPEG, PNG, HEIC, GIF/WebP/APNG animations, TIFF, BMP, ICO, ICNS, JPEG 2000, RAW, multi-page PDF, Sketch previews
- Multi-window: duplicate, side by side, tile, linked zoom and position
- English, French, Spanish, Italian · macOS 13+ · Apple Silicon and Intel

## Build

```bash
./build_app.sh          # build, sign and install locally
DEV=1 ./build_app.sh    # development build (fr.stephan.mview.dev), not installed
./release.sh            # notarize and publish a GitHub release
```
