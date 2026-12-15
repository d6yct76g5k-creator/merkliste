import SwiftUI

@main
struct MerklisteApp: App {
    @StateObject private var store = Store()
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .tint(Color(red: 0.76, green: 0.25, blue: 0.05))
        }
        // Neues aus dem Teilen-Menü anzeigen, sobald die App wieder geöffnet wird.
        .onChange(of: phase) { _, p in if p == .active { store.reload() } }
    }
}
