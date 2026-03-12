import SwiftUI
import UIKit

struct StickerGridView: View {
    let stickers: [StickerRecord]
    let isSelectionMode: Bool
    let selectedIDs: Set<UUID>

    let onTapSticker: (StickerRecord) -> Void
    let onToggleSelection: (StickerRecord) -> Void
    let onToggleFavorite: (StickerRecord) -> Void
    let onToggleArchive: (StickerRecord) -> Void
    let onDelete: (StickerRecord) -> Void

    let folderLookup: [UUID: StickerFolder]
    let tagLookup: [UUID: StickerTag]

    private let columns = [GridItem(.adaptive(minimum: 130), spacing: 14)]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(stickers) { sticker in
                    StickerCardView(
                        sticker: sticker,
                        isSelectionMode: isSelectionMode,
                        isSelected: selectedIDs.contains(sticker.id),
                        folderName: sticker.folderID.flatMap { folderLookup[$0]?.name },
                        tagNames: sticker.tagIDs.compactMap { tagLookup[$0]?.name }.sorted(),
                        onTap: { onTapSticker(sticker) },
                        onToggleSelection: { onToggleSelection(sticker) },
                        onToggleFavorite: { onToggleFavorite(sticker) },
                        onToggleArchive: { onToggleArchive(sticker) },
                        onDelete: { onDelete(sticker) }
                    )
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}

private struct StickerCardView: View {
    let sticker: StickerRecord
    let isSelectionMode: Bool
    let isSelected: Bool
    let folderName: String?
    let tagNames: [String]

    let onTap: () -> Void
    let onToggleSelection: () -> Void
    let onToggleFavorite: () -> Void
    let onToggleArchive: () -> Void
    let onDelete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color.white.opacity(0.8))
                    .aspectRatio(1, contentMode: .fit)
                    .overlay {
                        StickerThumbnailView(fileName: sticker.fileName)
                            .padding(8)
                    }

                if isSelectionMode {
                    Button(action: onToggleSelection) {
                        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                            .font(.title3)
                            .foregroundStyle(isSelected ? ModernStyle.tint : .secondary)
                            .padding(8)
                    }
                }
            }

            Text(sticker.name)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)

            HStack(spacing: 6) {
                if let folderName {
                    MetaPill(text: folderName, systemImage: "folder.fill")
                }
                if let firstTag = tagNames.first {
                    MetaPill(text: firstTag, systemImage: "tag.fill")
                }
            }

            if sticker.isFavorite {
                Label("Favorite", systemImage: "star.fill")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.yellow)
            }
        }
        .padding(10)
        .background(Color.white.opacity(0.62))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.white.opacity(0.75), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 4)
        .onTapGesture(perform: onTap)
        .contextMenu {
            Button(sticker.isFavorite ? "Unfavorite" : "Favorite") { onToggleFavorite() }
            Button(sticker.isArchived ? "Unarchive" : "Archive") { onToggleArchive() }
            Button("Delete", role: .destructive) { onDelete() }
        }
    }
}

private struct MetaPill: View {
    let text: String
    let systemImage: String

    var body: some View {
        Label(text, systemImage: systemImage)
            .font(.caption2)
            .lineLimit(1)
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(Color.white.opacity(0.7))
            .clipShape(Capsule())
    }
}
