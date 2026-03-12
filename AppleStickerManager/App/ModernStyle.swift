import SwiftUI

enum ModernStyle {
    static let pageGradient = LinearGradient(
        colors: [
            Color(red: 0.95, green: 0.98, blue: 1.0),
            Color(red: 0.93, green: 0.95, blue: 0.99),
            Color(red: 0.98, green: 0.98, blue: 1.0)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let cardBackground = Color.white.opacity(0.7)
    static let cardStroke = Color.white.opacity(0.8)
    static let tint = Color(red: 0.06, green: 0.45, blue: 0.95)
}

struct FrostCard: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(12)
            .background(.ultraThinMaterial)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(ModernStyle.cardStroke, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

extension View {
    func frostCard() -> some View {
        modifier(FrostCard())
    }
}
