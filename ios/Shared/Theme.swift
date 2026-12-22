import SwiftUI
import UIKit

/// Farben und Schrift der Merkliste: warmer Grund, Terrakotta als Akzent, Serifen-Titel.
enum Theme {
    static let accent = Color(red: 0.76, green: 0.25, blue: 0.05)
    static let ground = Color(UIColor { t in
        t.userInterfaceStyle == .dark ? UIColor(red: 0.08, green: 0.067, blue: 0.055, alpha: 1)
                                      : UIColor(red: 0.969, green: 0.953, blue: 0.933, alpha: 1)
    })
    static let card = Color(UIColor { t in
        t.userInterfaceStyle == .dark ? UIColor(red: 0.13, green: 0.11, blue: 0.094, alpha: 1) : .white
    })
    static let soft = Color(UIColor { t in
        t.userInterfaceStyle == .dark ? UIColor(red: 0.18, green: 0.15, blue: 0.13, alpha: 1)
                                      : UIColor(red: 0.93, green: 0.905, blue: 0.875, alpha: 1)
    })

    static func title(_ size: CGFloat) -> Font { .system(size: size, weight: .semibold, design: .serif) }
}

/// Bild eines Eintrags mit Platzhalter (Kategorie-Symbol), füllt den Rahmen.
struct ItemImage: View {
    let item: Item
    var emojiSize: CGFloat = 40

    var body: some View {
        Rectangle().fill(Theme.soft)
            .overlay {
                if let url = item.imageURL {
                    AsyncImage(url: url, transaction: Transaction(animation: .easeOut(duration: 0.2))) { phase in
                        switch phase {
                        case .success(let img): img.resizable().scaledToFill()
                        default: placeholder
                        }
                    }
                } else { placeholder }
            }
            .clipped()
    }

    private var placeholder: some View {
        Text(Category.find(item.category).emoji).font(.system(size: emojiSize))
    }
}
