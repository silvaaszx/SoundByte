import SwiftUI
import UniformTypeIdentifiers

/// The drag-and-drop landing zone with animated idle, hover, and drop states.
struct DropZoneView: View {
    @Binding var isTargeted: Bool
    let onDrop: ([URL]) -> Void
    var onSelectManual: (() -> Void)? = nil

    @State private var iconFloat: Bool = false

    var body: some View {
        ZStack {
            // Dashed border
            RoundedRectangle(cornerRadius: 24)
                .strokeBorder(
                    style: StrokeStyle(
                        lineWidth: 2.5,
                        dash: [12, 8]
                    )
                )
                .foregroundStyle(
                    isTargeted
                    ? Color.accentColor
                    : Color.secondary.opacity(0.4)
                )

            // Animated gradient border on hover
            AnimatedGradientBorder(
                cornerRadius: 24,
                lineWidth: 3,
                isActive: isTargeted
            )

            // Inner content
            VStack(spacing: 20) {
                ZStack {
                    // Glow behind icon
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color.accentColor.opacity(isTargeted ? 0.3 : 0),
                                    .clear
                                ],
                                center: .center,
                                startRadius: 0,
                                endRadius: 60
                            )
                        )
                        .frame(width: 120, height: 120)

                    Image(systemName: "mic.badge.plus")
                        .font(.system(size: 48, weight: .light))
                        .foregroundStyle(
                            isTargeted
                            ? Color.accentColor
                            : Color.secondary.opacity(0.6)
                        )
                        .scaleEffect(isTargeted ? 1.15 : 1.0)
                        .offset(y: iconFloat ? -6 : 6)
                        .symbolEffect(.pulse, options: .repeating, value: isTargeted)
                }
                .animation(.easeInOut(duration: 0.3), value: isTargeted)

                VStack(spacing: 6) {
                    Text("Arraste seu áudio aqui")
                        .font(.title3)
                        .fontWeight(.medium)
                        .foregroundStyle(.primary.opacity(0.8))

                    Text("MP3, WAV, M4A, AAC")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .opacity(isTargeted ? 0.5 : 1)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(
                    isTargeted
                    ? Color.accentColor.opacity(0.05)
                    : Color.clear
                )
        )
        .contentShape(Rectangle())
        .onTapGesture {
            // Trigger manual selection (via Binding or a closure)
            onSelectManual?()
        }
        .onAppear {
            withAnimation(
                .easeInOut(duration: 2.0)
                .repeatForever(autoreverses: true)
            ) {
                iconFloat = true
            }
        }
        .dropDestination(for: URL.self) { urls, _ in
            onDrop(urls)
            return !urls.isEmpty
        } isTargeted: { targeted in
            withAnimation(.easeInOut(duration: 0.25)) {
                isTargeted = targeted
            }
        }
    }
}

#Preview {
    DropZoneView(isTargeted: .constant(false)) { _ in }
        .frame(width: 500, height: 350)
        .padding()
}
