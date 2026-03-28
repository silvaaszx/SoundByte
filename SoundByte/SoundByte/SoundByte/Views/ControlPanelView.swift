import SwiftUI

/// Right-hand control panel with detection toggles and the export button.
struct ControlPanelView: View {
    @Bindable var viewModel: AudioViewModel
    let namespace: Namespace.ID

    var body: some View {
        VStack(spacing: 0) {
            // Header
            header
                .padding(.bottom, 24)

            // Detection Toggles
            detectionToggles
                .padding(.bottom, 24)

            Divider()
                .padding(.bottom, 24)

            // Segments summary
            if !viewModel.segments.isEmpty {
                segmentsSummary
                    .padding(.bottom, 24)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }

            Spacer()

            // Export
            ExportButtonView(
                state: viewModel.state,
                progress: viewModel.exportProgress,
                namespace: namespace,
                onExport: viewModel.startExport,
                onOpen: viewModel.openInFinder,
                onReset: viewModel.reset
            )
        }
        .padding(24)
        .frame(maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(.ultraThinMaterial)
                .shadow(color: .black.opacity(0.08), radius: 12, x: -4, y: 0)
        )
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: "slider.horizontal.3")
                    .foregroundStyle(.blue)
                    .font(.title3)
                Text("Controles")
                    .font(.title3)
                    .fontWeight(.semibold)
            }

            Text(viewModel.state.statusLabel)
                .font(.caption)
                .foregroundStyle(.secondary)
                .animation(.easeInOut, value: viewModel.state)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Detection Toggles

    private var detectionToggles: some View {
        VStack(spacing: 16) {
            Text("Detecção")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)

            styledToggle(
                title: "Silêncios Longos",
                icon: "speaker.slash.fill",
                color: .red,
                isOn: $viewModel.detectSilence
            )

            styledToggle(
                title: "Ruído de Fundo",
                icon: "waveform.path.ecg",
                color: .orange,
                isOn: $viewModel.detectNoise
            )

            styledToggle(
                title: "Vícios de Linguagem",
                icon: "text.bubble.fill",
                color: .purple,
                isOn: $viewModel.detectFillerWords
            )
        }
    }

    @ViewBuilder
    private func styledToggle(
        title: String,
        icon: String,
        color: Color,
        isOn: Binding<Bool>
    ) -> some View {
        Toggle(isOn: Binding(
            get: { isOn.wrappedValue },
            set: { newValue in
                isOn.wrappedValue = newValue
                viewModel.onToggleChanged()
            }
        )) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.body)
                    .foregroundStyle(color)
                    .frame(width: 24)

                Text(title)
                    .font(.subheadline)
            }
        }
        .toggleStyle(.switch)
        .tint(color)
    }

    // MARK: - Segments Summary

    private var segmentsSummary: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Segmentos Detectados")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)

            let markedCount = viewModel.segments.filter(\.isMarkedForCut).count
            let totalCount = viewModel.segments.count

            HStack {
                Label("\(markedCount)/\(totalCount)", systemImage: "scissors")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)

                Spacer()

                let savedTime = viewModel.segments
                    .filter(\.isMarkedForCut)
                    .reduce(0) { $0 + $1.duration }

                Text("-\(String(format: "%.1f", savedTime))s")
                    .font(.caption.monospacedDigit().weight(.bold))
                    .foregroundColor(.green)
            }

            // Per-category breakdown
            ForEach(AudioSegment.Category.allCases, id: \.rawValue) { cat in
                let catSegments = viewModel.segments.filter { $0.category == cat }
                if !catSegments.isEmpty {
                    let catColor: Color = {
                        switch cat {
                        case .silence:    return .red
                        case .noise:      return .orange
                        case .fillerWord: return .purple
                        }
                    }()

                    HStack(spacing: 6) {
                        Circle()
                            .fill(catColor)
                            .frame(width: 8, height: 8)
                        Text(cat.rawValue)
                            .font(.caption2)
                        Spacer()
                        Text("\(catSegments.count)")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }
}
