import Foundation
import SwiftUI
import UIKit

@MainActor
final class StickerLibraryViewModel: ObservableObject {
    @Published private(set) var snapshot: StickerLibrarySnapshot = .empty
    @Published var query = StickerQuery()

    @Published var selectedStickerIDs: Set<UUID> = []
    @Published var isSelectionMode = false

    @Published var errorMessage: String?

    private let store: StickerLibraryStore
    private let syncManager: SyncManager
    private let importService: StickerImportService

    init(
        store: StickerLibraryStore = StickerLibraryStore(),
        syncManager: SyncManager = SyncManager(),
        importService: StickerImportService = StickerImportService()
    ) {
        self.store = store
        self.syncManager = syncManager
        self.importService = importService
    }

    var visibleStickers: [StickerRecord] {
        StickerQueryEngine.run(stickers: snapshot.stickers, query: query)
    }

    var foldersByID: [UUID: StickerFolder] {
        Dictionary(uniqueKeysWithValues: snapshot.folders.map { ($0.id, $0) })
    }

    var tagsByID: [UUID: StickerTag] {
        Dictionary(uniqueKeysWithValues: snapshot.tags.map { ($0.id, $0) })
    }

    func load() {
        do {
            snapshot = try store.loadSnapshot()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func save() {
        do {
            try store.saveSnapshot(snapshot)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func syncToCloud() {
        Task {
            do {
                try await syncManager.sync(snapshot: snapshot)
            } catch {
                await MainActor.run { self.errorMessage = error.localizedDescription }
            }
        }
    }

    func mergeFromCloud() {
        Task {
            do {
                guard let cloud = try await syncManager.fetchLatestSnapshot() else { return }
                await MainActor.run {
                    self.snapshot = self.merge(local: self.snapshot, cloud: cloud)
                    self.save()
                }
            } catch {
                await MainActor.run { self.errorMessage = error.localizedDescription }
            }
        }
    }

    func addTag(named name: String) {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        if snapshot.tags.contains(where: { $0.name.caseInsensitiveCompare(clean) == .orderedSame }) {
            return
        }
        snapshot.tags.append(StickerTag(name: clean))
        saveAndSync()
    }

    func addFolder(named name: String) {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        if snapshot.folders.contains(where: { $0.name.caseInsensitiveCompare(clean) == .orderedSame }) {
            return
        }
        snapshot.folders.append(StickerFolder(name: clean))
        saveAndSync()
    }

    func importSticker(
        image: UIImage,
        name: String,
        zoom: CGFloat,
        offset: CGPoint,
        folderID: UUID?,
        tagIDs: Set<UUID>,
        livePhotoVideoURL: URL? = nil,
        preferAnimated: Bool = false
    ) {
        do {
            let sticker = try importService.importSticker(
                sourceImage: image,
                name: name,
                zoom: zoom,
                offset: offset,
                folderID: folderID,
                tagIDs: tagIDs,
                livePhotoVideoURL: livePhotoVideoURL,
                preferAnimated: preferAnimated
            )
            snapshot.stickers.append(sticker)
            saveAndSync()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func setFavorite(_ id: UUID, value: Bool) {
        updateSticker(id) { $0.isFavorite = value }
    }

    func toggleArchive(_ id: UUID) {
        updateSticker(id) { $0.isArchived.toggle() }
    }

    func softDelete(_ ids: Set<UUID>) {
        let now = Date()
        for id in ids {
            updateSticker(id, saveAfter: false) {
                $0.deletedAt = now
            }
        }
        selectedStickerIDs.removeAll()
        isSelectionMode = false
        saveAndSync()
    }

    func restoreFromRecentlyDeleted(_ id: UUID) {
        updateSticker(id) { $0.deletedAt = nil }
    }

    func permanentlyDelete(_ id: UUID) {
        guard let sticker = snapshot.stickers.first(where: { $0.id == id }) else { return }
        store.removeStickerFile(named: sticker.fileName)
        snapshot.stickers.removeAll { $0.id == id }
        saveAndSync()
    }

    func bulkSetFolder(_ folderID: UUID?) {
        for id in selectedStickerIDs {
            updateSticker(id, saveAfter: false) { $0.folderID = folderID }
        }
        selectedStickerIDs.removeAll()
        isSelectionMode = false
        saveAndSync()
    }

    func bulkAddTag(_ tagID: UUID) {
        for id in selectedStickerIDs {
            updateSticker(id, saveAfter: false) { $0.tagIDs.insert(tagID) }
        }
        selectedStickerIDs.removeAll()
        isSelectionMode = false
        saveAndSync()
    }

    func recordStickerUsed(_ id: UUID) {
        updateSticker(id) { $0.lastUsedAt = Date() }
    }

    func toggleSelection(_ id: UUID) {
        if selectedStickerIDs.contains(id) {
            selectedStickerIDs.remove(id)
        } else {
            selectedStickerIDs.insert(id)
        }
    }

    private func updateSticker(_ id: UUID, saveAfter: Bool = true, mutate: (inout StickerRecord) -> Void) {
        guard let idx = snapshot.stickers.firstIndex(where: { $0.id == id }) else { return }
        mutate(&snapshot.stickers[idx])
        snapshot.stickers[idx].updatedAt = Date()
        if saveAfter {
            saveAndSync()
        }
    }

    private func merge(local: StickerLibrarySnapshot, cloud: StickerLibrarySnapshot) -> StickerLibrarySnapshot {
        // Last-write-wins by `updatedAt` for stickers.
        var mergedByID: [UUID: StickerRecord] = [:]
        for sticker in local.stickers {
            mergedByID[sticker.id] = sticker
        }
        for sticker in cloud.stickers {
            if let existing = mergedByID[sticker.id] {
                mergedByID[sticker.id] = existing.updatedAt > sticker.updatedAt ? existing : sticker
            } else {
                mergedByID[sticker.id] = sticker
            }
        }

        let tags = Dictionary(uniqueKeysWithValues: (local.tags + cloud.tags).map { ($0.id, $0) })
        let folders = Dictionary(uniqueKeysWithValues: (local.folders + cloud.folders).map { ($0.id, $0) })

        return StickerLibrarySnapshot(
            stickers: Array(mergedByID.values),
            tags: Array(tags.values),
            folders: Array(folders.values),
            schemaVersion: max(local.schemaVersion, cloud.schemaVersion)
        )
    }

    private func saveAndSync() {
        save()
        syncToCloud()
    }
}
