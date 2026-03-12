import Foundation
import _PhotosUI_SwiftUI
import Photos
import PhotosUI

enum LivePhotoResourceFetcher {
    static func pairedVideoURL(for item: PhotosPickerItem) async -> URL? {
        guard let identifier = item.itemIdentifier else { return nil }
        return await pairedVideoURL(forLocalIdentifier: identifier)
    }

    static func pairedVideoURL(forLocalIdentifier identifier: String) async -> URL? {
        let auth = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        if auth == .notDetermined {
            let requested = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
            guard requested == .authorized || requested == .limited else { return nil }
        } else if auth != .authorized && auth != .limited {
            return nil
        }

        let assets = PHAsset.fetchAssets(withLocalIdentifiers: [identifier], options: nil)
        guard let asset = assets.firstObject else { return nil }
        guard asset.mediaType == .image, asset.mediaSubtypes.contains(.photoLive) else { return nil }

        let resources = PHAssetResource.assetResources(for: asset)
        guard let pairedVideo = resources.first(where: { $0.type == .pairedVideo }) else { return nil }

        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("mov")

        let options = PHAssetResourceRequestOptions()
        options.isNetworkAccessAllowed = true

        do {
            let data = try await requestData(for: pairedVideo, options: options)
            try data.write(to: tempURL, options: [.atomic])
            return tempURL
        } catch {
            return nil
        }
    }

    private static func requestData(
        for resource: PHAssetResource,
        options: PHAssetResourceRequestOptions
    ) async throws -> Data {
        try await withCheckedThrowingContinuation { continuation in
            var data = Data()
            PHAssetResourceManager.default().requestData(
                for: resource,
                options: options,
                dataReceivedHandler: { chunk in
                    data.append(chunk)
                },
                completionHandler: { error in
                    if let error {
                        continuation.resume(throwing: error)
                    } else {
                        continuation.resume(returning: data)
                    }
                }
            )
        }
    }
}
