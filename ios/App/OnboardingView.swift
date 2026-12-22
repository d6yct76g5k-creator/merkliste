import SwiftUI

/// Kurze Erklärung beim ersten Start: drei Seiten, dann los.
struct OnboardingView: View {
    var done: () -> Void
    @State private var page = 0

    private let pages: [(icon: String, title: String, text: String)] = [
        ("heart.text.square", "Nie wieder etwas verlieren, das dir gefällt",
         "Mode, Schmuck, Möbel, Wohnungen: Merke dir alles an einem Ort, egal auf welcher Seite oder in welcher App du es findest."),
        ("square.and.arrow.up", "Teilen → Merken. Fertig.",
         "Tippe in Safari, Instagram oder jeder anderen App auf Teilen und dann auf „Merken“. Die Merkliste holt Bild, Preis und Details von selbst."),
        ("sparkles", "Alles sortiert sich von allein",
         "Wohnungen landen bei Immobilien mit m², Zimmern und Ort. Ringe bei Schmuck mit Material. Marken findest du jederzeit wieder."),
    ]

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $page) {
                ForEach(pages.indices, id: \.self) { i in
                    VStack(spacing: 22) {
                        Spacer()
                        ZStack {
                            Circle().fill(Theme.accent.opacity(0.12)).frame(width: 170, height: 170)
                            Image(systemName: pages[i].icon).font(.system(size: 68, weight: .regular)).foregroundStyle(Theme.accent)
                        }
                        Text(pages[i].title).font(Theme.title(30)).multilineTextAlignment(.center)
                        Text(pages[i].text).font(.body).foregroundStyle(.secondary).multilineTextAlignment(.center)
                        if i == 1 { shareHint }
                        Spacer(); Spacer()
                    }
                    .padding(.horizontal, 28)
                    .tag(i)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .always))

            Button {
                if page < pages.count - 1 { withAnimation { page += 1 } } else { done() }
            } label: {
                Text(page < pages.count - 1 ? "Weiter" : "Los geht’s")
                    .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 16)
            }
            .buttonStyle(.borderedProminent).buttonBorderShape(.capsule)
            .padding(.horizontal, 24).padding(.bottom, 24)
        }
        .background(Theme.ground.ignoresSafeArea())
    }

    /// Kleine Nachbildung der Teilen-Zeile mit hervorgehobenem „Merken“.
    private var shareHint: some View {
        HStack(spacing: 18) {
            appIcon("message.fill", .green, "Nachrichten")
            appIcon("envelope.fill", .blue, "Mail")
            VStack(spacing: 6) {
                RoundedRectangle(cornerRadius: 13).fill(Theme.accent).frame(width: 58, height: 58)
                    .overlay(Image(systemName: "heart.fill").font(.title2).foregroundStyle(.white))
                    .shadow(color: Theme.accent.opacity(0.4), radius: 8, y: 3)
                Text("Merken").font(.caption.bold())
            }
            appIcon("ellipsis", .gray, "Mehr")
        }
        .padding(.top, 8)
    }

    private func appIcon(_ symbol: String, _ color: Color, _ name: String) -> some View {
        VStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 13).fill(color.opacity(0.85)).frame(width: 50, height: 50)
                .overlay(Image(systemName: symbol).foregroundStyle(.white))
            Text(name).font(.caption2).foregroundStyle(.secondary)
        }.opacity(0.55)
    }
}
