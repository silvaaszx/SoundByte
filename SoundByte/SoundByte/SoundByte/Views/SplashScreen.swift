import SwiftUI

/// Animated splash screen with floating logo and gradient intro.
struct SplashScreen: View {
    @State private var logoScale: CGFloat = 0.8
    @State private var logoOpacity: Double = 0
    @State private var textOpacity: Double = 0
    @State private var backgroundBlur: CGFloat = 20
    
    var body: some View {
        ZStack {
            // Background
            Color(.windowBackgroundColor)
                .ignoresSafeArea()
            
            // Animated Gradient Glow
            RadialGradient(
                colors: [.blue.opacity(0.15), .clear],
                center: .center,
                startRadius: 0,
                endRadius: 300
            )
            .scaleEffect(logoScale * 1.5)
            .blur(radius: backgroundBlur)
            
            VStack(spacing: 24) {
                // Logo Icon
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [.blue.opacity(0.2), .clear],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 120, height: 120)
                    
                    Image(systemName: "waveform")
                        .font(.system(size: 60, weight: .thin))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.blue, .cyan],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .symbolEffect(.variableColor.iterative.reversing, options: .repeating)
                }
                .scaleEffect(logoScale)
                .opacity(logoOpacity)
                
                // App Name
                VStack(spacing: 8) {
                    Text("SoundByte")
                        .font(.system(size: 42, weight: .bold, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.blue, .cyan],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                    
                    Text("On-Device Audio Cleaning")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundStyle(.secondary)
                        .kerning(2)
                }
                .tracking(1)
                .opacity(textOpacity)
                .offset(y: textOpacity == 1 ? 0 : 10)
            }
        }
        .onAppear {
            withAnimation(.spring(duration: 1.2, bounce: 0.4)) {
                logoScale = 1.0
                logoOpacity = 1.0
            }
            
            withAnimation(.easeIn(duration: 0.8).delay(0.4)) {
                textOpacity = 1.0
            }
            
            withAnimation(.easeInOut(duration: 2.0).delay(0.5)) {
                backgroundBlur = 10
            }
        }
    }
}

#Preview {
    SplashScreen()
}
