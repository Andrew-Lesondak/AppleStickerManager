import SwiftUI
import UIKit

struct ImportEditorView: View {
    @EnvironmentObject private var viewModel: StickerLibraryViewModel
    @Environment(\.dismiss) private var dismiss

    let image: UIImage
    let livePhotoVideoURL: URL?
    @State private var workingImage: UIImage

    @State private var name = ""
    @State private var zoom: CGFloat = 1.0
    @State private var offsetX: CGFloat = 0
    @State private var offsetY: CGFloat = 0
    @State private var selectedFolderID: UUID?
    @State private var selectedTagIDs: Set<UUID> = []
    @State private var isApplyingAutoCutout = false
    @State private var cutoutErrorMessage: String?
    @State private var useLiveAnimation = false

    init(image: UIImage, livePhotoVideoURL: URL? = nil) {
        self.image = image
        self.livePhotoVideoURL = livePhotoVideoURL
        _workingImage = State(initialValue: image)
        _useLiveAnimation = State(initialValue: livePhotoVideoURL != nil)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Preview") {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.white.opacity(0.75))
                            .aspectRatio(1, contentMode: .fit)

                        Image(uiImage: workingImage)
                            .resizable()
                            .scaledToFill()
                            .scaleEffect(zoom)
                            .offset(x: offsetX, y: offsetY)
                            .clipped()
                            .aspectRatio(1, contentMode: .fit)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    Button {
                        Task {
                            await MainActor.run { isApplyingAutoCutout = true }
                            defer { Task { @MainActor in isApplyingAutoCutout = false } }

                            let cutout = await Task.detached(priority: .userInitiated) {
                                ImageProcessor.autoCutoutSubject(from: workingImage)
                            }.value

                            await MainActor.run {
                                if let cutout {
                                    workingImage = cutout
                                } else {
                                    cutoutErrorMessage = "Could not detect a clear subject in this image."
                                }
                            }
                        }
                    } label: {
                        if isApplyingAutoCutout {
                            ProgressView().frame(maxWidth: .infinity)
                        } else {
                            Label("Auto Cutout Subject", systemImage: "wand.and.stars")
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(ModernStyle.tint)
                }

                Section("Adjust") {
                    LabeledContent("Zoom") {
                        Slider(value: $zoom, in: 1.0...3.0)
                            .tint(ModernStyle.tint)
                    }
                    LabeledContent("Offset X") {
                        Slider(value: $offsetX, in: -150...150)
                            .tint(ModernStyle.tint)
                    }
                    LabeledContent("Offset Y") {
                        Slider(value: $offsetY, in: -150...150)
                            .tint(ModernStyle.tint)
                    }
                }

                if livePhotoVideoURL != nil {
                    Section("Animation") {
                        Toggle("Use Live Animation", isOn: $useLiveAnimation)
                        Text("Animated stickers are saved as GIF and may fall back to static if file-size limits are exceeded.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Details") {
                    TextField("Sticker name", text: $name)

                    Picker("Folder", selection: $selectedFolderID) {
                        Text("None").tag(UUID?.none)
                        ForEach(viewModel.snapshot.folders) { folder in
                            Text(folder.name).tag(UUID?.some(folder.id))
                        }
                    }

                    if !viewModel.snapshot.tags.isEmpty {
                        ForEach(viewModel.snapshot.tags) { tag in
                            Toggle(isOn: Binding(
                                get: { selectedTagIDs.contains(tag.id) },
                                set: { isOn in
                                    if isOn { selectedTagIDs.insert(tag.id) }
                                    else { selectedTagIDs.remove(tag.id) }
                                }
                            )) {
                                Text(tag.name)
                            }
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(ModernStyle.pageGradient.ignoresSafeArea())
            .navigationTitle("New Sticker")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        viewModel.importSticker(
                            image: workingImage,
                            name: name,
                            zoom: zoom,
                            offset: CGPoint(x: offsetX, y: offsetY),
                            folderID: selectedFolderID,
                            tagIDs: selectedTagIDs,
                            livePhotoVideoURL: livePhotoVideoURL,
                            preferAnimated: useLiveAnimation
                        )
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .alert("Auto Cutout Failed", isPresented: Binding(
                get: { cutoutErrorMessage != nil },
                set: { _ in cutoutErrorMessage = nil }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(cutoutErrorMessage ?? "Unknown error")
            }
        }
    }
}
