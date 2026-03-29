import SwiftUI

/// Animated splash screen with floating logo and gradient intro.
struct SplashScreen: View {
    @State private var logoScale: CGFloat = 0.7
    @State private var logoOpacity: Double = 0
    @State private var textOpacity: Double = 0
    @State private var backgroundBlur: CGFloat = 40
    @State private var rotationPhase: Double = 0
    
    var body: some View {
        ZStack {
            // Background
            Color(nsColor: .windowBackgroundColor)
                .ignoresSafeArea()
            
            // Animated Ambient Glow
            GeometryReader { geo in
                ZStack {
                    Circle()
                        .fill(Color.blue.opacity(0.15))
                        .frame(width: 400, height: 400)
                        .blur(radius: 80)
                        .offset(x: -100, y: -100)
                    
                    Circle()
                        .fill(Color.cyan.opacity(0.1))
                        .frame(width: 350, height: 350)
                        .blur(radius: 70)
                        .offset(x: 150, y: 150)
                }
                .position(x: geo.size.width / 2, y: geo.size.height / 2)
                .rotationEffect(.degrees(rotationPhase))
            }
            
            VStack(spacing: 32) {
                // Logo Icon with specialized animation
                ZStack {
                    // Pulsating outer ring
                    Circle()
                        .stroke(
                            LinearGradient(colors: [.blue.opacity(0.5), .clear], startPoint: .top, endPoint: .bottom),
                            lineWidth: 2
                        )
                        .frame(width: 140, height: 140)
                        .phaseAnimator([0.9, 1.1]) { content, phase in
                            content
                                .scaleEffect(phase)
                                .opacity(2 - phase)
                        }
                    
                    Circle()
                        .fill(.ultraThinMaterial)
                        .frame(width: 120, height: 120)
                    
                    Image(systemName: "waveform")
                        .font(.system(size: 64, weight: .thin))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.blue, .cyan],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .symbolEffect(.variableColor.iterative.reversing, options: .repeating)
                        .premiumGlow()
                }
                .scaleEffect(logoScale)
                .opacity(logoOpacity)
                
                // App Name & Tagline
                VStack(spacing: 12) {
                    Text("SoundByte")
                        .font(.system(size: 48, weight: .bold, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.blue, .cyan, .blue.opacity(0.8)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .premiumGlow(color: .cyan, radius: 10)
                    
                    Text("ON-DEVICE AI AUDIO CLEANING")
                        .font(.system(size: 14, weight: .bold))
                        .kerning(4)
                        .foregroundStyle(.secondary.opacity(0.7))
                }
                .opacity(textOpacity)
                .offset(y: textOpacity == 1 ? 0 : 20)
            }
        }
        .onAppear {
            withAnimation(.spring(duration: 1.5, bounce: 0.4)) {
                logoScale = 1.0
                logoOpacity = 1.0
            }
            
            withAnimation(.easeOut(duration: 1.0).delay(0.5)) {
                textOpacity = 1.0
            }
            
            withAnimation(.linear(duration: 20).repeatForever(autoreverses: false)) {
                rotationPhase = 360
            }
        }
    }
}

#Preview {
    SplashScreen()
}
