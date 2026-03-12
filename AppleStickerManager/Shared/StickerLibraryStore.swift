import Foundation

final class StickerLibraryStore {
    private let fileManager: FileManager
    private let appGroupID: String
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init(fileManager: FileManager = .default, appGroupID: String = AppConstants.appGroupID) {
        self.fileManager = fileManager
        self.appGroupID = appGroupID

        self.encoder = JSONEncoder()
        self.encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        self.encoder.dateEncodingStrategy = .iso8601

        self.decoder = JSONDecoder()
        self.decoder.dateDecodingStrategy = .iso8601
    }

    func loadSnapshot() throws -> StickerLibrarySnapshot {
        try ensureDirectoriesExist()

        let url = try metadataURL()
        guard fileManager.fileExists(atPath: url.path) else {
            return .empty
        }

        let data = try Data(contentsOf: url)
        return try decoder.decode(StickerLibrarySnapshot.self, from: data)
    }

    func saveSnapshot(_ snapshot: StickerLibrarySnapshot) throws {
        try ensureDirectoriesExist()

        let url = try metadataURL()
        let data = try encoder.encode(snapshot)
        try data.write(to: url, options: [.atomic])
    }

    func stickersDirectoryURL() throws -> URL {
        let container = try containerURL()
        return container.appendingPathComponent(AppConstants.stickersDirectoryName, isDirectory: true)
    }

    func stickerFileURL(fileName: String) throws -> URL {
        try stickersDirectoryURL().appendingPathComponent(fileName, isDirectory: false)
    }

    func removeStickerFile(named fileName: String) {
        do {
            let url = try stickerFileURL(fileName: fileName)
            if fileManager.fileExists(atPath: url.path) {
                try fileManager.removeItem(at: url)
            }
        } catch {
            // Best-effort cleanup.
        }
    }

    private func ensureDirectoriesExist() throws {
        let container = try containerURL()
        if !fileManager.fileExists(atPath: container.path) {
            try fileManager.createDirectory(at: container, withIntermediateDirectories: true)
        }

        let stickersDirectory = try stickersDirectoryURL()
        if !fileManager.fileExists(atPath: stickersDirectory.path) {
            try fileManager.createDirectory(at: stickersDirectory, withIntermediateDirectories: true)
        }
    }

    private func metadataURL() throws -> URL {
        try containerURL().appendingPathComponent(AppConstants.metadataFileName, isDirectory: false)
    }

    private func containerURL() throws -> URL {
        if AppConstants.isAppGroupEnabled,
           let groupURL = fileManager.containerURL(forSecurityApplicationGroupIdentifier: appGroupID) {
            return groupURL
        }

        let appSupport = try fileManager.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        return appSupport.appendingPathComponent("AppleStickerManager", isDirectory: true)
    }
}
