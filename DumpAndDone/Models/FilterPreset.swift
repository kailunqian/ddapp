import Foundation

enum FilterPreset: String, CaseIterable, Identifiable {
    case fuji   = "Fuji"
    case kodak  = "Kodak"
    case bw     = "B&W"
    case warm   = "Warm"
    case cool   = "Cool"

    var id: String { rawValue }

    /// Whether this filter is available on the free plan
    var isFree: Bool {
        switch self {
        case .fuji, .bw: return true
        default: return false
        }
    }

    /// Emoji or short icon character used in the carousel
    var icon: String {
        switch self {
        case .fuji:  return "🎞"
        case .kodak: return "🟡"
        case .bw:    return "⬛"
        case .warm:  return "🌅"
        case .cool:  return "🧊"
        }
    }
}
