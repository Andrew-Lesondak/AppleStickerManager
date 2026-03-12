import Foundation
import UIKit

final class StickerImportService {
    private let store: StickerLibraryStore

    init(store: StickerLibraryStore = StickerLibraryStore()) {
        self.store = store
    }

    func importSticker(
        sourceImage: UIImage,
        name: String,
        zoom: CGFloat,
        offset: CGPoint,
        folderID: UUID?,
        tagIDs: Set<UUID>,
        livePhotoVideoURL: URL? = nil,
        preferAnimated: Bool = false
    ) throws -> StickerRecord {
        var processed: ProcessedStickerImage?
        if preferAnimated, let livePhotoVideoURL {
            processed = ImageProcessor.renderAnimatedStickerGIF(
                videoURL: livePhotoVideoURL,
                zoom: zoom,
                offset: offset
            )
        }

        // If animated export fails (usually 500KB GIF limit), fallback to static export.
        if processed == nil {
            processed = ImageProcessor.renderStickerImage(source: sourceImage, zoom: zoom, offset: offset)
        }

        guard let processed else {
            throw NSError(
                domain: "StickerImportService",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: "Unable to create sticker from image. Try a different crop or image."]
            )
        }

        let fileName = "\(UUID().uuidString).\(processed.fileExtension)"
        let fileURL = try store.stickerFileURL(fileName: fileName)
        try processed.data.write(to: fileURL, options: [.atomic])

        var sticker = StickerRecord(
            name: name.isEmpty ? "Sticker" : name,
            fileName: fileName,
            width: processed.width,
            height: processed.height
        )
        sticker.folderID = folderID
        sticker.tagIDs = tagIDs
        return sticker
    }
}
