import Foundation

/// Speichert alles als JSON-Datei im gemeinsamen App-Group-Ordner,
/// damit App und Teilen-Erweiterung dieselbe Liste sehen.
struct Library: Codable {
    var items: [Item] = []
    var learned: [String: String] = [:]   // Website → Kategorie, gelernt aus deinen Korrekturen

    init() {}
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        items = try c.decodeIfPresent([Item].self, forKey: .items) ?? []
        learned = try c.decodeIfPresent([String: String].self, forKey: .learned) ?? [:]
    }
}

final class Store: ObservableObject {
    @Published private(set) var library = Library()

    private let fileURL: URL = {
        let base = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: AppGroup.id)
            ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("merkliste.json")
    }()

    private let encoder: JSONEncoder = { let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601; return e }()
    private let decoder: JSONDecoder = { let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601; return d }()

    init() { reload() }

    var items: [Item] { library.items }

    func reload() {
        guard let data = try? Data(contentsOf: fileURL),
              let lib = try? decoder.decode(Library.self, from: data) else { return }
        library = lib
    }

    private func persist() {
        guard let data = try? encoder.encode(library) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    /// Neue Seite merken. Gibt den Eintrag zurück und ob er schon da war.
    @discardableResult
    func add(_ input: PageInfo) -> (item: Item, duplicate: Bool) {
        reload()
        if let existing = library.items.first(where: { $0.url == input.url }) { return (existing, true) }
        var info = input
        if info.host.isEmpty, let h = URL(string: info.url)?.host { info.host = h.replacingOccurrences(of: "www.", with: "") }
        if info.title.isEmpty { info.title = Self.titleFromURL(info.url, host: info.host) }
        let result = Classifier.shared.classify(info, learned: library.learned)
        var item = Item(url: info.url, host: info.host, title: String(info.title.prefix(200)),
                        description: info.description, image: info.image, price: info.price, brand: info.brand,
                        category: result.category, fields: result.fields)
        if item.category == "immobilien", item.brand.range(of: "immo|scout|welt|willhaben|kleinanzeigen", options: [.regularExpression, .caseInsensitive]) != nil {
            item.brand = ""
        }
        if item.price.isEmpty { item.price = result.fields["preis"] ?? result.fields["miete"] ?? "" }
        library.items.insert(item, at: 0)
        persist()
        return (item, false)
    }

    /// Merken mit Nachladen von Bild, Titel und Merkmalen aus dem Link.
    func addEnriched(_ input: PageInfo) async -> (item: Item, duplicate: Bool, info: PageInfo) {
        reload()
        if let existing = library.items.first(where: { $0.url == input.url }) { return (existing, true, input) }
        let info = await PageFetcher.enrich(input)
        let r = await MainActor.run { add(info) }
        return (r.item, r.duplicate, info)
    }

    private var refreshed = Set<String>()

    /// Einträge ohne Bild (z. B. aus älteren Versionen) einmal pro Start nachladen.
    func refreshMissing() async {
        let todo = await MainActor.run { items.filter { $0.image.isEmpty && !refreshed.contains($0.id) }.prefix(8).map { $0 } }
        for old in todo {
            await MainActor.run { _ = refreshed.insert(old.id) }
            let info = await PageFetcher.enrich(PageInfo(url: old.url))
            await MainActor.run {
                reload()
                guard var item = library.items.first(where: { $0.id == old.id }) else { return }
                if item.image.isEmpty { item.image = info.image }
                if item.title.hasPrefix("Seite auf") || item.title == item.url, !info.title.isEmpty { item.title = String(info.title.prefix(200)) }
                if item.brand.isEmpty { item.brand = info.brand }
                if item.price.isEmpty { item.price = info.price }
                if item.fields.isEmpty { item.fields = Classifier.shared.fields(info, category: item.category) }
                if let i = library.items.firstIndex(where: { $0.id == item.id }) { library.items[i] = item; persist() }
            }
        }
    }

    func update(_ item: Item) {
        reload()
        guard let i = library.items.firstIndex(where: { $0.id == item.id }) else { return }
        if library.items[i].category != item.category { library.learned[item.host] = item.category }
        library.items[i] = item
        persist()
    }

    func delete(_ id: String) {
        reload()
        library.items.removeAll { $0.id == id }
        persist()
    }

    func exportData() -> Data? { try? encoder.encode(library) }

    func importData(_ data: Data) -> Bool {
        guard let other = try? decoder.decode(Library.self, from: data) else { return false }
        reload()
        let urls = Set(library.items.map(\.url))
        library.items += other.items.filter { !urls.contains($0.url) }
        library.items.sort { $0.savedAt > $1.savedAt }
        library.learned.merge(other.learned) { mine, _ in mine }
        persist()
        return true
    }

    /// „…/mantel-camel-123456.html“ → „Mantel camel“
    static func titleFromURL(_ url: String, host: String) -> String {
        guard let u = URL(string: url) else { return url }
        var slug = u.lastPathComponent.removingPercentEncoding ?? ""
        if let dot = slug.lastIndex(of: "."), slug.distance(from: dot, to: slug.endIndex) <= 6 { slug = String(slug[..<dot]) }
        slug = slug.replacingOccurrences(of: "[-_+]+", with: " ", options: .regularExpression)
            .replacingOccurrences(of: "\\b\\d{5,}\\b", with: "", options: .regularExpression)
            .replacingOccurrences(of: "\\s\\d{1,4}$", with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
        if slug.count > 3, slug.range(of: "^\\w{20,}$", options: .regularExpression) == nil, slug != "/" {
            return slug.prefix(1).uppercased() + slug.dropFirst()
        }
        return "Seite auf \(host)"
    }
}
