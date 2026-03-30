import AppKit

/// Simple utility to provide haptic feedback on macOS trackpads.
enum HapticManager {
    static func play(_ pattern: NSHapticFeedbackManager.FeedbackPattern = .generic) {
        NSHapticFeedbackManager.defaultPerformer.perform(pattern, performanceTime: .now)
    }
}
