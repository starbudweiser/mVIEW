// mVIEW — textes de l'interface (français d'abord, anglais, espagnol, italien ; mêmes clés dans chaque table).
import Foundation

enum L {
    static let lang: String = {
        for id in Locale.preferredLanguages {
            let code = String(id.prefix(2)).lowercased()
            if tables[code] != nil { return code }
        }
        return "en"
    }()
    static var locale: Locale { Locale(identifier: lang) }
    static func t(_ key: String, _ args: CVarArg...) -> String {
        let s = tables[lang]?[key] ?? tables["en"]?[key] ?? key
        return args.isEmpty ? s : String(format: s, locale: locale, arguments: args)
    }
    static func date(_ d: Date) -> String { d.formatted(Date.FormatStyle(date: .abbreviated, time: .shortened).locale(locale)) }

    static let tables: [String: [String: String]] = ["fr": fr, "en": en, "es": es, "it": it]

    private static let fr: [String: String] = [
        "app.tagline": "Visionneuse d'images multi-fenêtres",
        "menu.about": "À propos de mVIEW", "menu.settings": "Réglages…", "menu.hide": "Masquer mVIEW", "menu.quit": "Quitter mVIEW",
        "menu.file": "Fichier", "menu.open": "Ouvrir…", "menu.new": "Nouvelle fenêtre", "menu.close": "Fermer", "menu.reveal": "Afficher dans le Finder", "menu.print": "Imprimer…",
        "menu.view": "Présentation", "menu.zoomIn": "Zoom avant", "menu.zoomOut": "Zoom arrière", "menu.fit": "Ajuster à la fenêtre", "menu.actual": "Taille réelle",
        "menu.rotL": "Pivoter à gauche", "menu.rotR": "Pivoter à droite", "menu.info": "Informations", "menu.play": "Lecture / pause de l'animation",
        "menu.window": "Fenêtre", "win.dup": "Dupliquer dans une nouvelle fenêtre", "win.side": "Placer côte à côte", "win.tile": "Mosaïque de toutes les fenêtres",
        "win.link": "Lier zoom et position", "win.min": "Placer dans le Dock",
        "nav.prev": "Image précédente", "nav.next": "Image suivante", "tb.zoomOut": "Zoom arrière", "tb.fit": "Ajuster", "tb.zoomIn": "Zoom avant",
        "tb.rotL": "Pivoter à gauche", "tb.rotR": "Pivoter à droite", "tb.info": "Informations", "tb.print": "Imprimer",
        "pill.fit": "Ajusté · %d %%", "pill.zoom": "%d %%", "pill.page": "page %d / %d", "pill.frames": "%d images",
        "info.name": "Nom", "info.size": "Taille", "info.dims": "Dimensions", "info.format": "Format", "info.profile": "Profil", "info.modified": "Modifié", "info.pages": "Pages", "info.frames": "Images",
        "empty.title": "Ouvre une image.\nCommence à parcourir.", "empty.body": "Glisse un fichier ou un dossier ici, ou utilise ⌘O.\nJPEG · PNG · HEIC · GIF · WebP · TIFF · RAW · PDF…",
        "err.open": "Impossible d'ouvrir ce fichier.", "win.none": "Aucune image",
        "set.title": "Réglages", "set.bg": "Fond de l'image", "bg.auto": "Auto", "bg.light": "Clair", "bg.dark": "Sombre", "bg.checker": "Damier",
        "set.sort": "Tri du dossier", "sort.name": "Nom", "sort.date": "Date", "sort.size": "Taille",
        "set.zoom": "Zoom à l'ouverture", "zoom.fit": "Ajusté", "zoom.actual": "100 %",
        "set.autoplay": "Lire les GIF / WebP animés automatiquement", "set.multi": "Ouvrir plusieurs fichiers dans des fenêtres séparées",
        "about.group": "DESKTOP MAC TOOLKIT", "about.by": "par Starbudweiser", "about.version": "Version %@",
    ]
    private static let en: [String: String] = [
        "app.tagline": "Multi-window image viewer",
        "menu.about": "About mVIEW", "menu.settings": "Settings…", "menu.hide": "Hide mVIEW", "menu.quit": "Quit mVIEW",
        "menu.file": "File", "menu.open": "Open…", "menu.new": "New Window", "menu.close": "Close", "menu.reveal": "Show in Finder", "menu.print": "Print…",
        "menu.view": "View", "menu.zoomIn": "Zoom In", "menu.zoomOut": "Zoom Out", "menu.fit": "Fit to Window", "menu.actual": "Actual Size",
        "menu.rotL": "Rotate Left", "menu.rotR": "Rotate Right", "menu.info": "Get Info", "menu.play": "Play / Pause Animation",
        "menu.window": "Window", "win.dup": "Duplicate in New Window", "win.side": "Arrange Side by Side", "win.tile": "Tile All Windows",
        "win.link": "Link Zoom and Position", "win.min": "Minimize",
        "nav.prev": "Previous image", "nav.next": "Next image", "tb.zoomOut": "Zoom Out", "tb.fit": "Fit", "tb.zoomIn": "Zoom In",
        "tb.rotL": "Rotate Left", "tb.rotR": "Rotate Right", "tb.info": "Info", "tb.print": "Print",
        "pill.fit": "Fit · %d%%", "pill.zoom": "%d%%", "pill.page": "page %d / %d", "pill.frames": "%d frames",
        "info.name": "Name", "info.size": "Size", "info.dims": "Dimensions", "info.format": "Format", "info.profile": "Profile", "info.modified": "Modified", "info.pages": "Pages", "info.frames": "Frames",
        "empty.title": "Open an image.\nStart browsing.", "empty.body": "Drop a file or folder here, or press ⌘O.\nJPEG · PNG · HEIC · GIF · WebP · TIFF · RAW · PDF…",
        "err.open": "This file can't be opened.", "win.none": "No image",
        "set.title": "Settings", "set.bg": "Image background", "bg.auto": "Auto", "bg.light": "Light", "bg.dark": "Dark", "bg.checker": "Checkerboard",
        "set.sort": "Folder order", "sort.name": "Name", "sort.date": "Date", "sort.size": "Size",
        "set.zoom": "Zoom on open", "zoom.fit": "Fit", "zoom.actual": "100%",
        "set.autoplay": "Play animated GIF / WebP automatically", "set.multi": "Open several files in separate windows",
        "about.group": "DESKTOP MAC TOOLKIT", "about.by": "by Starbudweiser", "about.version": "Version %@",
    ]
    private static let es: [String: String] = [
        "app.tagline": "Visor de imágenes multiventana",
        "menu.about": "Acerca de mVIEW", "menu.settings": "Ajustes…", "menu.hide": "Ocultar mVIEW", "menu.quit": "Salir de mVIEW",
        "menu.file": "Archivo", "menu.open": "Abrir…", "menu.new": "Nueva ventana", "menu.close": "Cerrar", "menu.reveal": "Mostrar en el Finder", "menu.print": "Imprimir…",
        "menu.view": "Visualización", "menu.zoomIn": "Acercar", "menu.zoomOut": "Alejar", "menu.fit": "Ajustar a la ventana", "menu.actual": "Tamaño real",
        "menu.rotL": "Girar a la izquierda", "menu.rotR": "Girar a la derecha", "menu.info": "Información", "menu.play": "Reproducir / pausar animación",
        "menu.window": "Ventana", "win.dup": "Duplicar en una nueva ventana", "win.side": "Colocar en paralelo", "win.tile": "Mosaico de todas las ventanas",
        "win.link": "Enlazar zoom y posición", "win.min": "Minimizar",
        "nav.prev": "Imagen anterior", "nav.next": "Imagen siguiente", "tb.zoomOut": "Alejar", "tb.fit": "Ajustar", "tb.zoomIn": "Acercar",
        "tb.rotL": "Girar a la izquierda", "tb.rotR": "Girar a la derecha", "tb.info": "Información", "tb.print": "Imprimir",
        "pill.fit": "Ajustado · %d %%", "pill.zoom": "%d %%", "pill.page": "página %d / %d", "pill.frames": "%d fotogramas",
        "info.name": "Nombre", "info.size": "Tamaño", "info.dims": "Dimensiones", "info.format": "Formato", "info.profile": "Perfil", "info.modified": "Modificado", "info.pages": "Páginas", "info.frames": "Fotogramas",
        "empty.title": "Abre una imagen.\nEmpieza a explorar.", "empty.body": "Suelta un archivo o una carpeta aquí, o pulsa ⌘O.\nJPEG · PNG · HEIC · GIF · WebP · TIFF · RAW · PDF…",
        "err.open": "No se puede abrir este archivo.", "win.none": "Sin imagen",
        "set.title": "Ajustes", "set.bg": "Fondo de la imagen", "bg.auto": "Auto", "bg.light": "Claro", "bg.dark": "Oscuro", "bg.checker": "Damero",
        "set.sort": "Orden de la carpeta", "sort.name": "Nombre", "sort.date": "Fecha", "sort.size": "Tamaño",
        "set.zoom": "Zoom al abrir", "zoom.fit": "Ajustado", "zoom.actual": "100 %",
        "set.autoplay": "Reproducir GIF / WebP animados automáticamente", "set.multi": "Abrir varios archivos en ventanas separadas",
        "about.group": "DESKTOP MAC TOOLKIT", "about.by": "por Starbudweiser", "about.version": "Versión %@",
    ]
    private static let it: [String: String] = [
        "app.tagline": "Visualizzatore di immagini multifinestra",
        "menu.about": "Informazioni su mVIEW", "menu.settings": "Impostazioni…", "menu.hide": "Nascondi mVIEW", "menu.quit": "Esci da mVIEW",
        "menu.file": "File", "menu.open": "Apri…", "menu.new": "Nuova finestra", "menu.close": "Chiudi", "menu.reveal": "Mostra nel Finder", "menu.print": "Stampa…",
        "menu.view": "Vista", "menu.zoomIn": "Ingrandisci", "menu.zoomOut": "Riduci", "menu.fit": "Adatta alla finestra", "menu.actual": "Dimensione reale",
        "menu.rotL": "Ruota a sinistra", "menu.rotR": "Ruota a destra", "menu.info": "Informazioni", "menu.play": "Riproduci / pausa animazione",
        "menu.window": "Finestra", "win.dup": "Duplica in una nuova finestra", "win.side": "Affianca", "win.tile": "Mosaico di tutte le finestre",
        "win.link": "Collega zoom e posizione", "win.min": "Riduci a icona",
        "nav.prev": "Immagine precedente", "nav.next": "Immagine successiva", "tb.zoomOut": "Riduci", "tb.fit": "Adatta", "tb.zoomIn": "Ingrandisci",
        "tb.rotL": "Ruota a sinistra", "tb.rotR": "Ruota a destra", "tb.info": "Informazioni", "tb.print": "Stampa",
        "pill.fit": "Adattato · %d%%", "pill.zoom": "%d%%", "pill.page": "pagina %d / %d", "pill.frames": "%d fotogrammi",
        "info.name": "Nome", "info.size": "Dimensione", "info.dims": "Dimensioni", "info.format": "Formato", "info.profile": "Profilo", "info.modified": "Modificato", "info.pages": "Pagine", "info.frames": "Fotogrammi",
        "empty.title": "Apri un'immagine.\nInizia a sfogliare.", "empty.body": "Trascina qui un file o una cartella, oppure premi ⌘O.\nJPEG · PNG · HEIC · GIF · WebP · TIFF · RAW · PDF…",
        "err.open": "Impossibile aprire questo file.", "win.none": "Nessuna immagine",
        "set.title": "Impostazioni", "set.bg": "Sfondo dell'immagine", "bg.auto": "Auto", "bg.light": "Chiaro", "bg.dark": "Scuro", "bg.checker": "Scacchiera",
        "set.sort": "Ordine della cartella", "sort.name": "Nome", "sort.date": "Data", "sort.size": "Dimensione",
        "set.zoom": "Zoom all'apertura", "zoom.fit": "Adattato", "zoom.actual": "100%",
        "set.autoplay": "Riproduci automaticamente GIF / WebP animate", "set.multi": "Apri più file in finestre separate",
        "about.group": "DESKTOP MAC TOOLKIT", "about.by": "di Starbudweiser", "about.version": "Versione %@",
    ]
}
