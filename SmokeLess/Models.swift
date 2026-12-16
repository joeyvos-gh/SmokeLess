import Foundation

struct Smoke: Codable, Identifiable {
    var id = UUID()
    var date: Date
}

struct DayRecord: Codable, Identifiable {
    var id: String { Calendar.current.startOfDay(for: date).timeIntervalSince1970.description }
    var date: Date
    var total: Int
    var limit: Int
    var phase: Int
}

enum Pace: String, CaseIterable, Codable, Identifiable, Hashable {
    case rustig = "Rustig"
    case gemiddeld = "Gemiddeld"
    case sneller = "Geleidelijk maar iets sneller"
    var id: String { rawValue }
    var reduction: Int {
        switch self { case .rustig: return 2; case .gemiddeld: return 3; case .sneller: return 4 }
    }
}

struct AppSettings: Codable {
    var startAmount: Int = 20
    var targetAmount: Int = 10
    var wakeTime: Date = Calendar.current.date(from: DateComponents(hour: 7, minute: 0)) ?? Date()
    var sleepTime: Date = Calendar.current.date(from: DateComponents(hour: 23, minute: 0)) ?? Date()
    var pace: Pace = .gemiddeld
    var notificationsEnabled = true
    var soundEnabled = true
    var isPaused = false
    var phaseIndex = 0
    var phaseStartDate = Date()
    var hasCompletedOnboarding = false
    var heldPhase = false
}

struct AppData: Codable {
    var settings = AppSettings()
    var smokes: [Smoke] = []
    var records: [DayRecord] = []
    var skippedMomentDay: Date?
    var skippedMomentsToday = 0
    var snoozedUntil: Date?
}
