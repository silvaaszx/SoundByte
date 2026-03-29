import SwiftUI

/// A reusable glassmorphism card style with material background and subtle border.
struct GlassModifier: ViewModifier {
    var cornerRadius: CGFloat
    var shadowRadius: CGFloat
    var opacity: Double
    
    func body(content: Content) -> some View {
        content
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(.white.opacity(0.1), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.1), radius: shadowRadius, x: 0, y: 4)
    }
}

extension View {
    func glassCard(cornerRadius: CGFloat = 20, shadowRadius: CGFloat = 12, opacity: Double = 0.5) -> some View {
        self.modifier(GlassModifier(cornerRadius: cornerRadius, shadowRadius: shadowRadius, opacity: opacity))
    }
    
    func premiumGlow(color: Color = .blue, radius: CGFloat = 20) -> some View {
        self.shadow(color: color.opacity(0.3), radius: radius, x: 0, y: 0)
    }
}
