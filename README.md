<p align="center"><img src="assets/icon-1024.png" width="128" alt="mVIEW"></p>

# mVIEW

[![Latest release](https://img.shields.io/github/v/release/starbudweiser/mVIEW)](https://github.com/starbudweiser/mVIEW/releases/latest) [![License: MIT](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

A lightweight image viewer for macOS where every picture gets its own window.

🇬🇧 English · 🇫🇷 [Français](#français)

## About

mVIEW is made by Starbudweiser & Claude Code (Anthropic). MIT License, © 2026 Starbudweiser. Provided as is, without warranty of any kind. See "About mVIEW" in the app menu.

mVIEW is part of the **DESKTOP MAC TOOLKIT**, Starbudweiser's collection of macOS apps.

![The mVIEW window with a picture and the thumbnail bar.](docs/screenshot.png)

## Features

- Open an image and browse its folder with the arrow keys or the thumbnail bar.
- Each window keeps its own zoom, position and rotation. Duplicate a window, place windows side by side, tile them, or link zoom and position to compare details.
- JPEG, PNG, HEIC, animated GIF, WebP and APNG, TIFF, BMP, ICO, ICNS, JPEG 2000, RAW, multi-page PDF and Sketch previews. AVIF and JPEG XL depend on macOS.
- File information panel, printing, drag and drop.
- Choose which file extensions open with mVIEW on double-click.
- Automatic updates from GitHub releases: a daily check, the Developer ID signature is verified, and your open images are reopened after the restart. A setting turns automatic installation off, and a button checks on demand.

## Install

**[Download the latest notarized release](https://github.com/starbudweiser/mVIEW/releases/latest)** (zip), unzip it and move **mVIEW.app** to your Applications folder. Requires macOS 13 Ventura or later, on Apple Silicon or Intel.

## Build

```bash
./build_app.sh          # build, sign and install in ~/Applications/Applications Personnelles
DEV=1 ./build_app.sh    # development build "mVIEW Dev" (fr.stephan.mview.dev), in build/, updates off
./release.sh            # notarize and publish a GitHub release
```

## Languages

English, French, Spanish and Italian. The app follows your Mac's preferred language, with English for any other one.

## Support

Bug reports and suggestions: [GitHub Issues](https://github.com/starbudweiser/mVIEW/issues).

## License

Released under the **MIT License**, © 2026 Starbudweiser. See [LICENSE](LICENSE).

---

## Français

Une visionneuse d'images légère pour macOS, où chaque image a sa propre fenêtre.

- Ouvre une image et parcours son dossier avec les flèches ou la barre de vignettes.
- Chaque fenêtre garde son zoom, sa position et sa rotation. Duplique une fenêtre, place-les côte à côte ou en mosaïque, ou lie zoom et position pour comparer des détails.
- JPEG, PNG, HEIC, GIF, WebP et APNG animés, TIFF, BMP, ICO, ICNS, JPEG 2000, RAW, PDF multipage et aperçus Sketch. AVIF et JPEG XL dépendent de macOS.
- Panneau d'informations, impression, glisser-déposer.
- Choix des extensions qui s'ouvrent avec mVIEW par double-clic.
- Mise à jour automatique depuis les releases GitHub : recherche quotidienne, signature Developer ID vérifiée, images ouvertes rouvertes après le redémarrage. Un réglage coupe l'installation automatique et un bouton lance la recherche.

**Installation** : télécharge la [dernière version notarisée](https://github.com/starbudweiser/mVIEW/releases/latest), décompresse-la et place **mVIEW.app** dans Applications (macOS 13 Ventura ou plus récent, Apple Silicon ou Intel).

Interface en français, anglais, espagnol et italien, choisie d'après la langue du Mac. Licence MIT. mVIEW fait partie du DESKTOP MAC TOOLKIT.

## Support / Soutenir

This app is free. If it is useful to you, you can support the project (optional, no reward expected): [GitHub Sponsors](https://github.com/sponsors/starbudweiser).

Cette appli est gratuite. Si elle t'est utile, tu peux soutenir le projet (facultatif, sans contrepartie) : [GitHub Sponsors](https://github.com/sponsors/starbudweiser).
