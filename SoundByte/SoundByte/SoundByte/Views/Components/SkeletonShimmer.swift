import SwiftUI

/// A shimmer/skeleton loading effect modifier.
struct SkeletonShimmer: ViewModifier {
    let isActive: Bool

    @State private var phase: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .overlay {
                if isActive {
                    GeometryReader { geo in
                        let width = geo.size.width
                        
                        if width > 0 {
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0),
                                    Color.white.opacity(0.15),
                                    Color.white.opacity(0.3),
                                    Color.white.opacity(0.15),
                                    Color.white.opacity(0),
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                            .frame(width: max(0, width * 0.5))
                            .offset(x: phase * width * 1.5 - width * 0.25)
                            .allowsHitTesting(false)
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .onAppear {
                        withAnimation(
                            .linear(duration: 1.5)
                            .repeatForever(autoreverses: false)
                        ) {
                            phase = 1
                        }
                    }
                }
            }
    }
}

extension View {
    func skeletonShimmer(active: Bool) -> some View {
        modifier(SkeletonShimmer(isActive: active))
    }
}

#Preview {
    RoundedRectangle(cornerRadius: 12)
        .fill(Color.gray.opacity(0.2))
        .frame(width: 400, height: 100)
        .skeletonShimmer(active: true)
        .padding()
}
