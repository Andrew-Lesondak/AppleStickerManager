import SwiftUI

struct RecentlyDeletedView: View {
    @EnvironmentObject private var viewModel: StickerLibraryViewModel
    @Environment(\.dismiss) private var dismiss

    var deletedStickers: [StickerRecord] {
        viewModel.snapshot.stickers
            .filter { $0.deletedAt != nil }
            .sorted { ($0.deletedAt ?? .distantPast) > ($1.deletedAt ?? .distantPast) }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                ModernStyle.pageGradient.ignoresSafeArea()

                List {
                    if deletedStickers.isEmpty {
                        Text("No deleted stickers")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(deletedStickers) { sticker in
                            HStack(spacing: 10) {
                                StickerThumbnailView(fileName: sticker.fileName)
                                    .frame(width: 48, height: 48)
                                    .background(Color.white.opacity(0.75))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(sticker.name)
                                    Text("Recently Deleted")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }

                                Spacer()

                                Button("Restore") {
                                    viewModel.restoreFromRecentlyDeleted(sticker.id)
                                }
                                .buttonStyle(.bordered)
                            }
                            .listRowBackground(Color.white.opacity(0.6))
                            .swipeActions {
                                Button("Delete Forever", role: .destructive) {
                                    viewModel.permanentlyDelete(sticker.id)
                                }
                            }
                        }
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Recently Deleted")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}
