import SwiftUI

@main
struct MerklisteApp: App {
    @StateObject private var store: Store = {
        let s = Store()
        // Nur für automatische Vorschaubilder auf GitHub: Startargument -demo füllt Beispiele ein.
        if ProcessInfo.processInfo.arguments.contains("-demo"), s.items.isEmpty { DemoData.fill(s) }
        return s
    }()
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .tint(Theme.accent)
        }
        // Neues aus dem Teilen-Menü zeigen, sobald die App wieder offen ist.
        .onChange(of: phase) { _, p in
            if p == .active { store.reload(); Task { await store.refreshMissing() } }
        }
    }
}

struct RootView: View {
    @AppStorage("onboarded") private var onboarded = false
    private let args = ProcessInfo.processInfo.arguments

    var body: some View {
        if onboarded || args.contains("-skipOnboarding") { MainTabs(startTab: args.contains("-brands") ? 1 : 0) }
        else { OnboardingView { onboarded = true } }
    }
}

struct MainTabs: View {
    @State var startTab: Int
    var body: some View {
        TabView(selection: $startTab) {
            HomeView().tabItem { Label("Sammlung", systemImage: "square.grid.2x2") }.tag(0)
            BrandsView().tabItem { Label("Marken", systemImage: "tag") }.tag(1)
            FavoritesView().tabItem { Label("Favoriten", systemImage: "heart") }.tag(2)
        }
    }
}

enum DemoData {
    static func fill(_ store: Store) {
        func page(_ url: String, _ title: String, image: String, brand: String = "", price: String = "", text: String = "") -> PageInfo {
            var p = PageInfo(url: url); p.title = title; p.image = image; p.brand = brand; p.price = price; p.text = text; return p
        }
        let pages = [
            page("https://shop.example.com/vase", "Keramikvase Sand, handgemacht", image: "https://picsum.photos/seed/vase/600/750", brand: "Studio Lehm", price: "89 EUR", text: "Keramik"),
            page("https://www.zalando.de/wollmantel-camel.html", "Wollmantel oversized Camel", image: "https://picsum.photos/seed/coat/600/750", brand: "Arket", price: "249 EUR", text: "Mantel aus Wolle"),
            page("https://shop.example.com/sofa", "Sofa Bouclé 3-Sitzer", image: "https://picsum.photos/seed/sofa/600/750", brand: "Bolia", price: "2.390 EUR", text: "Gestell aus Eiche, Bezug Bouclé"),
            page("https://shop.example.com/solitaer-ring", "Solitär Ring Weißgold", image: "https://picsum.photos/seed/ring/600/750", brand: "Atelier Nord", price: "1.290 EUR", text: "750 Weißgold mit Diamant"),
            page("https://www.example-immo.de/expose/2", "Penthouse mit Dachterrasse am Park", image: "https://picsum.photos/seed/penthouse/600/750", text: "Kaufpreis: 1.150.000 € Wohnfläche 132 m² 4 Zimmer 10115 Berlin"),
            page("https://www.example-immo.de/expose/1", "Helle 3-Zimmer-Altbauwohnung mit Balkon", image: "https://picsum.photos/seed/altbau/600/750", text: "Kaufpreis: 489.000 € Wohnfläche ca. 78,5 m² 3 Zimmer 80331 München"),
        ]
        for p in pages { store.add(p) }
        if var first = store.items.first(where: { $0.title.contains("Altbau") }) { first.favorite = true; first.note = "Besichtigung anfragen"; store.update(first) }
    }
}
