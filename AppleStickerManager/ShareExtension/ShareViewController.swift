import Social
import UIKit
import UniformTypeIdentifiers

final class ShareViewController: SLComposeServiceViewController {
    private let store = StickerLibraryStore()
    private let importer = StickerImportService()

    override func isContentValid() -> Bool {
        true
    }

    override func didSelectPost() {
        guard let extensionItem = extensionContext?.inputItems.first as? NSExtensionItem,
              let attachments = extensionItem.attachments else {
            extensionContext?.completeRequest(returningItems: nil)
            return
        }

        let group = DispatchGroup()

        for attachment in attachments {
            if attachment.hasItemConformingToTypeIdentifier(UTType.image.identifier) {
                group.enter()
                attachment.loadItem(forTypeIdentifier: UTType.image.identifier, options: nil) { [weak self] item, _ in
                    defer { group.leave() }
                    guard let self else { return }

                    if let url = item as? URL,
                       let data = try? Data(contentsOf: url),
                       let image = UIImage(data: data) {
                        self.persistImport(image: image)
                    } else if let image = item as? UIImage {
                        self.persistImport(image: image)
                    }
                }
            }
        }

        group.notify(queue: .main) {
            self.extensionContext?.completeRequest(returningItems: nil)
        }
    }

    private func persistImport(image: UIImage) {
        let name = contentText.trimmingCharacters(in: .whitespacesAndNewlines)

        do {
            let sticker = try importer.importSticker(
                sourceImage: image,
                name: name,
                zoom: 1,
                offset: .zero,
                folderID: nil,
                tagIDs: []
            )

            var snapshot = try store.loadSnapshot()
            snapshot.stickers.append(sticker)
            try store.saveSnapshot(snapshot)
        } catch {
            // Ignore failures to keep share extension flow resilient.
        }
    }

    override func configurationItems() -> [Any]! {
        []
    }
}
