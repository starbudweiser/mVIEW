// Couleurs Socle jusque dans la barre de titre : sable en clair, sombre commun en sombre.
import AppKit

extension NSWindow {
    @MainActor func sable() {
        titlebarAppearsTransparent = true
        backgroundColor = Mat.window
    }
}
