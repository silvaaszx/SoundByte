import SwiftUI

/// Export button that morphs into a circular progress indicator.
struct ExportButtonView: View {
    let state: ProcessingState
    let progress: Double
    let namespace: Namespace.ID
    let onExport: () -> Void
    let onOpen: () -> Void
    let onReset: () -> Void

    private let matchID = "exportControl"

    var body: some View {
        Group {
            switch state {
            case .exporting:
                progressRing
                    .matchedGeometryEffect(id: matchID, in: namespace)

            case .done:
                doneIndicator
                    .matchedGeometryEffect(id: matchID, in: namespace)
            
            case .error(let message):
                errorIndicator(message: message)
                    .matchedGeometryEffect(id: matchID, in: namespace)
            
            default:
                exportButton
                    .matchedGeometryEffect(id: matchID, in: namespace)
            }
        }
        .animation(.spring(duration: 0.5, bounce: 0.3), value: isExporting)
    }

    private var isExporting: Bool {
        if case .exporting = state { return true }
        if case .done = state { return true }
        return false
    }

    // MARK: - Subviews

    private var exportButton: some View {
        Button(action: {
            HapticManager.play(.generic)
            onExport()
        }) {
            HStack(spacing: 12) {
                Image(systemName: "waveform.and.magnifyingglass")
                    .font(.body.weight(.semibold))
                Text("Exportar Áudio Limpo")
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                LinearGradient(
                    colors: [.blue, .cyan],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .foregroundColor(.white)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .shadow(
                color: .blue.opacity(0.3),
                radius: 12,
                y: 6
            )
        }
        .buttonStyle(.plain)
        .disabled(!state.isInteractive)
        .opacity(state.isInteractive ? 1 : 0.5)
        #if os(macOS)
        .onHover { hovering in
            if hovering && state.isInteractive {
                NSCursor.pointingHand.push()
            } else {
                NSCursor.pop()
            }
        }
        #endif
    }

    private var progressRing: some View {
        VStack(spacing: 16) {
            ZStack {
                // Track
                Circle()
                    .strokeBorder(
                        Color.blue.opacity(0.15),
                        lineWidth: 6
                    )
                    .frame(width: 80, height: 80)

                // Progress arc
                Circle()
                    .trim(from: 0, to: CGFloat(progress))
                    .stroke(
                        LinearGradient(
                            colors: [.blue, .cyan],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        style: StrokeStyle(
                            lineWidth: 6,
                            lineCap: .round
                        )
                    )
                    .frame(width: 80, height: 80)
                    .rotationEffect(.degrees(-90))

                Text("\(Int(progress * 100))%")
                    .font(.system(.body, design: .rounded).monospacedDigit())
                    .fontWeight(.bold)
                    .foregroundStyle(.primary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Progresso da exportação")
            .accessibilityValue("\(Int(progress * 100)) por cento")

            Text("Processando...")
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
    }

    private var doneIndicator: some View {
            VStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(Color.green.opacity(0.15))
                        .frame(width: 80, height: 80)
                        .premiumGlow(color: .green, radius: 15)

                    Image(systemName: "checkmark")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundColor(.green)
                        .symbolEffect(.bounce, value: state == .done)
                }
                .onAppear { HapticManager.play(.alignment) }

                VStack(spacing: 4) {
                    Text("Concluído!")
                        .font(.system(.headline, design: .rounded))
                        .foregroundColor(.green)
                    
                    Text("Arquivo salvo em Downloads")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Exportação concluída com sucesso")
                .accessibilityAddTraits(.isStaticText)
            
            // "Show in Finder" style button
            HStack(spacing: 12) {
                Button(action: {
                    HapticManager.play(.generic)
                    onOpen()
                }) { 
                    HStack(spacing: 6) {
                        Image(systemName: "folder.fill")
                        Text("Ver no Finder")
                    }
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(.ultraThinMaterial, in: Capsule())
                }
                .buttonStyle(.plain)

                Button(action: {
                    HapticManager.play(.generic)
                    onReset()
                }) { 
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.counterclockwise")
                        Text("Novo Áudio")
                    }
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.blue.opacity(0.15), in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
    }

    private func errorIndicator(message: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.circle.fill")
                .font(.system(size: 32))
                .foregroundColor(.red)
            
            VStack(spacing: 4) {
                Text("Erro na Exportação")
                    .font(.headline)
                    .foregroundColor(.red)
                
                Text(message)
                    .font(.caption)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal)
            }
            .onAppear { HapticManager.play(.error) }
            
            Button("Tentar Novamente") {
                HapticManager.play(.generic)
                onExport()
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
    }
}
