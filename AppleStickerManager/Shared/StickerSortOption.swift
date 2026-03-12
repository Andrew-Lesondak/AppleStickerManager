import Foundation

enum StickerSortOption: String, Codable, CaseIterable {
    case dateAddedDescending
    case nameAscending
    case lastUsedDescending

    var displayName: String {
        switch self {
        case .dateAddedDescending:
            return "Date Added"
        case .nameAscending:
            return "Name"
        case .lastUsedDescending:
            return "Last Used"
        }
    }
}
