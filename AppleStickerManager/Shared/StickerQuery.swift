import Foundation

struct StickerQuery {
    var searchText: String = ""
    var includeArchived: Bool = false
    var includeDeleted: Bool = false
    var favoritesOnly: Bool = false
    var folderID: UUID? = nil
    var tagIDs: Set<UUID> = []
    var sort: StickerSortOption = .dateAddedDescending
}

enum StickerQueryEngine {
    static func run(stickers: [StickerRecord], query: StickerQuery) -> [StickerRecord] {
        var filtered = stickers.filter { sticker in
            if !query.includeArchived && sticker.isArchived { return false }
            if !query.includeDeleted && sticker.deletedAt != nil { return false }
            if query.favoritesOnly && !sticker.isFavorite { return false }

            if let folderID = query.folderID, sticker.folderID != folderID {
                return false
            }

            if !query.tagIDs.isEmpty && !query.tagIDs.isSubset(of: sticker.tagIDs) {
                return false
            }

            if !query.searchText.isEmpty {
                let haystack = sticker.name.lowercased()
                let needle = query.searchText.lowercased()
                if !haystack.contains(needle) {
                    return false
                }
            }

            return true
        }

        switch query.sort {
        case .dateAddedDescending:
            filtered.sort { $0.dateAdded > $1.dateAdded }
        case .nameAscending:
            filtered.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        case .lastUsedDescending:
            filtered.sort { ($0.lastUsedAt ?? .distantPast) > ($1.lastUsedAt ?? .distantPast) }
        }

        return filtered
    }
}
