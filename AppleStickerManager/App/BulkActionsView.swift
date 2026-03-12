import SwiftUI

struct BulkActionsView: View {
    @EnvironmentObject private var viewModel: StickerLibraryViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                ModernStyle.pageGradient.ignoresSafeArea()

                List {
                    Section("Folder") {
                        Button("Clear Folder") {
                            viewModel.bulkSetFolder(nil)
                            dismiss()
                        }
                        ForEach(viewModel.snapshot.folders) { folder in
                            Button("Move to \(folder.name)") {
                                viewModel.bulkSetFolder(folder.id)
                                dismiss()
                            }
                        }
                    }

                    Section("Tags") {
                        ForEach(viewModel.snapshot.tags) { tag in
                            Button("Add tag: \(tag.name)") {
                                viewModel.bulkAddTag(tag.id)
                                dismiss()
                            }
                        }
                    }

                    Section {
                        Button("Delete Selected", role: .destructive) {
                            viewModel.softDelete(viewModel.selectedStickerIDs)
                            dismiss()
                        }
                    }
                }
                .scrollContentBackground(.hidden)
                .listRowSpacing(8)
            }
            .navigationTitle("Bulk Actions")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}
