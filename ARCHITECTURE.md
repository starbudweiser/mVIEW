# mVIEW — Architecture proposée (Flat Mat)

Visionneuse d'images macOS multi-fenêtres. Swift / SwiftUI + AppKit, macOS 13+, Apple Silicon + Intel. Collection : DESKTOP MAC TOOLKIT (dossier d'installation : Applications Personnelles). Bundle id `com.starbudweiser.mview` (dev : `.dev`).

## Modules (Sources/)
| Module | Rôle |
|---|---|
| `App/` | `MViewApp`, `AppDelegate` (ouverture de fichiers, Dock, fermeture d'une fenêtre ≠ quitter), menus |
| `Windows/WindowManager` | registre des fenêtres, mosaïque, côte à côte, duplication, liaison zoom/position entre fenêtres |
| `Viewer/ViewerWindow` + `ViewerState` | une fenêtre = un état propre (fichier, rang dans le dossier, zoom, décalage, rotation) |
| `Viewer/CanvasView` | rendu (NSScrollView/CALayer), ajuster, zoom molette/pincement, déplacement, pivoter |
| `Library/FolderIndex` | liste triée des images du dossier, surveillance (FSEvents), flèches ← → |
| `Decoders/` | ImageIO (JPEG, PNG, HEIC, TIFF, BMP, ICO, ICNS, JP2, RAW, AVIF/JXL selon macOS), `AnimatedImage` (GIF/WebP image par image), `PDFDocument` (PDFKit, multipage), `SketchPreview` |
| `UI/` | barre d'outils en pastilles, barre d'état, panneau Infos, vignettes repliables, tokens Flat Mat |
| `Settings/` | fond (clair/sombre/damier), tri, comportement d'ouverture, zoom par défaut |
| `Print/` | impression via NSPrintOperation |
| `Updater.swift` | mise à jour auto (modèle mBACKUP), `upd.*` |
| `About/AboutWindow` | fenêtre « À propos » modèle Socle |
| `L10n/` | `fr/en/es/it.lproj`, mêmes clés, aucun texte en dur |

## Données
Aucune base. Préférences dans `UserDefaults` ; dernier dossier/fenêtres restaurés (option). Pas de réseau hors mise à jour.

## Flux
1. Ouverture d'un fichier (Finder, glisser sur le Dock, ⌘O) → `WindowManager.open(url)` → nouvelle `ViewerWindow` (ou réutilise la fenêtre vide).
2. `FolderIndex` liste le dossier → `ViewerState.index`. ← → change d'image dans cette seule fenêtre.
3. Décodage asynchrone (miniature d'abord, pleine résolution ensuite), cache LRU par fenêtre.
4. Liaison (⌃⌘L) : les fenêtres liées partagent zoom et décalage via un `LinkGroup` (publisher Combine).
5. Mosaïque / côte à côte : `WindowManager` calcule les cadres sur l'écran courant.

## Design
Flat Mat clair/sombre (tokens Socle, accent encre, « m » orange `#d9622b` / `#f08a52` dans les titres et textes, jamais dans les menus). Icône Dock : à créer via iCONIQ.

## Build / livraison
`build.sh` (signature « sKYCRASH Local Signing », via `_tools/sign_app.sh`), entrée dans `build_all.sh`, version dev `.dev`, `release.sh` + notarisation seulement sur « compile, notarise et pousse ». Dépôt GitHub `starbudweiser/mVIEW` (privé au départ).

## Étapes
1. Squelette + une fenêtre + dossier + zoom/rotation. 2. Formats animés + PDF. 3. Multi-fenêtre (mosaïque, liaison). 4. Infos, vignettes, impression, réglages. 5. 4 langues, À propos, mise à jour auto, icône. 6. Tests, build local.
