import UIKit
import SwiftUI
import UniformTypeIdentifiers

/// „Merken“ im Teilen-Menü: speichert sofort, zeigt kurz das Ergebnis und schließt sich von selbst.
/// In Safari liefert Preprocess.js die Seitendaten; aus anderen Apps kommt nur der Link,
/// dann lädt die Merkliste Bild, Preis und Details selbst nach.
final class ShareViewController: UIViewController {
    private let store = Store()
    private let model = ShareModel()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        let host = UIHostingController(rootView: ShareView(
            model: model,
            onDone: { [weak self] in self?.finish() },
            onChange: { [weak self] item in self?.store.update(item) }))
        host.view.backgroundColor = .clear
        addChild(host)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(host.view)
        host.didMove(toParent: self)
        Task { await receive() }
    }

    private func receive() async {
        guard let info = await incoming() else {
            await MainActor.run { model.state = .failed }
            return
        }
        let result = await store.addEnriched(info)
        await MainActor.run {
            model.info = result.info
            model.item = result.item
            model.state = result.duplicate ? .duplicate : .saved
        }
        // Von selbst schließen, außer man ändert gerade etwas.
        try? await Task.sleep(for: .seconds(2.2))
        await MainActor.run { if !model.touched { finish() } }
    }

    private func incoming() async -> PageInfo? {
        let providers = (extensionContext?.inputItems as? [NSExtensionItem] ?? []).flatMap { $0.attachments ?? [] }
        for p in providers where p.hasItemConformingToTypeIdentifier(UTType.propertyList.identifier) {
            if let dict = try? await p.loadItem(forTypeIdentifier: UTType.propertyList.identifier) as? [String: Any],
               let results = dict[NSExtensionJavaScriptPreprocessingResultsKey] as? [String: Any],
               let info = PageInfo(dictionary: results) { return info }
        }
        for p in providers where p.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
            if let url = try? await p.loadItem(forTypeIdentifier: UTType.url.identifier) as? URL, url.scheme?.hasPrefix("http") == true {
                return PageInfo(url: url.absoluteString)
            }
        }
        for p in providers where p.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
            if let text = try? await p.loadItem(forTypeIdentifier: UTType.plainText.identifier) as? String,
               let info = PageInfo.fromText(text) { return info }
        }
        return nil
    }

    private var finished = false
    private func finish() {
        guard !finished else { return }
        finished = true
        extensionContext?.completeRequest(returningItems: nil)
    }
}

final class ShareModel: ObservableObject {
    enum State { case loading, saved, duplicate, failed }
    @Published var state: State = .loading
    @Published var item: Item?
    var info: PageInfo?
    var touched = false
}

struct ShareView: View {
    @ObservedObject var model: ShareModel
    var onDone: () -> Void
    var onChange: (Item) -> Void

    var body: some View {
        VStack {
            Spacer()
            card
                .padding(.horizontal, 12).padding(.bottom, 12)
        }
        .background(Color.black.opacity(0.001).onTapGesture { onDone() })
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 14) {
            switch model.state {
            case .loading:
                HStack(spacing: 12) {
                    ProgressView()
                    Text("Wird gemerkt …").font(.headline)
                }
                .frame(maxWidth: .infinity, minHeight: 90)
            case .failed:
                VStack(spacing: 8) {
                    Image(systemName: "link.badge.plus").font(.largeTitle).foregroundStyle(Theme.accent)
                    Text("Hier wurde kein Link geteilt.").font(.headline)
                    Button("Schließen", action: onDone).buttonStyle(.bordered)
                }
                .frame(maxWidth: .infinity, minHeight: 120)
            case .saved, .duplicate:
                if let item = model.item { saved(item) }
            }
        }
        .padding(16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: .black.opacity(0.18), radius: 24, y: 8)
        .tint(Theme.accent)
    }

    @ViewBuilder private func saved(_ item: Item) -> some View {
        HStack(alignment: .top, spacing: 14) {
            ItemImage(item: item, emojiSize: 30).frame(width: 76, height: 95)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 4) {
                Label(model.state == .duplicate ? "War schon gemerkt" : "Gemerkt", systemImage: "heart.fill")
                    .font(.subheadline.weight(.bold)).foregroundStyle(Theme.accent)
                Text(item.title).font(.headline).lineLimit(2)
                Text([item.price, item.brandOrHost].filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                if !item.factLineShort.isEmpty {
                    Text(item.factLineShort).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
            }
            Spacer(minLength: 0)
        }
        HStack {
            Menu {
                ForEach(Category.all) { c in
                    Button("\(c.emoji) \(c.name)") { change(item, to: c.id) }
                }
            } label: {
                Label("\(Category.find(item.category).emoji) \(Category.find(item.category).name)", systemImage: "chevron.down")
                    .labelStyle(TrailingIcon())
                    .font(.subheadline.weight(.medium))
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .background(Theme.soft, in: Capsule())
            }
            .tint(.primary)
            .simultaneousGesture(TapGesture().onEnded { model.touched = true })
            Spacer()
            Button("Fertig", action: onDone).font(.subheadline.weight(.semibold))
                .buttonStyle(.borderedProminent).buttonBorderShape(.capsule)
        }
    }

    private func change(_ item: Item, to category: String) {
        model.touched = true
        var i = item
        i.category = category
        if let info = model.info { i.fields = Classifier.shared.fields(info, category: category) }
        model.item = i
        onChange(i)
    }
}

struct TrailingIcon: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) { configuration.title; configuration.icon.font(.caption2) }
    }
}

extension Item {
    var factLineShort: String {
        [fields["flaeche"], fields["zimmer"].map { "\($0) Zi." }, fields["material"]].compactMap { $0 }.joined(separator: " · ")
    }
}
