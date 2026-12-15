import SwiftUI

struct DetailView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State var item: Item
    @State private var confirmDelete = false

    var body: some View {
        NavigationStack {
            Form {
                if let url = item.imageURL {
                    Section {
                        AsyncImage(url: url) { img in img.resizable().scaledToFit() } placeholder: { ProgressView() }
                            .frame(maxWidth: .infinity, maxHeight: 320)
                    }.listRowInsets(EdgeInsets())
                }
                Section {
                    Text(item.title).font(.headline)
                    if !item.price.isEmpty { LabeledContent("Preis", value: item.price) }
                    if !item.brand.isEmpty { LabeledContent("Marke", value: item.brand) }
                    LabeledContent("Seite", value: item.host)
                    ForEach(item.sortedFields.filter { $0.0 != "preis" && $0.0 != "miete" }, id: \.0) { k, v in
                        LabeledContent(FieldLabel.name(k), value: v)
                    }
                    if let url = URL(string: item.url) { Link("Seite öffnen", destination: url) }
                }
                Section {
                    Picker("Kategorie", selection: $item.category) {
                        ForEach(Category.all) { c in Text("\(c.emoji) \(c.name)").tag(c.id) }
                    }
                    Toggle("Favorit", isOn: $item.favorite)
                    TextField("Notiz", text: $item.note, axis: .vertical).lineLimit(3...8)
                }
                Section {
                    Button("Löschen", role: .destructive) { confirmDelete = true }
                } footer: {
                    Text("Gemerkt am \(item.savedAt.formatted(date: .long, time: .omitted))")
                }
            }
            .navigationTitle(Category.find(item.category).name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Fertig") { store.update(item); dismiss() } } }
            .onDisappear { store.update(item) }
            .confirmationDialog("Eintrag löschen?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Löschen", role: .destructive) { store.delete(item.id); dismiss() }
            }
        }
    }
}

/// Vergleich, z. B. mehrerer Wohnungen: eine Zeile je Eintrag mit allen Merkmalen.
struct CompareView: View {
    let items: [Item]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(items) { item in
                VStack(alignment: .leading, spacing: 6) {
                    Text(item.title).font(.subheadline.weight(.semibold)).lineLimit(2)
                    Text([item.price, item.brandOrHost].filter { !$0.isEmpty }.joined(separator: " · "))
                        .font(.caption).foregroundStyle(.secondary)
                    let f = item.sortedFields.filter { $0.0 != "preis" && $0.0 != "miete" }
                    if !f.isEmpty {
                        Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 2) {
                            ForEach(f, id: \.0) { k, v in
                                GridRow { Text(FieldLabel.name(k)).foregroundStyle(.secondary); Text(v) }
                            }
                        }.font(.caption)
                    }
                    if !item.note.isEmpty { Text(item.note).font(.caption).italic() }
                }
            }
            .navigationTitle("Vergleich")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Fertig") { dismiss() } } }
        }
    }
}
