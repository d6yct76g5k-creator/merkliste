import SwiftUI

struct DetailView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State var item: Item
    @State private var confirmDelete = false
    @State private var other: Item?

    private var sameBrand: [Item] {
        store.items.filter { $0.id != item.id && $0.brandOrHost == item.brandOrHost }
    }
    private var facts: [(String, String)] {
        item.sortedFields.filter { $0.0 != "preis" && $0.0 != "miete" }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    ItemImage(item: item, emojiSize: 72)
                        .frame(maxWidth: .infinity).frame(height: 420)
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))

                    VStack(alignment: .leading, spacing: 6) {
                        Text(item.brandOrHost.uppercased()).font(.caption.weight(.semibold)).foregroundStyle(.secondary).kerning(0.6)
                        Text(item.title).font(Theme.title(26))
                        if !item.price.isEmpty {
                            Text(item.fields["miete"] != nil ? "\(item.price) Miete" : item.price).font(.title3.weight(.semibold))
                        }
                    }

                    if !facts.isEmpty {
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                            ForEach(facts, id: \.0) { k, v in
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(FieldLabel.name(k)).font(.caption).foregroundStyle(.secondary)
                                    Text(v).font(.subheadline.weight(.semibold)).lineLimit(2)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(12).background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
                            }
                        }
                    }

                    if let url = URL(string: item.url) {
                        Button { openURL(url) } label: {
                            Label("Seite öffnen", systemImage: "safari").font(.headline)
                                .frame(maxWidth: .infinity).padding(.vertical, 14)
                        }
                        .buttonStyle(.borderedProminent).buttonBorderShape(.capsule)
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Menu {
                            Picker("Kategorie", selection: $item.category) {
                                ForEach(Category.all) { c in Text("\(c.emoji) \(c.name)").tag(c.id) }
                            }
                        } label: {
                            HStack {
                                Text("Kategorie").foregroundStyle(.secondary)
                                Spacer()
                                Text("\(Category.find(item.category).emoji) \(Category.find(item.category).name)")
                                Image(systemName: "chevron.up.chevron.down").font(.caption).foregroundStyle(.secondary)
                            }
                            .padding(14).background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
                        }
                        .tint(.primary)
                        TextField("Notiz hinzufügen …", text: $item.note, axis: .vertical)
                            .lineLimit(2...6)
                            .padding(14).background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
                    }

                    if !sameBrand.isEmpty {
                        Text("Mehr von \(item.brandOrHost)").font(Theme.title(20)).padding(.top, 6)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(sameBrand.prefix(12)) { o in
                                    Button { other = o } label: { ItemCard(item: o).frame(width: 150) }.buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    Text("Gemerkt am \(item.savedAt.formatted(date: .long, time: .omitted))")
                        .font(.footnote).foregroundStyle(.secondary).frame(maxWidth: .infinity)
                        .padding(.top, 8)
                }
                .padding(.horizontal, 18).padding(.bottom, 30)
            }
            .background(Theme.ground)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { item.favorite.toggle() } label: {
                        Image(systemName: item.favorite ? "heart.fill" : "heart")
                    }
                    .accessibilityLabel(item.favorite ? "Favorit entfernen" : "Als Favorit")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        if let url = URL(string: item.url) { ShareLink(item: url) { Label("Teilen", systemImage: "square.and.arrow.up") } }
                        Button(role: .destructive) { confirmDelete = true } label: { Label("Löschen", systemImage: "trash") }
                    } label: { Image(systemName: "ellipsis.circle") }
                }
                ToolbarItem(placement: .confirmationAction) { Button("Fertig") { dismiss() } }
            }
            .onChange(of: item) { _, new in store.update(new) }
            .confirmationDialog("Eintrag löschen?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Löschen", role: .destructive) { store.delete(item.id); dismiss() }
            }
            .sheet(item: $other) { DetailView(item: $0) }
        }
    }
}

/// Vergleich, z. B. mehrerer Wohnungen, nebeneinander als Karten.
struct CompareView: View {
    let items: [Item]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(items) { item in
                        HStack(alignment: .top, spacing: 12) {
                            ItemImage(item: item, emojiSize: 28).frame(width: 84, height: 104)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.title).font(.subheadline.weight(.semibold)).lineLimit(2)
                                if !item.price.isEmpty { Text(item.price).font(.subheadline) }
                                ForEach(item.sortedFields.filter { $0.0 != "preis" && $0.0 != "miete" }, id: \.0) { k, v in
                                    HStack(spacing: 6) {
                                        Text(FieldLabel.name(k)).foregroundStyle(.secondary)
                                        Text(v)
                                    }.font(.caption)
                                }
                                if !item.note.isEmpty { Text(item.note).font(.caption).italic().foregroundStyle(.secondary) }
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(12).background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
                    }
                }
                .padding()
            }
            .background(Theme.ground)
            .navigationTitle("Vergleich")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Fertig") { dismiss() } } }
        }
    }
}
