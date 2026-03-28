import Foundation

/// A detected segment within an audio file that may be removed.
struct AudioSegment: Identifiable, Equatable {
    let id: UUID
    let startTime: TimeInterval
    let endTime: TimeInterval
    let category: Category
    var isMarkedForCut: Bool

    var duration: TimeInterval { endTime - startTime }

    enum Category: String, CaseIterable {
        case silence     = "Silêncio"
        case noise       = "Ruído"
        case fillerWord  = "Vício de Linguagem"

        var color: String {
            switch self {
            case .silence:    return "segmentSilence"
            case .noise:      return "segmentNoise"
            case .fillerWord: return "segmentFiller"
            }
        }
    }

    init(
        id: UUID = UUID(),
        startTime: TimeInterval,
        endTime: TimeInterval,
        category: Category,
        isMarkedForCut: Bool = true
    ) {
        self.id = id
        self.startTime = startTime
        self.endTime = endTime
        self.category = category
        self.isMarkedForCut = isMarkedForCut
    }
}
