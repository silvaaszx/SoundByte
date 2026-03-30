import Foundation

/// Contract for audio processing engines.
/// Implementations may use AVFoundation, CoreML, Speech, etc.
protocol AudioProcessingProtocol: Sendable {

    /// Loads an audio file from disk and extracts waveform samples.
    func loadAudio(url: URL) async throws -> AudioFile

    /// Detects silence segments in the given audio.
    func detectSilence(in file: AudioFile) async -> [AudioSegment]

    /// Detects filler-word segments ("né", "tipo", "então", etc.).
    func detectFillerWords(in file: AudioFile) async -> [AudioSegment]

    /// Detects background noise segments.
    func detectNoise(in file: AudioFile) async -> [AudioSegment]

    /// Exports a clean version of the audio, removing the marked segments.
    /// Calls `onProgress` with values in 0...1.
    func exportCleanAudio(
        from file: AudioFile,
        removing segments: [AudioSegment],
        onProgress: @Sendable (Double) -> Void
    ) async throws -> URL

    /// Plays a specific audio segment for preview.
    func playSegment(url: URL, startTime: TimeInterval, endTime: TimeInterval) async
    func stopPlayback()
}
