import Foundation
import JavaScriptCore

/// Nutzt dieselben Regeln wie Chrome-Erweiterung und Web-Version (Shared/Logic.js).
final class Classifier {
    static let shared = Classifier()
    private let context: JSContext?

    private init() {
        let ctx = JSContext()
        if let url = Bundle.main.url(forResource: "Logic", withExtension: "js"),
           let src = try? String(contentsOf: url, encoding: .utf8) {
            ctx?.evaluateScript(src)
        }
        context = ctx
    }

    func classify(_ info: PageInfo, learned: [String: String]) -> (category: String, fields: [String: String]) {
        guard let ctx = context,
              let infoJSON = Self.json(info.dictionary),
              let learnedJSON = Self.json(learned),
              let fn = ctx.objectForKeyedSubscript("classify"),
              let out = fn.call(withArguments: [infoJSON, learnedJSON])?.toString(),
              let data = out.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return ("marken", [:]) }
        return (obj["category"] as? String ?? "marken", obj["fields"] as? [String: String] ?? [:])
    }

    func fields(_ info: PageInfo, category: String) -> [String: String] {
        guard let ctx = context, let infoJSON = Self.json(info.dictionary),
              let out = ctx.objectForKeyedSubscript("fieldsFor")?.call(withArguments: [infoJSON, category])?.toString(),
              let data = out.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: String] else { return [:] }
        return obj
    }

    private static func json(_ value: Any) -> String? {
        guard let data = try? JSONSerialization.data(withJSONObject: value) else { return nil }
        return String(data: data, encoding: .utf8)
    }
}
