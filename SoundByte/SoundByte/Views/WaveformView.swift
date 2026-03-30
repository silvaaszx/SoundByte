import SwiftUI

/// Canvas-based waveform renderer with skeleton loading state.
struct WaveformView: View {
    let samples: [Float]
    let isLoading: Bool
    let flash: Bool

    @State private var revealProgress: CGFloat = 0
    @State private var sheenOffset: CGFloat = -1.0
    
    @Environment(\.accessibilityReduceMotion) var reduceMotion

    var body: some View {
        ZStack {
            // Background with subtle glass effect
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.controlBackgroundColor).opacity(0.4))
                .glassCard(cornerRadius: 16)

            // Waveform bars
            Canvas { context, size in
                let barCount = samples.count
                guard barCount > 0, size.width > 1, size.height > 1 else { return }

                let barWidth = size.width / CGFloat(barCount)
                let midY = size.height / 2
                let maxBarHeight = size.height * 0.45

                for (index, sample) in samples.enumerated() {
                    let barHeight = max(2, CGFloat(sample) * maxBarHeight)
                    let x = CGFloat(index) * barWidth

                    // Gradient-like coloring based on amplitude
                    let hue = 0.58 + Double(sample) * 0.08 // deeper cyan to blue
                    let color = Color(hue: hue, saturation: 0.8, brightness: 0.9)

                    // Top bar (mirror)
                    let topRect = CGRect(
                        x: x + 1,
                        y: midY - barHeight,
                        width: max(barWidth - 2, 1),
                        height: barHeight
                    )

                    // Bottom bar (mirror)
                    let bottomRect = CGRect(
                        x: x + 1,
                        y: midY,
                        width: max(barWidth - 2, 1),
                        height: barHeight
                    )

                    context.fill(
                        Path(roundedRect: topRect, cornerRadius: 2),
                        with: .color(color)
                    )
                    context.fill(
                        Path(roundedRect: bottomRect, cornerRadius: 2),
                        with: .color(color.opacity(0.4))
                    )
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .mask {
                // Reveal animation mask
                GeometryReader { geo in
                    Rectangle()
                        .frame(width: geo.size.width * revealProgress)
                }
            }
            .overlay {
                // Scanning Sheen Effect
                if !isLoading && !samples.isEmpty && !reduceMotion {
                    GeometryReader { geo in
                        Rectangle()
                            .fill(
                                LinearGradient(
                                    colors: [.clear, .white.opacity(0.1), .white.opacity(0.3), .white.opacity(0.1), .clear],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: geo.size.width * 0.3)
                            .offset(x: sheenOffset * geo.size.width * 2)
                            .blendMode(.screen)
                    }
                }
            }
            .opacity(flash ? 0.3 : 1)
            .animation(.easeInOut(duration: 0.2), value: flash)
            .accessibilityLabel(isLoading ? "Analisando áudio" : "Forma de onda do áudio")
            .accessibilityValue(isLoading ? "" : "Visualização de \(samples.count) amostras")

            // Skeleton loading overlay
            if isLoading {
                skeletonBars
            }
        }
        .onAppear {
            startAnimations()
        }
        .onChange(of: samples.count) {
            revealProgress = 0
            withAnimation(.easeOut(duration: 1.0).delay(0.2)) {
                revealProgress = 1
            }
        }
    }

    private func startAnimations() {
        withAnimation(.easeOut(duration: 1.0).delay(0.2)) {
            revealProgress = 1
        }
        
        if !reduceMotion {
            withAnimation(.linear(duration: 4.0).repeatForever(autoreverses: false)) {
                sheenOffset = 1.0
            }
        }
    }

    // MARK: - Skeleton

    private var skeletonBars: some View {
        HStack(spacing: 3) {
            ForEach(0..<45, id: \.self) { i in
                let h = 0.3 + 0.5 * abs(sin(Double(i) * 0.3))
                RoundedRectangle(cornerRadius: 3)
                    .fill(Color.blue.opacity(0.1))
                    .frame(maxHeight: .infinity)
                    .scaleEffect(y: CGFloat(h), anchor: .center)
            }
        }
        .padding(.horizontal, 12)
        .skeletonShimmer(active: true)
    }
}

#Preview("Waveform") {
    let mockSamples: [Float] = (0..<200).map { i in
        let x = Float(i) / 200
        return abs(sin(x * .pi * 6)) * 0.6 + Float.random(in: 0...0.35)
    }

    WaveformView(
        samples: mockSamples,
        isLoading: false,
        flash: false
    )
    .frame(width: 600, height: 200)
    .padding()
}

#Preview("Loading Skeleton") {
    WaveformView(
        samples: [],
        isLoading: true,
        flash: false
    )
    .frame(width: 600, height: 200)
    .padding()
}
