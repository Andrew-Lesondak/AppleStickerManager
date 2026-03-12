import Foundation
import StoreKit

@MainActor
final class PurchaseManager: ObservableObject {
    @Published private(set) var isUnlocked = false
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?

    private let defaults = UserDefaults.standard
    private let unlockKey = "purchase.unlocked"

    func load() {
        isUnlocked = defaults.bool(forKey: unlockKey)
#if DEBUG
        // Never lock out local development if StoreKit/paywall state gets out of sync.
        if !isUnlocked {
            unlock()
        }
#endif
    }

    func purchase() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let products = try await Product.products(for: [AppConstants.stickerProductID])
            guard let product = products.first else {
                errorMessage = "Product not found. Configure StoreKit product ID."
                return
            }

            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                switch verification {
                case .verified:
                    unlock()
                case .unverified:
                    errorMessage = "Purchase verification failed."
                }
            case .pending:
                errorMessage = "Purchase pending approval."
            case .userCancelled:
                break
            @unknown default:
                errorMessage = "Unknown purchase state."
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func restore() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            try await AppStore.sync()
            // For MVP we trust prior unlock persisted once transaction verified.
            // In production, iterate current entitlements.
            isUnlocked = defaults.bool(forKey: unlockKey)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func unlockForDebug() {
        unlock()
    }

    private func unlock() {
        defaults.set(true, forKey: unlockKey)
        isUnlocked = true
    }
}
