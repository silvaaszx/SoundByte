import Foundation

/// Represents the current state of the audio processing pipeline.
enum ProcessingState: Equatable {
    case idle
    case loading
    case processing
    case ready
    case exporting(progress: Double)
    case done
    case error(message: String)

    var isInteractive: Bool {
        switch self {
        case .ready, .done, .error: return true
        default: return false
        }
    }

    var statusLabel: String {
        switch self {
        case .idle:                     return "Aguardando áudio"
        case .loading:                  return "Carregando..."
        case .processing:               return "Analisando áudio..."
        case .ready:                    return "Pronto para exportar"
        case .exporting(let progress):  return "Exportando \(Int(progress * 100))%"
        case .done:                     return "Exportação concluída ✓"
        case .error(let message):       return "Erro: \(message)"
        }
    }
}
