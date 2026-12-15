import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @EnvironmentObject var store: Store
    @State private var category = "alle"
    @State private var brand: String?
    @State private var query = ""
    @State private var onlyFavorites = false
    @State private var selected: Item?
    @State private var showCompare = false
    @State private var showImport = false
    @State private var toast: String?

    private var filtered: [Item] {
        let q = query.lowercased()
        return store.items.filter { i in
            (category == "alle" || i.category == category) &&
            (brand == nil || i.brandOrHost == brand) &&
            (!onlyFavorites || i.favorite) &&
            (q.isEmpty || ([i.title, i.brand, i.host, i.note, i.price] + Array(i.fields.values)).joined(separator: " ").lowercased().contains(q))
        }
    }

    private var brands: [(String, Int)] {
        Dictionary(grouping: store.items, by: \.brandOrHost).map { ($0.key, $0.value.count) }.sorted { $0.1 > $1.1 }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                categoryBar
                if let brand {
                    HStack {
                        Text("Marke/Seite: \(brand)").font(.subheadline)
                        Button("Zurücksetzen") { self.brand = nil }.font(.subheadline)
                        Spacer()
                    }.padding(.horizontal)
                }
                if store.items.isEmpty { emptyState } else { grid }
            }
            .navigationTitle("Merkliste")
            .searchable(text: $query, prompt: "Marke, Ort, Material …")
            .toolbar { menu }
            .refreshable { store.reload() }
            .sheet(item: $selected) { item in DetailView(item: item) }
            .sheet(isPresented: $showCompare) { CompareView(items: filtered) }
            .fileImporter(isPresented: $showImport, allowedContentTypes: [.json]) { result in
                guard case .success(let url) = result else { return }
                let ok = url.startAccessingSecurityScopedResource()
                defer { if ok { url.stopAccessingSecurityScopedResource() } }
                if let data = try? Data(contentsOf: url) { flash(store.importData(data) ? "Wiederhergestellt" : "Datei nicht lesbar") }
            }
            .overlay(alignment: .bottom) {
                if let toast {
                    Text(toast).padding(.horizontal, 16).padding(.vertical, 10)
                        .background(.thinMaterial, in: Capsule()).padding(.bottom, 20)
                }
            }
        }
    }

    private var categoryBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip("✨ Alles", count: store.items.count, on: category == "alle") { category = "alle" }
                ForEach(Category.all) { c in
                    chip("\(c.emoji) \(c.name)", count: store.items.filter { $0.category == c.id }.count, on: category == c.id) { category = c.id }
                }
            }.padding(.horizontal)
        }.padding(.vertical, 6)
    }

    private func chip(_ title: String, count: Int, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) { Text(title); Text("\(count)").foregroundStyle(on ? .white.opacity(0.7) : .secondary) }
                .font(.subheadline).padding(.horizontal, 12).padding(.vertical, 8)
                .background(on ? Color.primary : Color(.secondarySystemBackground), in: Capsule())
                .foregroundStyle(on ? Color(.systemBackground) : .primary)
        }.buttonStyle(.plain)
    }

    private var grid: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 160), spacing: 12)], spacing: 12) {
            ForEach(filtered) { item in
                Button { selected = item } label: { Card(item: item) }.buttonStyle(.plain)
            }
        }.padding(.horizontal)
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Noch nichts gemerkt").font(.title2.bold())
            Text("Öffne in Safari oder einer anderen App etwas, das dir gefällt, tippe auf **Teilen** und dann auf **Merken**.")
            Text("Wenn „Merken“ nicht in der Reihe steht: ganz rechts auf **Mehr** tippen und es einschalten.")
                .foregroundStyle(.secondary)
        }.padding().frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14)).padding()
    }

    @ToolbarContentBuilder private var menu: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Menu {
                Button { pasteLink() } label: { Label("Link aus Zwischenablage merken", systemImage: "doc.on.clipboard") }
                Toggle(isOn: $onlyFavorites) { Label("Nur Favoriten", systemImage: "heart") }
                Button { showCompare = true } label: { Label("Vergleichen", systemImage: "tablecells") }
                Menu {
                    ForEach(brands.prefix(40), id: \.0) { b, n in Button("\(b) (\(n))") { brand = b; category = "alle" } }
                } label: { Label("Marken & Seiten", systemImage: "tag") }
                Divider()
                if let data = store.exportData() {
                    ShareLink(item: ExportFile(data: data), preview: SharePreview("Merkliste-Sicherung")) {
                        Label("Sichern", systemImage: "square.and.arrow.up")
                    }
                }
                Button { showImport = true } label: { Label("Wiederherstellen", systemImage: "square.and.arrow.down") }
            } label: { Image(systemName: "ellipsis.circle") }
        }
    }

    private func pasteLink() {
        guard let text = UIPasteboard.general.string ?? UIPasteboard.general.url?.absoluteString,
              let info = PageInfo.fromText(text) else { flash("Kein Link in der Zwischenablage"); return }
        let r = store.add(info)
        flash(r.duplicate ? "War schon gemerkt" : "Gemerkt unter \(Category.find(r.item.category).name)")
    }

    private func flash(_ text: String) {
        withAnimation { toast = text }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { withAnimation { toast = nil } }
    }
}

struct ExportFile: Transferable {
    let data: Data
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .json) { $0.data }.suggestedFileName("merkliste.json")
    }
}

struct Card: View {
    let item: Item
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Color(.secondarySystemBackground)
                .aspectRatio(4 / 5, contentMode: .fit)
                .overlay {
                    AsyncImage(url: item.imageURL) { img in img.resizable().scaledToFill() } placeholder: {
                        Text(Category.find(item.category).emoji).font(.system(size: 40))
                    }
                }
                .overlay(alignment: .topTrailing) {
                    if item.favorite {
                        Image(systemName: "heart.fill").foregroundStyle(.tint).padding(6)
                            .background(.regularMaterial, in: Circle()).padding(8)
                    }
                }
                .clipped()
            VStack(alignment: .leading, spacing: 4) {
                Text(item.title).font(.subheadline.weight(.semibold)).lineLimit(2).multilineTextAlignment(.leading)
                Text([item.price, item.brandOrHost].filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                let chips = item.sortedFields.filter { $0.0 != "preis" && $0.0 != "miete" }
                if !chips.isEmpty {
                    Text(chips.map { "\(FieldLabel.name($0.0)): \($0.1)" }.joined(separator: " · "))
                        .font(.caption2).foregroundStyle(.secondary).lineLimit(2)
                }
            }.padding(10)
        }
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color(.separator).opacity(0.5)))
    }
}
