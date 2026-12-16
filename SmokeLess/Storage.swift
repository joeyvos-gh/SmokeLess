import Foundation
import Combine

final class Storage: ObservableObject {
    @Published var data: AppData { didSet { save() } }
    private let key = "smokeless.appdata.v1"
    init() {
        if let raw = UserDefaults.standard.data(forKey: key), let decoded = try? JSONDecoder().decode(AppData.self, from: raw) { data = decoded }
        else { data = AppData() }
    }
    private func save() {
        guard let raw = try? JSONEncoder().encode(data) else { return }
        UserDefaults.standard.set(raw, forKey: key)
    }
    func smokesToday(now: Date = Date()) -> [Smoke] {
        data.smokes.filter { Calendar.current.isDate($0.date, inSameDayAs: now) }.sorted { $0.date < $1.date }
    }
    func todayRecord(now: Date = Date()) -> DayRecord? {
        data.records.first { Calendar.current.isDate($0.date, inSameDayAs: now) }
    }
    func refreshTodayRecord() {
        let now = Date(), count = smokesToday(now: now).count
        let limit = PlanEngine.limit(settings: data.settings, date: now)
        if let index = data.records.firstIndex(where: { Calendar.current.isDate($0.date, inSameDayAs: now) }) {
            data.records[index].total = count; data.records[index].limit = limit; data.records[index].phase = data.settings.phaseIndex
        } else if count > 0 {
            data.records.append(DayRecord(date: Calendar.current.startOfDay(for: now), total: count, limit: limit, phase: data.settings.phaseIndex))
        }
    }
    func skippedCountToday(now: Date = Date()) -> Int {
        guard let day = data.skippedMomentDay, Calendar.current.isDate(day, inSameDayAs: now) else { return 0 }
        return data.skippedMomentsToday
    }
    func skipNextMoment(now: Date = Date()) {
        if let day = data.skippedMomentDay, Calendar.current.isDate(day, inSameDayAs: now) {
            data.skippedMomentsToday += 1
        } else {
            data.skippedMomentDay = Calendar.current.startOfDay(for: now)
            data.skippedMomentsToday = 1
        }
        data.snoozedUntil = nil
    }
    func snoozeNextMoment(minutes: Int, now: Date = Date()) {
        let moments = PlanEngine.futureMoments(settings: data.settings, smokesToday: smokesToday(now: now), skippedCount: skippedCountToday(now: now), snoozedUntil: data.snoozedUntil, now: now)
        guard let next = moments.first else { return }
        data.snoozedUntil = next.addingTimeInterval(TimeInterval(minutes * 60))
    }
    func confirmSmokeFreeDay(now: Date = Date()) {
        guard smokesToday(now: now).isEmpty, todayRecord(now: now) == nil else { return }
        data.records.append(DayRecord(date: Calendar.current.startOfDay(for: now), total: 0, limit: PlanEngine.limit(settings: data.settings, date: now), phase: data.settings.phaseIndex))
    }
    func addSmoke(at date: Date = Date()) {
        data.snoozedUntil = nil
        data.smokes.append(Smoke(date: date)); refreshTodayRecord()
    }
    func undoLastSmoke() {
        guard let last = data.smokes.filter({ Calendar.current.isDateInToday($0.date) }).max(by: { $0.date < $1.date }) else { return }
        data.smokes.removeAll { $0.id == last.id }; data.snoozedUntil = nil
        if smokesToday().isEmpty { data.records.removeAll { Calendar.current.isDate($0.date, inSameDayAs: Date()) } }
        else { refreshTodayRecord() }
    }
    func clearAll() { data = AppData() }
}
