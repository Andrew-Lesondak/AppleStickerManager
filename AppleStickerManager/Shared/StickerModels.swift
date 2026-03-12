import Foundation

struct StickerRecord: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var fileName: String
    var dateAdded: Date
    var updatedAt: Date
    var lastUsedAt: Date?

    var isFavorite: Bool
    var tagIDs: Set<UUID>
    var folderID: UUID?

    var isArchived: Bool
    var deletedAt: Date?

    var width: Int
    var height: Int

    init(
        id: UUID = UUID(),
        name: String,
        fileName: String,
        dateAdded: Date = Date(),
        updatedAt: Date = Date(),
        lastUsedAt: Date? = nil,
        isFavorite: Bool = false,
        tagIDs: Set<UUID> = [],
        folderID: UUID? = nil,
        isArchived: Bool = false,
        deletedAt: Date? = nil,
        width: Int,
        height: Int
    ) {
        self.id = id
        self.name = name
        self.fileName = fileName
        self.dateAdded = dateAdded
        self.updatedAt = updatedAt
        self.lastUsedAt = lastUsedAt
        self.isFavorite = isFavorite
        self.tagIDs = tagIDs
        self.folderID = folderID
        self.isArchived = isArchived
        self.deletedAt = deletedAt
        self.width = width
        self.height = height
    }
}

struct StickerTag: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var createdAt: Date

    init(id: UUID = UUID(), name: String, createdAt: Date = Date()) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
    }
}

struct StickerFolder: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var createdAt: Date

    init(id: UUID = UUID(), name: String, createdAt: Date = Date()) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
    }
}

struct StickerLibrarySnapshot: Codable {
    var stickers: [StickerRecord]
    var tags: [StickerTag]
    var folders: [StickerFolder]
    var schemaVersion: Int

    static let empty = StickerLibrarySnapshot(stickers: [], tags: [], folders: [], schemaVersion: 1)
}
