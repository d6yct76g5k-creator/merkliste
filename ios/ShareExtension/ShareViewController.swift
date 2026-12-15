import UIKit
import SwiftUI
import UniformTypeIdentifiers

/// „Merken“ im Teilen-Menü. In Safari liefert Preprocess.js die Seitendaten,
/// aus anderen Apps kommt ein Link oder ein Text mit Link.
final class ShareViewController: UIViewController {
    private let store = Store()
    private let model = ShareModel()

    override func viewDidLoad() {
        super.viewDidLoad()
        let host = UIHostingController(rootView: ShareView(model: model, onDone: { [weak self] in self?.finish() },
                                                            onChange: { [weak self] in self?.save($0) }))
        addChild(host)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(host.view)
        host.didMove(toParent: self)
        Task { await receive() }
    }

    private func receive() async {
        let providers = (extensionContext?.inputItems as? [NSExtensionItem] ?? []).flatMap { $0.attachments ?? [] }
        var info: PageInfo?

        for p in providers where info == nil && p.hasItemConformingToTypeIdentifier(UTType.propertyList.identifier) {
            if let dict = try? await p.loadItem(forTypeIdentifier: UTType.propertyList.identifier) as? [String: Any],
               let results = dict[NSExtensionJavaScriptPreprocessingResultsKey] as? [String: Any] {
                info = PageInfo(dictionary: results)
            }
        }
        for p in providers where info == nil && p.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
            if let url = try? await p.loadItem(forTypeIdentifier: UTType.url.identifier) as? URL, url.scheme?.hasPrefix("http") == true {
                info = PageInfo(url: url.absoluteString)
            }
        }
        for p in providers where info == nil && p.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
            if let text = try? await p.loadItem(forTypeIdentifier: UTType.plainText.identifier) as? String {
                info = PageInfo.fromText(text)
            }
        }

        await MainActor.run {
            guard let info else { model.state = .failed; return }
            let result = store.add(info)
            model.info = info
            model.item = result.item
            model.state = result.duplicate ? .duplicate : .saved
        }
    }

    private func save(_ item: Item) { store.update(item) }

    private func finish() { extensionContext?.completeRequest(returningItems: nil) }
}

final class ShareModel: ObservableObject {
    enum State { case loading, saved, duplicate, failed }
    @Published var state: State = .loading
    @Published var item: Item?
    var info: PageInfo?
}

struct ShareView: View {
    @ObservedObject var model: ShareModel
    var onDone: () -> Void
    var onChange: (Item) -> Void

    var body: some View {
        NavigationStack {
            Group {
                switch model.state {
                case .loading:
                    ProgressView("Wird gemerkt …")
                case .failed:
                    ContentUnavailableView("Kein Link gefunden", systemImage: "link.badge.plus",
                                           description: Text("Hier wurde keine Webseite geteilt."))
                case .saved, .duplicate:
                    if let item = model.item { saved(item) }
                }
            }
            .navigationTitle("Merkliste")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Fertig", action: onDone) } }
        }
    }

    @ViewBuilder private func saved(_ item: Item) -> some View {
        Form {
            Section {
                HStack(alignment: .top, spacing: 12) {
                    AsyncImage(url: item.imageURL) { img in img.resizable().scaledToFill() } placeholder: {
                        Text(Category.find(item.category).emoji).font(.largeTitle)
                    }
                    .frame(width: 72, height: 90).background(Color(.secondarySystemBackground)).clipShape(RoundedRectangle(cornerRadius: 10))
                    VStack(alignment: .leading, spacing: 4) {
                        Label(model.state == .duplicate ? "War schon gemerkt" : "Gemerkt", systemImage: "heart.fill")
                            .font(.subheadline.bold()).foregroundStyle(.orange)
                        Text(item.title).font(.headline).lineLimit(3)
                        Text([item.price, item.brandOrHost].filter { !$0.isEmpty }.joined(separator: " · "))
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                }
            }
            if !item.fields.isEmpty {
                Section {
                    ForEach(item.sortedFields, id: \.0) { k, v in LabeledContent(FieldLabel.name(k), value: v) }
                }
            }
            Section {
                Picker("Kategorie", selection: Binding(
                    get: { item.category },
                    set: { var i = item; i.category = $0
                           if let info = model.info { i.fields = Classifier.shared.fields(info, category: $0) }
                           model.item = i; onChange(i) })) {
                    ForEach(Category.all) { c in Text("\(c.emoji) \(c.name)").tag(c.id) }
                }
                TextField("Notiz (optional)", text: Binding(
                    get: { item.note },
                    set: { var i = item; i.note = $0; model.item = i; onChange(i) }), axis: .vertical)
            }
        }
    }
}
