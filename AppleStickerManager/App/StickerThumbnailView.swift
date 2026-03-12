import SwiftUI
import UIKit

struct StickerThumbnailView: View {
    let fileName: String

    @State private var uiImage: UIImage?

    var body: some View {
        ZStack {
            if let uiImage {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFit()
                    .padding(4)
            } else {
                ProgressView()
            }
        }
        .task(id: fileName) {
            do {
                let store = StickerLibraryStore()
                let url = try store.stickerFileURL(fileName: fileName)
                let data = try Data(contentsOf: url)
                if let image = UIImage(data: data) {
                    uiImage = image
                }
            } catch {
                uiImage = nil
            }
        }
    }
}
