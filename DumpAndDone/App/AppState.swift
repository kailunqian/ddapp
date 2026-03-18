import Foundation

/// Tracks per-day free usage limit.
/// Free plan: 1 processing session per calendar day.
class AppState: ObservableObject {
    private let lastUsedDateKey = "lastUsedDate"

    @Published var showPaywall = false

    var canProcessToday: Bool {
        guard let lastDate = UserDefaults.standard.object(forKey: lastUsedDateKey) as? Date else {
            return true
        }
        return !Calendar.current.isDateInToday(lastDate)
    }

    func recordUsageToday() {
        UserDefaults.standard.set(Date(), forKey: lastUsedDateKey)
    }
}
