import Foundation

/// Holt zu einem Link Titel, Bild, Preis, Marke und Seitentext – auch wenn nur der Link geteilt wurde
/// (z. B. aus Instagram oder einer Immobilien-App). Läuft direkt auf dem iPhone, ohne fremden Server.
enum PageFetcher {
    static func enrich(_ input: PageInfo, timeout: TimeInterval = 6) async -> PageInfo {
        guard let url = URL(string: input.url) else { return input }
        let needs = input.image.isEmpty || input.title.isEmpty || input.text.isEmpty
        guard needs else { return input }

        var req = URLRequest(url: url, timeoutInterval: timeout)
        req.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1",
                     forHTTPHeaderField: "User-Agent")
        req.setValue("de-DE,de;q=0.9,en;q=0.7", forHTTPHeaderField: "Accept-Language")
        guard let (data, _) = try? await URLSession.shared.data(for: req) else { return input }
        let html = String(decoding: data.prefix(1_500_000), as: UTF8.self)
        return merge(input, parse(html, base: url))
    }

    /// Fehlende Werte aus der geladenen Seite ergänzen, Vorhandenes behalten.
    private static func merge(_ a: PageInfo, _ b: PageInfo) -> PageInfo {
        var o = a
        if o.title.isEmpty { o.title = b.title }
        if o.description.isEmpty { o.description = b.description }
        if o.image.isEmpty { o.image = b.image }
        if o.price.isEmpty { o.price = b.price }
        if o.brand.isEmpty { o.brand = b.brand }
        if o.address.isEmpty { o.address = b.address }
        if o.text.isEmpty { o.text = b.text }
        return o
    }

    static func parse(_ html: String, base: URL) -> PageInfo {
        var info = PageInfo(url: base.absoluteString)
        info.host = (base.host ?? "").replacingOccurrences(of: "www.", with: "")
        func meta(_ key: String) -> String {
            let k = NSRegularExpression.escapedPattern(for: key)
            let patterns = [
                "<meta[^>]+(?:property|name)\\s*=\\s*[\"']\(k)[\"'][^>]*content\\s*=\\s*[\"']([^\"']*)[\"']",
                "<meta[^>]+content\\s*=\\s*[\"']([^\"']*)[\"'][^>]*(?:property|name)\\s*=\\s*[\"']\(k)[\"']",
            ]
            for p in patterns { if let m = firstGroup(p, html) { return decode(m) } }
            return ""
        }

        // Strukturierte Produkt- oder Immobiliendaten (schema.org)
        var ld: [String: Any] = [:]
        for block in allGroups("<script[^>]*application/ld\\+json[^>]*>(.*?)</script>", html) {
            guard let d = block.data(using: .utf8), let json = try? JSONSerialization.jsonObject(with: d) else { continue }
            var nodes: [[String: Any]] = []
            if let arr = json as? [[String: Any]] { nodes = arr }
            else if let obj = json as? [String: Any] { nodes = (obj["@graph"] as? [[String: Any]]) ?? [obj] }
            if let hit = nodes.first(where: { n in
                let t = (n["@type"] as? String) ?? ((n["@type"] as? [String])?.joined(separator: " ") ?? "")
                return t.range(of: "Product|Offer|RealEstate|Residence|House|Apartment|Accommodation", options: .regularExpression) != nil
            }) { ld = hit; break }
        }

        let ldImage: String = {
            if let s = ld["image"] as? String { return s }
            if let a = ld["image"] as? [Any] { return (a.first as? String) ?? ((a.first as? [String: Any])?["url"] as? String ?? "") }
            if let o = ld["image"] as? [String: Any] { return o["url"] as? String ?? "" }
            return ""
        }()
        var image = [meta("og:image"), meta("og:image:secure_url"), meta("twitter:image"), ldImage].first { !$0.isEmpty } ?? ""
        if !image.isEmpty, let abs = URL(string: image, relativeTo: base)?.absoluteString { image = abs }
        info.image = image

        let titleTag = firstGroup("<title[^>]*>(.*?)</title>", html).map(decode) ?? ""
        info.title = String(([meta("og:title"), ld["name"] as? String ?? "", titleTag].first { !$0.isEmpty } ?? "").prefix(200))
        info.description = String(([meta("og:description"), meta("description")].first { !$0.isEmpty } ?? "").prefix(300))

        let offer: [String: Any] = (ld["offers"] as? [String: Any]) ?? ((ld["offers"] as? [[String: Any]])?.first ?? [:])
        let priceValue: String = {
            if let p = offer["price"] as? String { return p }
            if let p = offer["price"] as? NSNumber { return p.stringValue }
            return meta("product:price:amount")
        }()
        if !priceValue.isEmpty {
            let cur = (offer["priceCurrency"] as? String) ?? meta("product:price:currency")
            info.price = cur.isEmpty ? priceValue : "\(priceValue) \(cur)"
        }

        let brand: String = {
            if let b = ld["brand"] as? String { return b }
            if let b = ld["brand"] as? [String: Any], let n = b["name"] as? String { return n }
            let m = meta("product:brand"); return m.isEmpty ? meta("og:site_name") : m
        }()
        info.brand = String(brand.prefix(80))

        if let a = ld["address"] as? [String: Any] {
            info.address = [a["postalCode"] as? String, a["addressLocality"] as? String].compactMap { $0 }.joined(separator: " ")
        } else if let a = ld["address"] as? String { info.address = a }

        // Sichtbarer Text, nur zum Erkennen von Merkmalen (m², Zimmer, Material …)
        var text = html
        for p in ["<script[\\s\\S]*?</script>", "<style[\\s\\S]*?</style>", "<[^>]+>"] {
            text = text.replacingOccurrences(of: p, with: " ", options: .regularExpression)
        }
        text = decode(text).replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
        info.text = String(text.prefix(2500))
        return info
    }

    private static func firstGroup(_ pattern: String, _ s: String) -> String? {
        guard let re = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive, .dotMatchesLineSeparators]),
              let m = re.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)),
              m.numberOfRanges > 1, let r = Range(m.range(at: 1), in: s) else { return nil }
        return String(s[r]).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func allGroups(_ pattern: String, _ s: String) -> [String] {
        guard let re = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive, .dotMatchesLineSeparators]) else { return [] }
        return re.matches(in: s, range: NSRange(s.startIndex..., in: s)).compactMap {
            Range($0.range(at: 1), in: s).map { String(s[$0]) }
        }
    }

    static func decode(_ s: String) -> String {
        var o = s
        let pairs: [(String, String)] = [("&amp;", "&"), ("&quot;", "\""), ("&#39;", "'"), ("&#x27;", "'"), ("&apos;", "'"), ("&lt;", "<"), ("&gt;", ">"), ("&nbsp;", " "), ("&auml;", "ä"), ("&ouml;", "ö"), ("&uuml;", "ü"), ("&Auml;", "Ä"), ("&Ouml;", "Ö"), ("&Uuml;", "Ü"), ("&szlig;", "ß"), ("&euro;", "€"), ("&sup2;", "²")]
        for (k, v) in pairs {
            o = o.replacingOccurrences(of: k, with: v)
        }
        // Zahlen-Entities wie &#228; oder &#xE4;
        if let re = try? NSRegularExpression(pattern: "&#(x?)([0-9a-fA-F]+);") {
            let ns = o as NSString
            var out = ""; var last = 0
            for m in re.matches(in: o, range: NSRange(location: 0, length: ns.length)) {
                out += ns.substring(with: NSRange(location: last, length: m.range.location - last))
                let hex = ns.substring(with: m.range(at: 1)) == "x"
                let num = UInt32(ns.substring(with: m.range(at: 2)), radix: hex ? 16 : 10)
                out += num.flatMap { Unicode.Scalar($0) }.map { String(Character($0)) } ?? ns.substring(with: m.range)
                last = m.range.location + m.range.length
            }
            out += ns.substring(from: last)
            o = out
        }
        return o
    }
}
