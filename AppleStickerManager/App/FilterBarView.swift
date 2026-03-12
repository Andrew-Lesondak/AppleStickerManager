import SwiftUI

struct FilterBarView: View {
    @EnvironmentObject private var viewModel: StickerLibraryViewModel

    @State private var showTagPrompt = false
    @State private var showFolderPrompt = false
    @State private var newTagName = ""
    @State private var newFolderName = ""

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("Search stickers", text: $viewModel.query.searchText)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Color.white.opacity(0.75))
                .clipShape(RoundedRectangle(cornerRadius: 12))

                Menu {
                    Picker("Sort", selection: $viewModel.query.sort) {
                        ForEach(StickerSortOption.allCases, id: \.self) { option in
                            Text(option.displayName).tag(option)
                        }
                    }
                } label: {
                    Label(viewModel.query.sort.displayName, systemImage: "arrow.up.arrow.down")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(Color.white.opacity(0.75))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ToggleChip(title: "Favorites", systemImage: "star.fill", isOn: $viewModel.query.favoritesOnly)
                    ToggleChip(title: "Archived", systemImage: "archivebox.fill", isOn: $viewModel.query.includeArchived)

                    Menu {
                        Button("All Folders") { viewModel.query.folderID = nil }
                        Divider()
                        ForEach(viewModel.snapshot.folders) { folder in
                            Button(folder.name) { viewModel.query.folderID = folder.id }
                        }
                        Divider()
                        Button("+ New Folder") { showFolderPrompt = true }
                    } label: {
                        ChipLabel(
                            title: viewModel.query.folderID.flatMap { viewModel.foldersByID[$0]?.name } ?? "Folder",
                            systemImage: "folder.fill"
                        )
                    }

                    Menu {
                        ForEach(viewModel.snapshot.tags) { tag in
                            let selected = viewModel.query.tagIDs.contains(tag.id)
                            Button(selected ? "Remove \(tag.name)" : "Add \(tag.name)") {
                                if selected {
                                    viewModel.query.tagIDs.remove(tag.id)
                                } else {
                                    viewModel.query.tagIDs.insert(tag.id)
                                }
                            }
                        }
                        Divider()
                        Button("+ New Tag") { showTagPrompt = true }
                    } label: {
                        ChipLabel(
                            title: viewModel.query.tagIDs.isEmpty ? "Tags" : "Tags (\(viewModel.query.tagIDs.count))",
                            systemImage: "tag.fill"
                        )
                    }
                }
                .padding(.horizontal, 1)
            }
        }
        .frostCard()
        .padding(.horizontal)
        .padding(.top, 8)
        .sheet(isPresented: $showTagPrompt) {
            NamePromptSheet(title: "New Tag", text: $newTagName) {
                viewModel.addTag(named: newTagName)
                newTagName = ""
                showTagPrompt = false
            }
        }
        .sheet(isPresented: $showFolderPrompt) {
            NamePromptSheet(title: "New Folder", text: $newFolderName) {
                viewModel.addFolder(named: newFolderName)
                newFolderName = ""
                showFolderPrompt = false
            }
        }
    }
}

private struct ToggleChip: View {
    let title: String
    let systemImage: String
    @Binding var isOn: Bool

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            Label(title, systemImage: systemImage)
                .font(.caption.weight(.semibold))
                .foregroundStyle(isOn ? .white : .primary)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(isOn ? ModernStyle.tint : Color.white.opacity(0.75))
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

private struct ChipLabel: View {
    let title: String
    let systemImage: String

    var body: some View {
        Label(title, systemImage: systemImage)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color.white.opacity(0.75))
            .clipShape(Capsule())
    }
}
