import SwiftUI

struct HomeView: View {
    @EnvironmentObject var store: Store
    @State private var category = "alle"
    @State private var query = ""
    @State private var selected: Item?
    @State private var showCompare = false
    @State private var showImport = false
    @State private var toast: String?

    private var filtered: [Item] {
        store.items.filter { (category == "alle" || $0.category == category) && $0.matches(query) }
    }
    private var usedCategories: [Category] {
        Category.all.filter { c in store.items.contains { $0.category == c.id } }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                if store.items.isEmpty {
                    EmptyHome(toast: $toast)
                } else {
                    VStack(alignment: .leading, spacing: 18) {
                        collections
                        HStack {
                            Text(category == "alle" ? "Zuletzt gemerkt" : Category.find(category).name).font(Theme.title(22))
                            Spacer()
                            if category == "immobilien" || filtered.contains(where: { !$0.fields.isEmpty }) {
                                Button("Vergleichen") { showCompare = true }.font(.subheadline)
                            }
                        }
                        .padding(.horizontal)
                        ItemGrid(items: filtered, selected: $selected).padding(.horizontal)
                        if filtered.isEmpty {
                            Text("Nichts gefunden.").foregroundStyle(.secondary).frame(maxWidth: .infinity).padding(.top, 30)
                        }
                    }
                    .padding(.bottom, 24)
                }
            }
            .background(Theme.ground)
            .navigationTitle("Merkliste")
            .searchable(text: $query, prompt: "Marke, Ort, Material …")
            .refreshable { store.reload() }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { PasteLinkButton { toast = $0 } }
                ToolbarItem(placement: .topBarTrailing) { moreMenu }
            }
            .sheet(item: $selected) { DetailView(item: $0) }
            .sheet(isPresented: $showCompare) { CompareView(items: filtered) }
            .fileImporter(isPresented: $showImport, allowedContentTypes: [.json]) { result in
                guard case .success(let url) = result else { return }
                let ok = url.startAccessingSecurityScopedResource()
                defer { if ok { url.stopAccessingSecurityScopedResource() } }
                if let data = try? Data(contentsOf: url) { toast = store.importData(data) ? "Wiederhergestellt" : "Datei nicht lesbar" }
            }
            .toast($toast)
            .task {
                // Nur für Vorschaubilder auf GitHub
                if ProcessInfo.processInfo.arguments.contains("-detail") { selected = store.items.first(where: { !$0.fields.isEmpty }) }
            }
        }
    }

    /// Sammlungen als große Kacheln mit dem neuesten Bild.
    private var collections: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                CollectionTile(title: "Alles", count: store.items.count, cover: store.items.first, on: category == "alle") { category = "alle" }
                ForEach(usedCategories) { c in
                    let items = store.items.filter { $0.category == c.id }
                    CollectionTile(title: c.name, count: items.count, cover: items.first(where: { !$0.image.isEmpty }) ?? items.first,
                                   on: category == c.id) { category = category == c.id ? "alle" : c.id }
                }
            }
            .padding(.horizontal)
        }
        .padding(.top, 4)
    }

    private var moreMenu: some View {
        Menu {
            if let data = store.exportData() {
                ShareLink(item: ExportFile(data: data), preview: SharePreview("Merkliste-Sicherung")) {
                    Label("Sicherung speichern", systemImage: "square.and.arrow.up")
                }
            }
            Button { showImport = true } label: { Label("Sicherung laden", systemImage: "square.and.arrow.down") }
        } label: { Image(systemName: "ellipsis.circle") }
    }
}

struct CollectionTile: View {
    let title: String
    let count: Int
    let cover: Item?
    let on: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .bottomLeading) {
                Group {
                    if let cover { ItemImage(item: cover, emojiSize: 34) } else { Rectangle().fill(Theme.soft) }
                }
                .frame(width: 128, height: 150)
                LinearGradient(colors: [.clear, .black.opacity(0.65)], startPoint: .center, endPoint: .bottom)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).font(.subheadline.weight(.semibold)).lineLimit(2)
                    Text("\(count)").font(.caption).opacity(0.85)
                }
                .foregroundStyle(.white).padding(10)
            }
            .frame(width: 128, height: 150)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.accent, lineWidth: on ? 3 : 0))
        }
        .buttonStyle(.plain)
    }
}

/// Leerer Start: erklärt Teilen → Merken in einem Bild.
struct EmptyHome: View {
    @Binding var toast: String?
    var body: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle().fill(Theme.accent.opacity(0.12)).frame(width: 140, height: 140)
                Image(systemName: "heart.text.square").font(.system(size: 56)).foregroundStyle(Theme.accent)
            }
            .padding(.top, 40)
            Text("Deine Merkliste ist noch leer").font(Theme.title(24)).multilineTextAlignment(.center)
            VStack(alignment: .leading, spacing: 14) {
                step(1, "Öffne etwas, das dir gefällt, z. B. in Safari oder Instagram.")
                step(2, "Tippe auf **Teilen** \(Image(systemName: "square.and.arrow.up")).")
                step(3, "Tippe auf **Merken**. Fertig.")
            }
            .padding(18).background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
            Text("„Merken“ nicht dabei? In der Teilen-Zeile ganz rechts auf **Mehr** tippen.")
                .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
            HStack(spacing: 8) {
                Text("Oder Link einfügen:").font(.subheadline)
                PasteLinkButton { toast = $0 }
            }
        }
        .padding(.horizontal, 24)
    }

    private func step(_ n: Int, _ text: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(n)").font(.subheadline.bold()).foregroundStyle(.white)
                .frame(width: 26, height: 26).background(Theme.accent, in: Circle())
            Text(text).font(.body)
            Spacer(minLength: 0)
        }
    }
}

extension Item {
    func matches(_ query: String) -> Bool {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        if q.isEmpty { return true }
        return ([title, brand, host, note, price, Category.find(category).name] + Array(fields.values))
            .joined(separator: " ").lowercased().contains(q)
    }
}
