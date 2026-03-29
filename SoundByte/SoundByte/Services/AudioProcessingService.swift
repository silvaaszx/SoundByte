import AVFoundation
import Accelerate
import Speech
import SoundAnalysis

/// Real implementation of the audio processing pipeline using AVFoundation.
final class AudioProcessingService: AudioProcessingProtocol, @unchecked Sendable {

    // MARK: - Load

    func loadAudio(url: URL) async throws -> AudioFile {
        let isAccessing = url.startAccessingSecurityScopedResource()
        defer { if isAccessing { url.stopAccessingSecurityScopedResource() } }

        let asset = AVURLAsset(url: url)
        let duration = try await asset.load(.duration)
        let durationSeconds = CMTimeGetSeconds(duration)
        
        // Extract samples for waveform
        let samples = try await extractSamples(from: asset, count: 300)
        
        return AudioFile(
            url: url,
            displayName: url.lastPathComponent,
            duration: durationSeconds,
            samples: samples
        )
    }

    // MARK: - Detection

    func detectSilence(in file: AudioFile) async -> [AudioSegment] {
        // Real silence detection based on amplitude threshold
        // We look at the samples we already extracted as a heuristic, 
        // or we could do a more fine-grained pass.
        // Threshold: -40dB roughly translates to a very low linear amplitude.
        let threshold: Float = 0.05 
        let minSilenceDuration: TimeInterval = 0.5
        
        var silences: [AudioSegment] = []
        var silenceStart: TimeInterval? = nil
        
        let sampleDuration = file.duration / Double(file.samples.count)
        
        for (index, sample) in file.samples.enumerated() {
            let currentTime = Double(index) * sampleDuration
            
            if abs(sample) < threshold {
                if silenceStart == nil {
                    silenceStart = currentTime
                }
            } else {
                if let start = silenceStart {
                    let end = currentTime
                    if (end - start) >= minSilenceDuration {
                        silences.append(AudioSegment(startTime: start, endTime: end, category: .silence))
                    }
                    silenceStart = nil
                }
            }
        }
        
        // Handle end of file
        if let start = silenceStart {
            let end = file.duration
            if (end - start) >= minSilenceDuration {
                silences.append(AudioSegment(startTime: start, endTime: end, category: .silence))
            }
        }
        
        return silences
    }

    func detectFillerWords(in file: AudioFile) async -> [AudioSegment] {
        let isAccessing = file.url.startAccessingSecurityScopedResource()
        defer { if isAccessing { file.url.stopAccessingSecurityScopedResource() } }

        // Request authorization
        let authStatus = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
        
        guard authStatus == .authorized else {
            print("Speech recognition not authorized")
            return []
        }
        
        // Use PT-BR by default, fallback to EN
        let locale = Locale(identifier: "pt-BR")
        guard let recognizer = SFSpeechRecognizer(locale: locale), recognizer.isAvailable else {
            return []
        }
        
        let request = SFSpeechURLRecognitionRequest(url: file.url)
        request.shouldReportPartialResults = false
        
        return await withCheckedContinuation { continuation in
            var isResumed = false
            
            recognizer.recognitionTask(with: request) { result, error in
                if isResumed { return }
                
                if let error = error {
                    print("Speech recognition error: \(error)")
                    isResumed = true
                    continuation.resume(returning: [])
                    return
                }
                
                if let result = result, result.isFinal {
                    let fillers = self.extractFillers(from: result.bestTranscription)
                    isResumed = true
                    continuation.resume(returning: fillers)
                }
            }
        }
    }

    private func extractFillers(from transcription: SFTranscription) -> [AudioSegment] {
        let fillerWords = [
            "hum", "humm", "hmmm", "uhm", "um", "ah", "eh", "er", "uh",
            "tipo", "né", "então", "sabe", "like", "so",
            "hã", "ã", "éé", "éh", "ham", "hamm", "hammm",
            "tipo assim", "né?", "sabe?"
        ]
        
        var segments: [AudioSegment] = []
        
        for transcriptionSegment in transcription.segments {
            let lowercased = transcriptionSegment.substring.lowercased()
                .trimmingCharacters(in: .punctuationCharacters)
            
            if fillerWords.contains(lowercased) {
                segments.append(AudioSegment(
                    startTime: transcriptionSegment.timestamp,
                    endTime: transcriptionSegment.timestamp + transcriptionSegment.duration,
                    category: .fillerWord
                ))
            }
        }
        
        return segments
    }

    func detectNoise(in file: AudioFile) async -> [AudioSegment] {
        let isAccessing = file.url.startAccessingSecurityScopedResource()
        defer { if isAccessing { file.url.stopAccessingSecurityScopedResource() } }

        return await withCheckedContinuation { outerContinuation in
            var isResumed = false
            
            Task.detached {
                do {
                    let analyzer = try SNAudioFileAnalyzer(url: file.url)
                    let request = try SNClassifySoundRequest(classifierIdentifier: .version1)
                    
                    let observer = SoundResultsObserver()
                    try analyzer.add(request, withObserver: observer)
                    
                    analyzer.analyze()
                    
                    if !isResumed {
                        isResumed = true
                        let filtered = observer.segments.filter { _ in true }
                        outerContinuation.resume(returning: filtered)
                    }
                } catch {
                    print("SoundAnalysis error: \(error)")
                    if !isResumed {
                        isResumed = true
                        outerContinuation.resume(returning: [])
                    }
                }
            }
        }
    }

    // Helper class for SoundAnalysis results
    private class SoundResultsObserver: NSObject, SNResultsObserving {
        var segments: [AudioSegment] = []
        
        func request(_ request: SNRequest, didProduce result: SNResult) {
            guard let result = result as? SNClassificationResult else { return }
            
            // Get the best classification
            if let best = result.classifications.first, best.confidence > 0.6 {
                let label = best.identifier
                let timeRange = result.timeRange
                
                // If it's not speech, we mark it as noise
                if label != "speech" && label != "music" {
                    segments.append(AudioSegment(
                        startTime: timeRange.start.seconds,
                        endTime: timeRange.end.seconds,
                        category: .noise
                    ))
                }
            }
        }
        
        func request(_ request: SNRequest, didFailWithError error: Error) {
            print("SoundAnalysis request failed: \(error)")
        }
        
        func requestDidComplete(_ request: SNRequest) {
            // Completed
        }
    }

    // MARK: - Export (The Core Logic)

    func exportCleanAudio(
        from file: AudioFile,
        removing segments: [AudioSegment],
        onProgress: @Sendable (Double) -> Void
    ) async throws -> URL {
        let isAccessing = file.url.startAccessingSecurityScopedResource()
        defer { if isAccessing { file.url.stopAccessingSecurityScopedResource() } }

        let asset = AVURLAsset(url: file.url)
        let composition = AVMutableComposition()
        
        guard let compositionTrack = composition.addMutableTrack(
            withMediaType: .audio,
            preferredTrackID: kCMPersistentTrackID_Invalid
        ) else {
            throw NSError(domain: "SoundByte", code: 1, userInfo: [NSLocalizedDescriptionKey: "Could not create composition track"])
        }
        
        let assetTracks = try await asset.loadTracks(withMediaType: .audio)
        guard let assetTrack = assetTracks.first else {
            throw NSError(domain: "SoundByte", code: 2, userInfo: [NSLocalizedDescriptionKey: "No audio track found in source"])
        }
        
        // Sort segments and find "keep" ranges
        let sortedCuts = segments.filter(\.isMarkedForCut).sorted { $0.startTime < $1.startTime }
        var currentTime: TimeInterval = 0
        let totalDuration = try await asset.load(.duration).seconds
        
        var insertTime = CMTime.zero
        
        for cut in sortedCuts {
            if cut.startTime > currentTime {
                // Segment to keep
                let timeRange = CMTimeRange(
                    start: CMTime(seconds: currentTime, preferredTimescale: 600),
                    duration: CMTime(seconds: cut.startTime - currentTime, preferredTimescale: 600)
                )
                try compositionTrack.insertTimeRange(timeRange, of: assetTrack, at: insertTime)
                insertTime = CMTimeAdd(insertTime, timeRange.duration)
            }
            currentTime = max(currentTime, cut.endTime)
        }
        
        // Last segment
        if currentTime < totalDuration {
            let timeRange = CMTimeRange(
                start: CMTime(seconds: currentTime, preferredTimescale: 600),
                duration: CMTime(seconds: totalDuration - currentTime, preferredTimescale: 600)
            )
            try compositionTrack.insertTimeRange(timeRange, of: assetTrack, at: insertTime)
        }
        
        // Define output URL (Downloads folder is more user-friendly)
        let downloads = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first ?? 
                        FileManager.default.temporaryDirectory
        
        let fileName = "SoundByte_Clean_\(UUID().uuidString.prefix(6)).m4a"
        let outputURL = downloads.appendingPathComponent(fileName)
        
        // Export
        guard let exportSession = AVAssetExportSession(
            asset: composition,
            presetName: AVAssetExportPresetAppleM4A
        ) else {
            throw NSError(domain: "SoundByte", code: 3, userInfo: [NSLocalizedDescriptionKey: "Could not create export session"])
        }
        
        exportSession.outputURL = outputURL
        exportSession.outputFileType = .m4a
        
        await exportSession.export()
        
        if exportSession.status == .completed {
            onProgress(1.0)
            return outputURL
        } else {
            throw exportSession.error ?? NSError(domain: "SoundByte", code: 4, userInfo: [NSLocalizedDescriptionKey: "Export failed"])
        }
    }

    // MARK: - Private Helpers (Waveform Extraction)

    private func extractSamples(from asset: AVAsset, count: Int) async throws -> [Float] {
        let reader = try AVAssetReader(asset: asset)
        let tracks = try await asset.loadTracks(withMediaType: .audio)
        guard let track = tracks.first else { return [] }
        
        let outputSettings: [String: Any] = [
            AVFormatIDKey: kAudioFormatLinearPCM,
            AVLinearPCMBitDepthKey: 32,
            AVLinearPCMIsFloatKey: true,
            AVLinearPCMIsBigEndianKey: false,
            AVLinearPCMIsNonInterleaved: false
        ]
        
        let readerOutput = AVAssetReaderTrackOutput(track: track, outputSettings: outputSettings)
        reader.add(readerOutput)
        reader.startReading()
        
        var samples = [Float]()
        while let buffer = readerOutput.copyNextSampleBuffer() {
            if let blockBuffer = CMSampleBufferGetDataBuffer(buffer) {
                let length = CMBlockBufferGetDataLength(blockBuffer)
                var data = [Float](repeating: 0, count: length / 4)
                CMBlockBufferCopyDataBytes(blockBuffer, atOffset: 0, dataLength: length, destination: &data)
                samples.append(contentsOf: data)
            }
        }
        
        // Downsample to 'count' points using Accelerate (RMS or Max)
        guard !samples.isEmpty else { return [] }
        
        let samplesPerPoint = samples.count / count
        var downsampled = [Float]()
        
        for i in 0..<count {
            let start = i * samplesPerPoint
            let end = min(start + samplesPerPoint, samples.count)
            if start < end {
                var rms: Float = 0
                vDSP_rmsqv(Array(samples[start..<end]), 1, &rms, vDSP_Length(end - start))
                downsampled.append(rms)
            }
        }
        
        // Normalize
        if let maxVal = downsampled.max(), maxVal > 0 {
            downsampled = downsampled.map { $0 / maxVal }
        }
        
        return downsampled
    }

    // MARK: - Playback Preview
    
    private var player: AVAudioPlayer?

    func playSegment(url: URL, startTime: TimeInterval, endTime: TimeInterval) async {
        let isAccessing = url.startAccessingSecurityScopedResource()
        defer { if isAccessing { url.stopAccessingSecurityScopedResource() } }
        
        do {
            // Using contentsOf is more memory efficient than loading into Data
            player = try AVAudioPlayer(contentsOf: url)
            player?.prepareToPlay()
            player?.currentTime = startTime
            player?.play()
            
            // Stop after duration
            let duration = endTime - startTime
            try await Task.sleep(nanoseconds: UInt64(duration * 1_000_000_000))
            player?.stop()
        } catch {
            print("Playback error: \(error)")
        }
    }
}

