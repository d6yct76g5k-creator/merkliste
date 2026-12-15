import Foundation

/// Gemeinsame Kennung für App und Teilen-Erweiterung. Muss zu den Entitlements passen.
enum AppGroup {
    static let id = "group.com.example.merkliste"
}

struct Category: Identifiable, Hashable {
    let id: String
    let name: String
    let emoji: String

    static let all: [Category] = [
        .init(id: "mode", name: "Mode", emoji: "👗"),
        .init(id: "schmuck", name: "Schmuck & Uhren", emoji: "💍"),
        .init(id: "immobilien", name: "Immobilien", emoji: "🏡"),
        .init(id: "design", name: "Design & Einrichtung", emoji: "🛋️"),
        .init(id: "beauty", name: "Beauty", emoji: "💄"),
        .init(id: "marken", name: "Marken & Sonstiges", emoji: "⭐"),
    ]

    static func find(_ id: String) -> Category {
        all.first { $0.id == id } ?? all[all.count - 1]
    }
}

enum FieldLabel {
    static let names: [String: String] = [
        "preis": "Kaufpreis", "miete": "Miete", "flaeche": "Fläche", "zimmer": "Zimmer",
        "ort": "Ort", "material": "Material", "farbe": "Farbe",
    ]
    static let order = ["preis", "miete", "flaeche", "zimmer", "ort", "material", "farbe"]
    static func name(_ key: String) -> String { names[key] ?? key }
}

struct Item: Codable, Identifiable, Hashable {
    var id: String = UUID().uuidString
    var url: String
    var host: String
    var title: String
    var description: String = ""
    var image: String = ""
    var price: String = ""
    var brand: String = ""
    var category: String = "marken"
    var fields: [String: String] = [:]
    var note: String = ""
    var favorite: Bool = false
    var savedAt: Date = Date()

    init(url: String, host: String, title: String, description: String = "", image: String = "", price: String = "",
         brand: String = "", category: String = "marken", fields: [String: String] = [:]) {
        self.url = url; self.host = host; self.title = title; self.description = description; self.image = image
        self.price = price; self.brand = brand; self.category = category; self.fields = fields
    }

    // Tolerant lesen, damit auch Sicherungen aus der Web- oder Chrome-Version importiert werden können.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        url = try c.decode(String.self, forKey: .url)
        host = try c.decodeIfPresent(String.self, forKey: .host) ?? (URL(string: url)?.host ?? "")
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? url
        description = try c.decodeIfPresent(String.self, forKey: .description) ?? ""
        image = try c.decodeIfPresent(String.self, forKey: .image) ?? ""
        price = try c.decodeIfPresent(String.self, forKey: .price) ?? ""
        brand = try c.decodeIfPresent(String.self, forKey: .brand) ?? ""
        category = try c.decodeIfPresent(String.self, forKey: .category) ?? "marken"
        fields = try c.decodeIfPresent([String: String].self, forKey: .fields) ?? [:]
        note = try c.decodeIfPresent(String.self, forKey: .note) ?? ""
        favorite = try c.decodeIfPresent(Bool.self, forKey: .favorite) ?? false
        if let d = try? c.decode(Date.self, forKey: .savedAt) { savedAt = d }
        else if let ms = try? c.decode(Double.self, forKey: .savedAt) { savedAt = Date(timeIntervalSince1970: ms / 1000) }
        else { savedAt = Date() }
    }

    var brandOrHost: String { brand.isEmpty ? host : brand }
    var imageURL: URL? { image.isEmpty ? nil : URL(string: image) }
    var sortedFields: [(String, String)] {
        fields.sorted { (FieldLabel.order.firstIndex(of: $0.key) ?? 99) < (FieldLabel.order.firstIndex(of: $1.key) ?? 99) }
    }
}

/// Was beim Teilen ankommt: Werte aus der Safari-Seite oder nur ein Link.
struct PageInfo {
    var url: String
    var host: String = ""
    var title: String = ""
    var description: String = ""
    var image: String = ""
    var price: String = ""
    var brand: String = ""
    var address: String = ""
    var text: String = ""

    init(url: String) { self.url = url }

    init?(dictionary d: [String: Any]) {
        guard let url = d["url"] as? String, !url.isEmpty else { return nil }
        self.url = url
        host = d["host"] as? String ?? ""
        title = d["title"] as? String ?? ""
        description = d["description"] as? String ?? ""
        image = d["image"] as? String ?? ""
        price = d["price"] as? String ?? ""
        brand = d["brand"] as? String ?? ""
        address = d["address"] as? String ?? ""
        text = d["text"] as? String ?? ""
    }

    /// Aus einem geteilten Text („Schau mal https://…“) den Link holen.
    static func fromText(_ text: String) -> PageInfo? {
        guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue),
              let match = detector.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let url = match.url, url.scheme?.hasPrefix("http") == true else { return nil }
        var info = PageInfo(url: url.absoluteString)
        let rest = text.replacingOccurrences(of: url.absoluteString, with: "").trimmingCharacters(in: .whitespacesAndNewlines)
        if rest.count > 15 { info.title = String(rest.prefix(200)); info.description = String(rest.prefix(300)) }
        return info
    }

    var dictionary: [String: String] {
        ["url": url, "host": host, "title": title, "description": description, "image": image,
         "price": price, "brand": brand, "address": address, "text": text]
    }
}
