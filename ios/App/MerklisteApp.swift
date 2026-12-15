import SwiftUI

@main
struct MerklisteApp: App {
    @StateObject private var store: Store = {
        let s = Store()
        // Nur für automatische Vorschaubilder: Startargument -demo füllt Beispiele ein.
        if ProcessInfo.processInfo.arguments.contains("-demo"), s.items.isEmpty { DemoData.fill(s) }
        return s
    }()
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

enum DemoData {
    static func fill(_ store: Store) {
        var flat = PageInfo(url: "https://www.example-immo.de/expose/1")
        flat.title = "Helle 3-Zimmer-Altbauwohnung mit Balkon"
        flat.text = "Kaufpreis: 489.000 € Wohnfläche ca. 78,5 m² 80331 München"
        var ring = PageInfo(url: "https://shop.example.com/solitaer-ring")
        ring.title = "Solitär Ring Weißgold"; ring.brand = "Atelier Nord"; ring.price = "1290 EUR"
        ring.text = "750 Weißgold mit Diamant"
        let coat = PageInfo(url: "https://www.zalando.de/wollmantel-camel-123456.html")
        var sofa = PageInfo(url: "https://shop.example.com/sofa")
        sofa.title = "Sofa Bouclé 3-Sitzer"; sofa.text = "Gestell aus Eiche, Bezug Bouclé"
        for p in [sofa, coat, ring, flat] { store.add(p) }
    }
}
