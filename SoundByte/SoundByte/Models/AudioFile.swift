import Foundation

/// Represents a loaded audio file with its waveform data.
struct AudioFile: Identifiable, Equatable {
    let id: UUID
    let url: URL
    let displayName: String
    let duration: TimeInterval
    let samples: [Float]       // Normalized waveform samples (0...1)

    init(
        id: UUID = UUID(),
        url: URL,
        displayName: String? = nil,
        duration: TimeInterval,
        samples: [Float]
    ) {
        self.id = id
        self.url = url
        self.displayName = displayName ?? url.lastPathComponent
        self.duration = duration
        self.samples = samples
    }

    /// Returns the fractional X position for a given time.
    func normalizedX(for time: TimeInterval) -> CGFloat {
        guard duration > 0 else { return 0 }
        return CGFloat(time / duration)
    }
}
