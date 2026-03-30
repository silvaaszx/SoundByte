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
            VStack(spacing: 12) {
                ExportButtonView(
                    state: viewModel.state,
                    progress: viewModel.exportProgress,
                    namespace: namespace,
                    onExport: viewModel.startExport,
                    onOpen: viewModel.openInFinder,
                    onReset: viewModel.reset
                )
                
                Button(action: {
                    if let url = URL(string: "https://github.com/silvaaszx/SoundByte/issues") {
                        NSWorkspace.shared.open(url)
                    }
                }) {
                    Label("Suporte Técnico", systemImage: "questionmark.circle")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .padding(.top, 4)
                .help("Abrir página de suporte")
            }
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
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Segmentos")
                    .font(.subheadline)
                    .fontWeight(.bold)
                    .foregroundStyle(.primary.opacity(0.8))
                
                Spacer()
                
                let markedCount = viewModel.segments.filter(\.isMarkedForCut).count
                Text("\(markedCount)/\(viewModel.segments.count)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(.ultraThinMaterial, in: Capsule())
            }

            ScrollView {
                VStack(spacing: 8) {
                    ForEach(viewModel.segments) { segment in
                        SegmentCard(
                            segment: segment,
                            onToggle: { viewModel.toggleSegmentCut(id: segment.id) },
                            onPreview: { viewModel.playSegment(id: segment.id) }
                        )
                    }
                }
                .padding(.vertical, 4)
            }
            .frame(maxHeight: 300)
            
            // Total Savings
            let savedTime = viewModel.segments
                .filter(\.isMarkedForCut)
                .reduce(0) { $0 + $1.duration }
            
            if savedTime > 0 {
                HStack {
                    Label("Tempo economizado:", systemImage: "clock.fill")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("-\(String(format: "%.1fs", savedTime))")
                        .font(.caption.bold().monospacedDigit())
                        .foregroundColor(.green)
                }
                .padding(8)
                .background(Color.green.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
                .transition(.scale.combined(with: .opacity))
            }
        }
    }
}
