import SwiftUI

/// Reusable animated gradient border that rotates continuously.
struct AnimatedGradientBorder: View {
    let cornerRadius: CGFloat
    let lineWidth: CGFloat
    let isActive: Bool

    @State private var rotation: Double = 0

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .strokeBorder(
                AngularGradient(
                    gradient: Gradient(colors: [
                        Color.cyan,
                        Color.blue,
                        Color.purple,
                        Color.pink,
                        Color.cyan
                    ]),
                    center: .center,
                    startAngle: .degrees(rotation),
                    endAngle: .degrees(rotation + 360)
                ),
                lineWidth: lineWidth
            )
            .opacity(isActive ? 1 : 0)
            .animation(.easeInOut(duration: 0.3), value: isActive)
            .onAppear {
                withAnimation(
                    .linear(duration: 3)
                    .repeatForever(autoreverses: false)
                ) {
                    rotation = 360
                }
            }
    }
}

#Preview {
    AnimatedGradientBorder(
        cornerRadius: 20,
        lineWidth: 3,
        isActive: true
    )
    .frame(width: 300, height: 200)
    .padding()
}
