import PhotosUI
import SwiftUI
import UIKit

struct RootLibraryView: View {
    @EnvironmentObject private var viewModel: StickerLibraryViewModel

    @State private var selectedPickerItem: PhotosPickerItem?
    @State private var pendingImage: UIImage?
    @State private var pendingLivePhotoVideoURL: URL?
    @State private var showEditor = false
    @State private var showRecentlyDeleted = false
    @State private var showBulkActions = false

    @State private var isImporting = false
    @State private var importErrorMessage: String?

    var body: some View {
        ZStack {
            ModernStyle.pageGradient.ignoresSafeArea()

            VStack(spacing: 10) {
                TopBar(
                    isSelectionMode: viewModel.isSelectionMode,
                    onToggleSelectionMode: {
                        viewModel.isSelectionMode.toggle()
                        if !viewModel.isSelectionMode {
                            viewModel.selectedStickerIDs.removeAll()
                        }
                    },
                    onShowRecentlyDeleted: { showRecentlyDeleted = true },
                    selectedPickerItem: $selectedPickerItem
                )
                .padding(.horizontal)
                .padding(.top, 8)

                FilterBarView()

                if viewModel.visibleStickers.isEmpty {
                    EmptyStateView()
                        .padding(.horizontal)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    StickerGridView(
                        stickers: viewModel.visibleStickers,
                        isSelectionMode: viewModel.isSelectionMode,
                        selectedIDs: viewModel.selectedStickerIDs,
                        onTapSticker: { sticker in
                            if viewModel.isSelectionMode {
                                viewModel.toggleSelection(sticker.id)
                            }
                        },
                        onToggleSelection: { sticker in
                            viewModel.toggleSelection(sticker.id)
                        },
                        onToggleFavorite: { sticker in
                            viewModel.setFavorite(sticker.id, value: !sticker.isFavorite)
                        },
                        onToggleArchive: { sticker in
                            viewModel.toggleArchive(sticker.id)
                        },
                        onDelete: { sticker in
                            viewModel.softDelete([sticker.id])
                        },
                        folderLookup: viewModel.foldersByID,
                        tagLookup: viewModel.tagsByID
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .safeAreaInset(edge: .bottom) {
            if viewModel.isSelectionMode && !viewModel.selectedStickerIDs.isEmpty {
                Button("Bulk Actions") {
                    showBulkActions = true
                }
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(.ultraThinMaterial)
                .overlay(Rectangle().frame(height: 0.5).foregroundStyle(.white.opacity(0.6)), alignment: .top)
            }
        }
        .sheet(isPresented: $showEditor) {
            if let pendingImage {
                ImportEditorView(image: pendingImage, livePhotoVideoURL: pendingLivePhotoVideoURL)
            }
        }
        .sheet(isPresented: $showRecentlyDeleted) {
            RecentlyDeletedView()
                .environmentObject(viewModel)
        }
        .sheet(isPresented: $showBulkActions) {
            BulkActionsView()
                .environmentObject(viewModel)
        }
        .onChange(of: selectedPickerItem) { newItem in
            guard let newItem else { return }
            Task {
                await MainActor.run {
                    isImporting = true
                    pendingLivePhotoVideoURL = nil
                }

                defer {
                    Task { @MainActor in
                        isImporting = false
                        selectedPickerItem = nil
                    }
                }

                if let data = try? await newItem.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    let liveVideoURL = await LivePhotoResourceFetcher.pairedVideoURL(for: newItem)
                    await MainActor.run {
                        pendingImage = image
                        pendingLivePhotoVideoURL = liveVideoURL
                        showEditor = true
                    }
                } else {
                    await MainActor.run {
                        importErrorMessage = "Could not load this photo. Try another image format."
                    }
                }
            }
        }
        .overlay {
            if isImporting {
                ZStack {
                    Color.black.opacity(0.15).ignoresSafeArea()
                    ProgressView("Loading Photo...")
                        .padding(16)
                        .background(.ultraThinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
        }
        .alert("Error", isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { _ in viewModel.errorMessage = nil }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "Unknown error")
        }
        .alert("Import Failed", isPresented: Binding(
            get: { importErrorMessage != nil },
            set: { _ in importErrorMessage = nil }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(importErrorMessage ?? "Unknown error")
        }
    }
}

private struct TopBar: View {
    let isSelectionMode: Bool
    let onToggleSelectionMode: () -> Void
    let onShowRecentlyDeleted: () -> Void
    @Binding var selectedPickerItem: PhotosPickerItem?

    var body: some View {
        HStack(spacing: 10) {
            Button(isSelectionMode ? "Done" : "Select", action: onToggleSelectionMode)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.white.opacity(0.8))
                .clipShape(Capsule())

            Spacer(minLength: 0)

            Text("Sticker Library")
                .font(.headline.weight(.semibold))
                .lineLimit(1)

            Spacer(minLength: 0)

            HStack(spacing: 8) {
                Button(action: onShowRecentlyDeleted) {
                    Image(systemName: "trash")
                }
                .frame(width: 34, height: 34)
                .background(Color.white.opacity(0.8))
                .clipShape(Circle())

                PhotosPicker(selection: $selectedPickerItem, matching: .any(of: [.images, .livePhotos])) {
                    Image(systemName: "plus")
                        .frame(width: 34, height: 34)
                        .background(Color.white.opacity(0.8))
                        .clipShape(Circle())
                }
            }
        }
        .frostCard()
    }
}

private struct EmptyStateView: View {
    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "sparkles.rectangle.stack")
                .font(.system(size: 44))
                .foregroundStyle(ModernStyle.tint)
            Text("No Stickers Yet")
                .font(.title3.weight(.semibold))
            Text("Tap + to import images or Live Photos and build your sticker collection.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .font(.subheadline)
        }
        .frostCard()
    }
}
