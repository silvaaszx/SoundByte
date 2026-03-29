import SwiftUI

/// Translucent colored overlays on the waveform indicating segments marked for cut.
struct SegmentOverlayView: View {
    let segments: [AudioSegment]
    let totalDuration: TimeInterval
    let onToggle: (UUID) -> Void

    var body: some View {
        GeometryReader { geo in
            let totalWidth = geo.size.width

            ZStack(alignment: .leading) {
                ForEach(segments) { segment in
                    if segment.isMarkedForCut {
                        segmentRect(
                            segment: segment,
                            totalWidth: totalWidth,
                            height: geo.size.height
                        )
                        .transition(
                            .asymmetric(
                                insertion: .opacity
                                    .combined(with: .move(edge: .bottom))
                                    .combined(with: .scale(scale: 0.95)),
                                removal: .opacity
                                    .combined(with: .scale(scale: 0.85))
                            )
                        )
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func segmentRect(
        segment: AudioSegment,
        totalWidth: CGFloat,
        height: CGFloat
    ) -> some View {
        let startFraction = totalDuration > 0
            ? CGFloat(segment.startTime / totalDuration)
            : 0
        let endFraction = totalDuration > 0
            ? CGFloat(segment.endTime / totalDuration)
            : 0
        let x = startFraction * totalWidth
        let width = (endFraction - startFraction) * totalWidth

        let color: Color = {
            switch segment.category {
            case .silence:    return .red
            case .noise:      return .orange
            case .fillerWord: return .purple
            }
        }()

        RoundedRectangle(cornerRadius: 6)
            .fill(color.opacity(0.25))
            .background(.ultraThinMaterial)
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .strokeBorder(color.opacity(0.5), lineWidth: 1.5)
            )
            .shadow(color: color.opacity(0.15), radius: 4, x: 0, y: 2)
            .frame(width: max(width, 6), height: height)
            .offset(x: x)
            .contentShape(Rectangle())
            .onTapGesture {
                onToggle(segment.id)
            }
            .help("Clique para desmarcar: \(segment.category.rawValue)")
            #if os(macOS)
            .onHover { hovering in
                if hovering {
                    NSCursor.pointingHand.push()
                } else {
                    NSCursor.pop()
                }
            }
            #endif
    }
}

#Preview {
    let segments: [AudioSegment] = [
        .init(startTime: 3, endTime: 6, category: .silence),
        .init(startTime: 12, endTime: 15, category: .noise),
        .init(startTime: 22, endTime: 23.5, category: .fillerWord),
    ]

    SegmentOverlayView(
        segments: segments,
        totalDuration: 47,
        onToggle: { _ in }
    )
    .frame(width: 600, height: 200)
    .background(Color.gray.opacity(0.1))
    .padding()
}
