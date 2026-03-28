import SwiftUI

/// Canvas-based waveform renderer with skeleton loading state.
struct WaveformView: View {
    let samples: [Float]
    let isLoading: Bool
    let flash: Bool

    @State private var revealProgress: CGFloat = 0

    var body: some View {
        ZStack {
            // Background
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.controlBackgroundColor).opacity(0.5))

            // Waveform bars
            Canvas { context, size in
                let barCount = samples.count
                guard barCount > 0, size.width > 1, size.height > 1 else { return }

                let barWidth = size.width / CGFloat(barCount)
                let midY = size.height / 2
                let maxBarHeight = size.height * 0.45

                for (index, sample) in samples.enumerated() {
                    let barHeight = max(0, CGFloat(sample) * maxBarHeight)
                    let x = CGFloat(index) * barWidth

                    // Gradient-like coloring based on amplitude
                    let hue = 0.55 + Double(sample) * 0.12 // cyan to blue
                    let color = Color(hue: hue, saturation: 0.7, brightness: 0.85)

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
                        Path(roundedRect: topRect, cornerRadius: 1.5),
                        with: .color(color)
                    )
                    context.fill(
                        Path(roundedRect: bottomRect, cornerRadius: 1.5),
                        with: .color(color.opacity(0.5))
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
            .opacity(flash ? 0.4 : 1)
            .animation(.easeInOut(duration: 0.15), value: flash)

            // Skeleton loading overlay
            if isLoading {
                skeletonBars
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.8).delay(0.1)) {
                revealProgress = 1
            }
        }
        .onChange(of: samples.count) {
            revealProgress = 0
            withAnimation(.easeOut(duration: 0.8).delay(0.1)) {
                revealProgress = 1
            }
        }
    }

    // MARK: - Skeleton

    private var skeletonBars: some View {
        HStack(spacing: 2) {
            ForEach(0..<60, id: \.self) { i in
                let h = 0.2 + 0.6 * abs(sin(Double(i) * 0.4))
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color.secondary.opacity(0.15))
                    .frame(maxHeight: .infinity)
                    .scaleEffect(y: CGFloat(h), anchor: .center)
            }
        }
        .padding(.horizontal, 8)
        .skeletonShimmer(active: true)
        .clipShape(RoundedRectangle(cornerRadius: 16))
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
