import SwiftUI

@main
struct AppleStickerManagerApp: App {
    @StateObject private var purchaseManager = PurchaseManager()
    @StateObject private var viewModel = StickerLibraryViewModel()

    var body: some Scene {
        WindowGroup {
            Group {
                if purchaseManager.isUnlocked {
                    RootLibraryView()
                        .environmentObject(viewModel)
                } else {
                    PaywallView()
                        .environmentObject(purchaseManager)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .task {
                purchaseManager.load()
                viewModel.load()
                viewModel.mergeFromCloud()
            }
        }
    }
}
