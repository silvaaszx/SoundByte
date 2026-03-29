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

                VStack(spacing: 24) {
                    ZStack {
                        // Ambient glow that expands on hover
                        Circle()
                            .fill(Color.accentColor.opacity(isTargeted ? 0.2 : 0.05))
                            .frame(width: isTargeted ? 160 : 120, height: isTargeted ? 160 : 120)
                            .blur(radius: 20)
                        
                        Image(systemName: "mic.badge.plus")
                            .font(.system(size: 56, weight: .thin))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: isTargeted ? [.accentColor, .cyan] : [.secondary.opacity(0.5), .secondary.opacity(0.3)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .scaleEffect(isTargeted ? 1.2 : 1.0)
                            .offset(y: iconFloat ? -8 : 8)
                            .symbolEffect(.pulse, options: .repeating, value: isTargeted)
                            .premiumGlow(color: .accentColor, radius: isTargeted ? 20 : 0)
                    }
                    .animation(.spring(duration: 0.4, bounce: 0.3), value: isTargeted)

                    VStack(spacing: 8) {
                        Text("Pronto para Transformar?")
                            .font(.system(.title2, design: .rounded))
                            .fontWeight(.bold)
                            .foregroundStyle(.primary.opacity(0.9))

                        Text("Arraste seu áudio aqui ou clique para selecionar")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .opacity(isTargeted ? 0.6 : 1)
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
