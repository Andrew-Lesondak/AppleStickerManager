import Foundation

final class StickerUsageRecorder {
    private let store: StickerLibraryStore

    init(store: StickerLibraryStore = StickerLibraryStore()) {
        self.store = store
    }

    func markUsed(stickerID: UUID) {
        do {
            var snapshot = try store.loadSnapshot()
            guard let index = snapshot.stickers.firstIndex(where: { $0.id == stickerID }) else { return }
            snapshot.stickers[index].lastUsedAt = Date()
            snapshot.stickers[index].updatedAt = Date()
            try store.saveSnapshot(snapshot)
        } catch {
            // Usage tracking failure should not block sending.
        }
    }
}
