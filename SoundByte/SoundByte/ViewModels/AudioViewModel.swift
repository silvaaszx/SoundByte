import SwiftUI

/// Central view model that drives the entire SoundByte UI.
@MainActor @Observable
final class AudioViewModel {

    // MARK: - Published State

    var state: ProcessingState = .idle
    var audioFile: AudioFile?
    var segments: [AudioSegment] = []

    // Detection toggles
    var detectSilence: Bool = true
    var detectNoise: Bool = true
    var detectFillerWords: Bool = true

    // Visual flags
    var isTargetedForDrop: Bool = false
    var waveformFlash: Bool = false
    var exportProgress: Double = 0
    var lastExportURL: URL?
    var isMissingBundleID: Bool = false

    // MARK: - Dependencies

    private let processor: AudioProcessingProtocol

    init(processor: AudioProcessingProtocol = AudioProcessingService()) {
        self.processor = processor
    }

    // MARK: - Actions

    func handleFileDrop(urls: [URL]) {
        guard let url = urls.first else { return }

        // Detect if Bundle ID is missing (required for Speech/SoundAnalysis)
        let bid = Bundle.main.bundleIdentifier
        isMissingBundleID = (bid == nil || bid?.isEmpty == true || bid?.contains("com.apple.dt") == true)

        Task {
            await loadAndProcess(url: url)
        }
    }

    func loadAndProcess(url: URL) async {
        withAnimation(.easeInOut(duration: 0.5)) {
            state = .loading
            segments = []
        }

        do {
            let file = try await processor.loadAudio(url: url)

            withAnimation(.easeInOut(duration: 0.4)) {
                audioFile = file
                state = .processing
            }

            await runDetection(on: file)

            withAnimation(.spring(duration: 0.5, bounce: 0.3)) {
                state = .ready
            }
        } catch {
            withAnimation {
                state = .idle
            }
        }
    }

    func toggleSegmentCut(id: UUID) {
        guard let index = segments.firstIndex(where: { $0.id == id }) else { return }
        withAnimation(.spring(duration: 0.35, bounce: 0.2)) {
            segments[index].isMarkedForCut.toggle()
        }
    }

    func onToggleChanged() {
        // Flash the waveform to indicate reprocessing
        withAnimation(.easeInOut(duration: 0.15)) {
            waveformFlash = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
            withAnimation(.easeInOut(duration: 0.3)) {
                self?.waveformFlash = false
            }
        }

        guard let file = audioFile else { return }
        Task {
            withAnimation(.easeInOut(duration: 0.3)) {
                state = .processing
            }
            await runDetection(on: file)
            withAnimation(.spring(duration: 0.5, bounce: 0.3)) {
                state = .ready
            }
        }
    }

    func startExport() {
        guard let file = audioFile else { return }
        let markedSegments = segments.filter(\.isMarkedForCut)
        
        if markedSegments.isEmpty {
            withAnimation(.spring(duration: 0.5)) {
                state = .error(message: "Selecione ao menos um trecho para remover antes de exportar.")
            }
            return
        }

        withAnimation(.easeInOut(duration: 0.4)) {
            state = .exporting(progress: 0)
            exportProgress = 0
            lastExportURL = nil
        }

        Task {
            do {
                // Use a sendable progress holder to bridge the concurrency boundary
                let progressStream = AsyncStream<Double> { continuation in
                    Task {
                        do {
                            let resultURL = try await processor.exportCleanAudio(
                                from: file,
                                removing: markedSegments
                            ) { progress in
                                continuation.yield(progress)
                            }
                            
                            await MainActor.run {
                                self.lastExportURL = resultURL
                            }
                            continuation.finish()
                        } catch {
                            continuation.finish()
                        }
                    }
                }

                var success = false
                for await progress in progressStream {
                    withAnimation(.linear(duration: 0.1)) {
                        exportProgress = progress
                        state = .exporting(progress: progress)
                        if progress >= 1.0 { success = true }
                    }
                }

                if success && lastExportURL != nil {
                    withAnimation(.spring(duration: 0.6, bounce: 0.4)) {
                        state = .done
                    }
                } else {
                    withAnimation {
                        state = .error(message: "Falha na exportação. Verifique as permissões de Download.")
                    }
                }
            } catch {
                withAnimation {
                    state = .error(message: error.localizedDescription)
                }
            }
        }
    }

    func reset() {
        processor.stopPlayback()
        withAnimation(.easeInOut(duration: 0.5)) {
            state = .idle
            audioFile = nil
            segments = []
            lastExportURL = nil
        }
    }

    func playSegment(id: UUID) {
        guard let file = audioFile,
              let segment = segments.first(where: { $0.id == id }) else { return }
        
        Task {
            await processor.playSegment(
                url: file.url,
                startTime: segment.startTime,
                endTime: segment.endTime
            )
        }
    }

    func openInFinder() {
        guard let url = lastExportURL else { return }
        #if os(macOS)
        NSWorkspace.shared.activateFileViewerSelecting([url])
        #endif
    }

    // MARK: - Private

    private func runDetection(on file: AudioFile) async {
        var detected: [AudioSegment] = []

        if detectSilence {
            let silences = await processor.detectSilence(in: file)
            detected.append(contentsOf: silences)
        }
        if detectNoise {
            let noises = await processor.detectNoise(in: file)
            detected.append(contentsOf: noises)
        }
        if detectFillerWords {
            let fillers = await processor.detectFillerWords(in: file)
            detected.append(contentsOf: fillers)
        }

        detected.sort { $0.startTime < $1.startTime }

        withAnimation(.easeInOut(duration: 0.4)) {
            segments = detected
        }
    }
}
