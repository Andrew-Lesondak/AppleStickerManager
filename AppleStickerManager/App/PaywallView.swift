import SwiftUI

struct PaywallView: View {
    @EnvironmentObject private var purchaseManager: PurchaseManager

    var body: some View {
        ZStack {
            ModernStyle.pageGradient.ignoresSafeArea()

            VStack(spacing: 20) {
                Spacer()

                VStack(spacing: 10) {
                    Image(systemName: "sparkles.rectangle.stack.fill")
                        .font(.system(size: 46))
                        .foregroundStyle(ModernStyle.tint)

                    Text("Apple Sticker Manager")
                        .font(.largeTitle.weight(.bold))

                    Text("One-time unlock for full sticker management, animated stickers, and iMessage sending.")
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 10)
                }
                .frostCard()
                .padding(.horizontal)

                VStack(spacing: 12) {
                    Button(action: { Task { await purchaseManager.purchase() } }) {
                        if purchaseManager.isLoading {
                            ProgressView()
                                .frame(maxWidth: .infinity)
                        } else {
                            Text("Unlock App")
                                .fontWeight(.semibold)
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(ModernStyle.tint)

                    Button("Restore Purchases") {
                        Task { await purchaseManager.restore() }
                    }
                    .buttonStyle(.bordered)

                    Button("Developer Access") {
                        purchaseManager.unlockForDebug()
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal)

                if let error = purchaseManager.errorMessage {
                    Text(error)
                        .foregroundStyle(.red)
                        .font(.footnote)
                        .padding(.horizontal)
                }

                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}
