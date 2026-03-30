import SwiftUI
import UniformTypeIdentifiers

/// Main layout: waveform area (left/center) + control panel (right).
@MainActor
struct ContentView: View {
    @State private var viewModel = AudioViewModel()
    @State private var isShowingPicker = false
    @State private var isAppReady = false
    @Namespace private var animationNamespace
    
    @Environment(\.accessibilityReduceMotion) var reduceMotion

    var body: some View {
        ZStack {
            if isAppReady {
                ZStack {
                    mainAppContent
                        .transition(.opacity.combined(with: .scale(scale: 0.98)))
                    
                    if viewModel.isMissingBundleID {
                        bundleIDWarning
                    }
                }
            } else {
                SplashScreen()
                    .transition(.opacity)
            }
        }
        .onAppear {
            // Show splash for 2s
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
                withAnimation(.spring(duration: 0.8, bounce: 0.2)) {
                    isAppReady = true
                }
            }
        }
        .frame(minWidth: 1000, minHeight: 650)
        .background(backgroundGradient)
        .onReceive(NotificationCenter.default.publisher(for: .openAudioFile)) { _ in
            isShowingPicker = true
        }
        .onReceive(NotificationCenter.default.publisher(for: .exportAudioFile)) { _ in
            viewModel.startExport()
        }
        .onReceive(NotificationCenter.default.publisher(for: .resetApp)) { _ in
            viewModel.reset()
        }
    }

    // MARK: - Main App Content

    private var mainAppContent: some View {
        HStack(spacing: 0) {
            // MARK: - Left / Center: Audio Area
            audioArea
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(32)
                .fileImporter(
                    isPresented: $isShowingPicker,
                    allowedContentTypes: [.audio, .mp3, .mpeg4Audio, .wav],
                    allowsMultipleSelection: false
                ) { result in
                    switch result {
                    case .success(let urls):
                        HapticManager.play(.alignment)
                        viewModel.handleFileDrop(urls: urls)
                    case .failure(let error) :
                        HapticManager.play(.error)
                        print("Erro ao selecionar arquivo: \(error.localizedDescription)")
                    }
                }

            // MARK: - Right: Control Panel
            ControlPanelView(
                viewModel: viewModel,
                namespace: animationNamespace
            )
            .frame(width: 300)
            .padding(.vertical, 20)
            .padding(.trailing, 20)
        }
    }

    // MARK: - Audio Area

    @ViewBuilder
    private var audioArea: some View {
        VStack(spacing: 0) {
            // Title bar
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("SoundByte")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.blue, .cyan],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )

                    if let file = viewModel.audioFile {
                        Text(file.displayName)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }
                }

                Spacer()

                // File info badge
                if let file = viewModel.audioFile {
                    fileBadge(file: file)
                        .transition(
                            .asymmetric(
                                insertion: .scale.combined(with: .opacity),
                                removal: .opacity
                            )
                        )
                }
            }
            .padding(.bottom, 20)
            .animation(.spring(duration: 0.4), value: viewModel.audioFile != nil)

            // Main content area
            ZStack {
                switch viewModel.state {
                case .idle:
                    DropZoneView(
                        isTargeted: $viewModel.isTargetedForDrop,
                        onDrop: viewModel.handleFileDrop,
                        onSelectManual: { isShowingPicker = true }
                    )
                    .transition(
                        .asymmetric(
                            insertion: .opacity.combined(with: .scale(scale: 0.95)),
                            removal: .opacity.combined(with: .scale(scale: 1.05))
                        )
                    )

                case .loading:
                    WaveformView(
                        samples: [],
                        isLoading: true,
                        flash: false
                    )
                    .transition(.opacity)

                case .processing, .ready, .exporting, .done, .error:
                    waveformWithOverlays
                        .transition(
                            .asymmetric(
                                insertion: .opacity.combined(with: .move(edge: .bottom)),
                                removal: .opacity
                            )
                        )
                }
            }
            .animation(.spring(duration: 0.5, bounce: 0.2), value: viewModel.state)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // MARK: - Waveform + Overlays

    private var waveformWithOverlays: some View {
        ZStack {
            WaveformView(
                samples: viewModel.audioFile?.samples ?? [],
                isLoading: viewModel.state == .processing,
                flash: viewModel.waveformFlash
            )

            if let file = viewModel.audioFile, !viewModel.segments.isEmpty {
                SegmentOverlayView(
                    segments: viewModel.segments,
                    totalDuration: file.duration,
                    onToggle: viewModel.toggleSegmentCut
                )
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - File Info Badge

    private func fileBadge(file: AudioFile) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "waveform")
                .foregroundStyle(.cyan)
            Text(formatDuration(file.duration))
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial, in: Capsule())
    }

    // MARK: - Background

    private var backgroundGradient: some View {
        ZStack {
            Color(nsColor: .windowBackgroundColor)
            
            if !reduceMotion {
                // Animated blobs for a modern "mesh" look
                GeometryReader { geo in
                    ZStack {
                        Circle()
                            .fill(Color.blue.opacity(0.08))
                            .frame(width: 600, height: 600)
                            .blur(radius: 100)
                            .offset(x: -200, y: -100)
                        
                        Circle()
                            .fill(Color.cyan.opacity(0.06))
                            .frame(width: 500, height: 500)
                            .blur(radius: 80)
                            .offset(x: geo.size.width - 300, y: geo.size.height - 300)
                    }
                }
            }
        }
        .ignoresSafeArea()
    }

    // MARK: - Helpers

    private func formatDuration(_ seconds: TimeInterval) -> String {
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%d:%02d", mins, secs)
    }
    // MARK: - Warnings
    
    private var bundleIDWarning: some View {
        VStack(spacing: 24) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 48))
                .foregroundStyle(.orange)
                .symbolEffect(.bounce, value: viewModel.isMissingBundleID)

            VStack(spacing: 12) {
                Text("Configuração Necessária")
                    .font(.system(.title3, design: .rounded))
                    .fontWeight(.bold)
                
                Text("Para usar a detecção por IA (Vícios/Ruídos), você precisa definir um **Bundle Identifier** no Xcode (ex: com.seu-nome.SoundByte).\n\nIsso permite que o app acesse os serviços de reconhecimento de fala do sistema.")
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal)
            }

            Button("Entendi, vou configurar") {
                withAnimation(.spring(duration: 0.5)) {
                    viewModel.isMissingBundleID = false
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding(32)
        .frame(maxWidth: 450)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .strokeBorder(.white.opacity(0.1), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.3), radius: 30)
        .transition(.asymmetric(insertion: .scale(scale: 0.9).combined(with: .opacity), removal: .opacity))
        .zIndex(100)
    }
}

#Preview {
    ContentView()
        .frame(width: 1000, height: 600)
}
