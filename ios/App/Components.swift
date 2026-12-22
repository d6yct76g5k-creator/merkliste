import SwiftUI
import UniformTypeIdentifiers

/// Karte in der Sammlung: Bild 4:5, Titel, Preis/Marke, gleiche Höhe für alle.
struct ItemCard: View {
    let item: Item
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ItemImage(item: item)
                .aspectRatio(4 / 5, contentMode: .fit)
                .overlay(alignment: .topTrailing) {
                    if item.favorite {
                        Image(systemName: "heart.fill").font(.caption).foregroundStyle(.white)
                            .padding(7).background(Theme.accent, in: Circle()).padding(8)
                    }
                }
            VStack(alignment: .leading, spacing: 3) {
                Text(item.title).font(.subheadline.weight(.semibold))
                    .lineLimit(2, reservesSpace: true).multilineTextAlignment(.leading)
                Text(item.price.isEmpty ? item.brandOrHost : item.price)
                    .font(.footnote.weight(item.price.isEmpty ? .regular : .semibold))
                    .foregroundStyle(item.price.isEmpty ? .secondary : .primary).lineLimit(1)
                Text(item.factLine.isEmpty ? (item.price.isEmpty ? " " : item.brandOrHost) : item.factLine)
                    .font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            .padding(.horizontal, 10).padding(.vertical, 9)
        }
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: .black.opacity(0.06), radius: 6, y: 2)
    }
}

extension Item {
    /// Kurzzeile mit den wichtigsten Merkmalen, z. B. „78,5 m² · 3 Zi. · München“
    var factLine: String {
        var parts: [String] = []
        if let f = fields["flaeche"] { parts.append(f) }
        if let z = fields["zimmer"] { parts.append("\(z) Zi.") }
        if let o = fields["ort"] { parts.append(o.replacingOccurrences(of: "^\\d{4,5} ", with: "", options: .regularExpression)) }
        if let m = fields["material"] { parts.append(m) }
        return parts.joined(separator: " · ")
    }
}

/// Raster mit Karten; tippen öffnet das Detail.
struct ItemGrid: View {
    let items: [Item]
    @Binding var selected: Item?
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 158), spacing: 14)], spacing: 14) {
            ForEach(items) { item in
                Button { selected = item } label: { ItemCard(item: item) }
                    .buttonStyle(.plain)
                    .contextMenu {
                        if let url = URL(string: item.url) { Link(destination: url) { Label("Seite öffnen", systemImage: "safari") } }
                    }
            }
        }
    }
}

/// „Link einfügen“: nutzt Apples Einfügen-Knopf (ohne Rückfrage) und merkt den Link mit Bild und Details.
struct PasteLinkButton: View {
    @EnvironmentObject var store: Store
    var onResult: (String) -> Void

    var body: some View {
        PasteButton(payloadType: String.self) { strings in
            guard let text = strings.first, let info = PageInfo.fromText(text) else {
                onResult("Kein Link in der Zwischenablage"); return
            }
            Task {
                let r = await store.addEnriched(info)
                onResult(r.duplicate ? "War schon gemerkt" : "Gemerkt in \(Category.find(r.item.category).name)")
            }
        }
        .labelStyle(.iconOnly)
        .buttonBorderShape(.capsule)
    }
}

/// Kleine Meldung unten („Gemerkt in Mode“).
struct Toast: ViewModifier {
    @Binding var text: String?
    func body(content: Content) -> some View {
        content.overlay(alignment: .bottom) {
            if let text {
                Text(text).font(.subheadline.weight(.medium))
                    .padding(.horizontal, 18).padding(.vertical, 12)
                    .background(.regularMaterial, in: Capsule())
                    .padding(.bottom, 16)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .task(id: text) {
                        try? await Task.sleep(for: .seconds(2.4))
                        withAnimation { self.text = nil }
                    }
            }
        }
        .animation(.spring(duration: 0.3), value: text)
    }
}
extension View { func toast(_ text: Binding<String?>) -> some View { modifier(Toast(text: text)) } }

struct ExportFile: Transferable {
    let data: Data
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .json) { $0.data }.suggestedFileName("merkliste-sicherung.json")
    }
}
