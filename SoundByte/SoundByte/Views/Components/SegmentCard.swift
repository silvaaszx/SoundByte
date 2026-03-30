import SwiftUI

/// A premium card representing a detected audio segment.
struct SegmentCard: View {
    let segment: AudioSegment
    let onToggle: () -> Void
    let onPreview: () -> Void
    
    private func handleToggle() {
        HapticManager.play(.generic)
        onToggle()
    }
    
    private func handlePreview() {
        HapticManager.play(.generic)
        onPreview()
    }
    
    var body: some View {
        HStack(spacing: 12) {
            // Category Icon
            ZStack {
                Circle()
                    .fill(categoryColor.opacity(0.15))
                    .frame(width: 32, height: 32)
                
                Image(systemName: categoryIcon)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(categoryColor)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(segment.category.rawValue)
                    .font(.subheadline.weight(.medium))
                
                Text("\(formatTime(segment.startTime)) - \(formatTime(segment.endTime)) (\(String(format: "%.1fs", segment.duration)))")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            // Actions
            HStack(spacing: 8) {
                Button(action: handlePreview) {
                    Image(systemName: "play.fill")
                        .font(.caption)
                        .padding(6)
                        .background(.ultraThinMaterial, in: Circle())
                }
                .buttonStyle(.plain)
                .help("Ouvir trecho")
                
                Button(action: handleToggle) {
                    Image(systemName: segment.isMarkedForCut ? "scissors" : "checkmark")
                        .font(.caption.weight(.bold))
                        .padding(6)
                        .background(segment.isMarkedForCut ? Color.red.opacity(0.2) : Color.green.opacity(0.2), in: Circle())
                        .foregroundStyle(segment.isMarkedForCut ? .red : .green)
                }
                .buttonStyle(.plain)
                .help(segment.isMarkedForCut ? "Manter trecho" : "Remover trecho")
            }
        }
        .padding(10)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(segment.isMarkedForCut ? Color.red.opacity(0.2) : Color.clear, lineWidth: 1)
        )
        // Accessibility
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(segment.category.rawValue), de \(formatTime(segment.startTime)) a \(formatTime(segment.endTime))")
        .accessibilityValue(segment.isMarkedForCut ? "Marcado para remoção" : "Mantido")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(named: "Trocar status") { onToggle() }
        .accessibilityAction(named: "Ouvir trecho") { onPreview() }
        .animation(.spring(duration: 0.3), value: segment.isMarkedForCut)
    }
    
    private var categoryColor: Color {
        switch segment.category {
        case .silence:    return .red
        case .noise:      return .orange
        case .fillerWord: return .purple
        }
    }
    
    private var categoryIcon: String {
        switch segment.category {
        case .silence:    return "speaker.slash.fill"
        case .noise:      return "waveform.path.ecg"
        case .fillerWord: return "text.bubble.fill"
        }
    }
    
    private func formatTime(_ seconds: TimeInterval) -> String {
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        let ms = Int((seconds.truncatingRemainder(dividingBy: 1)) * 10)
        return String(format: "%d:%02d.%d", mins, secs, ms)
    }
}
