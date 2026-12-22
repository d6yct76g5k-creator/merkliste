import SwiftUI

/// Alle Marken und Seiten, von denen du etwas gemerkt hast.
struct BrandsView: View {
    @EnvironmentObject var store: Store
    @State private var query = ""

    private var brands: [(name: String, items: [Item])] {
        Dictionary(grouping: store.items, by: \.brandOrHost)
            .map { (name: $0.key, items: $0.value) }
            .filter { query.isEmpty || $0.name.localizedCaseInsensitiveContains(query) }
            .sorted { $0.items.count == $1.items.count ? $0.name < $1.name : $0.items.count > $1.items.count }
    }

    var body: some View {
        NavigationStack {
            List {
                if brands.isEmpty {
                    Text("Hier erscheinen die Marken und Seiten, von denen du etwas merkst.").foregroundStyle(.secondary)
                }
                ForEach(brands, id: \.name) { b in
                    NavigationLink { BrandDetail(name: b.name) } label: {
                        HStack(spacing: 12) {
                            HStack(spacing: -14) {
                                ForEach(b.items.prefix(3)) { i in
                                    ItemImage(item: i, emojiSize: 16).frame(width: 40, height: 48)
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.card, lineWidth: 2))
                                }
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(b.name).font(.body.weight(.semibold))
                                Text(Set(b.items.map { Category.find($0.category).name }).sorted().joined(separator: ", "))
                                    .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                            }
                            Spacer()
                            Text("\(b.items.count)").foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                    .listRowBackground(Theme.card)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.ground)
            .navigationTitle("Marken")
            .searchable(text: $query, prompt: "Marke suchen")
        }
    }
}

struct BrandDetail: View {
    @EnvironmentObject var store: Store
    let name: String
    @State private var selected: Item?
    var body: some View {
        ScrollView {
            ItemGrid(items: store.items.filter { $0.brandOrHost == name }, selected: $selected).padding()
        }
        .background(Theme.ground)
        .navigationTitle(name)
        .sheet(item: $selected) { DetailView(item: $0) }
    }
}

struct FavoritesView: View {
    @EnvironmentObject var store: Store
    @State private var selected: Item?
    var body: some View {
        NavigationStack {
            ScrollView {
                let favs = store.items.filter(\.favorite)
                if favs.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "heart").font(.system(size: 44)).foregroundStyle(Theme.accent)
                        Text("Noch keine Favoriten").font(Theme.title(22))
                        Text("Tippe in einem Eintrag oben links aufs Herz.").foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity).padding(.top, 80)
                } else {
                    ItemGrid(items: favs, selected: $selected).padding()
                }
            }
            .background(Theme.ground)
            .navigationTitle("Favoriten")
            .sheet(item: $selected) { DetailView(item: $0) }
        }
    }
}
