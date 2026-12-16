import Foundation

enum PlanEngine {
    static func stages(settings: AppSettings) -> [Int] {
        let start = max(1, settings.startAmount), target = max(0, min(settings.targetAmount, start))
        guard start > target else { return [start] }
        var result = [start], current = start
        while current > target {
            current = max(target, current - settings.pace.reduction)
            result.append(current)
        }
        return result
    }
    static func limit(settings: AppSettings, date: Date = Date()) -> Int {
        let stages = stages(settings: settings)
        guard !stages.isEmpty else { return settings.targetAmount }
        if settings.isPaused { return stages[min(settings.phaseIndex, stages.count - 1)] }
        return stages[min(max(0, settings.phaseIndex), stages.count - 1)]
    }
    static func phaseLabel(settings: AppSettings) -> String {
        let stages = stages(settings: settings)
        guard !stages.isEmpty else { return "Einddoel" }
        return settings.phaseIndex >= stages.count - 1 ? "Vasthouden" : "Fase \(settings.phaseIndex + 1) van \(stages.count)"
    }
    static func advanceIfReady(storage: Storage) {
        var settings = storage.data.settings
        guard !settings.isPaused, !settings.heldPhase else { return }
        let stages = stages(settings: settings)
        guard settings.phaseIndex < stages.count - 1 else { return }
        let minimumDays = settings.pace == .rustig ? 14 : (settings.pace == .gemiddeld ? 7 : 5)
        guard Date().timeIntervalSince(settings.phaseStartDate) >= Double(minimumDays) * 86_400 else { return }
        let calendar = Calendar.current
        let phaseStartDay = calendar.startOfDay(for: settings.phaseStartDate)
        let recent = (0..<7).compactMap { offset -> DayRecord? in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: Date()) else { return nil }
            return storage.data.records.first { calendar.isDate($0.date, inSameDayAs: day) && $0.phase == settings.phaseIndex && $0.date >= phaseStartDay }
        }
        if recent.count >= 5 && recent.filter({ $0.total <= $0.limit }).count >= 5 {
            settings.phaseIndex += 1; settings.phaseStartDate = Date()
            storage.data.settings = settings
        }
    }
    private static func awakeWindow(settings: AppSettings, now: Date) -> (start: Date, end: Date)? {
        let calendar = Calendar.current
        let wakeParts = calendar.dateComponents([.hour, .minute], from: settings.wakeTime)
        let sleepParts = calendar.dateComponents([.hour, .minute], from: settings.sleepTime)

        guard let wakeToday = calendar.date(bySettingHour: wakeParts.hour ?? 7,
                                            minute: wakeParts.minute ?? 0,
                                            second: 0, of: now),
              let sleepToday = calendar.date(bySettingHour: sleepParts.hour ?? 23,
                                              minute: sleepParts.minute ?? 0,
                                              second: 0, of: now) else {
            return nil
        }

        // Normale dag: wakker tussen bijvoorbeeld 07:00 en 23:00.
        if sleepToday > wakeToday {
            if now < wakeToday { return (wakeToday, sleepToday) }
            if now < sleepToday { return (now, sleepToday) }
            return nil
        }

        // Nachtdienst/afwijkend ritme: bedtijd valt na middernacht,
        // bijvoorbeeld wakker 07:00 en slapen 01:00.
        let sleepTomorrow = calendar.date(byAdding: .day, value: 1, to: sleepToday) ?? sleepToday
        if now < sleepToday { return (now, sleepToday) }
        if now < wakeToday { return (wakeToday, sleepTomorrow) }
        return (now, sleepTomorrow)
    }

    static func isAwake(settings: AppSettings, now: Date = Date()) -> Bool {
        guard let window = awakeWindow(settings: settings, now: now) else { return false }
        return window.start <= now && now < window.end
    }

    static func canSnooze(settings: AppSettings, nextMoment: Date?, minutes: Int, now: Date = Date()) -> Bool {
        guard let nextMoment, isAwake(settings: settings, now: now), let window = awakeWindow(settings: settings, now: now) else { return false }
        return nextMoment.addingTimeInterval(TimeInterval(minutes * 60)) < window.end
    }

    static func nextMoment(settings: AppSettings, smokesToday: [Smoke], skippedCount: Int = 0, snoozedUntil: Date? = nil, now: Date = Date()) -> Date? {
        futureMoments(settings: settings, smokesToday: smokesToday, skippedCount: skippedCount, snoozedUntil: snoozedUntil, now: now).first
    }

    static func futureMoments(settings: AppSettings, smokesToday: [Smoke], skippedCount: Int = 0, snoozedUntil: Date? = nil, now: Date = Date()) -> [Date] {
        guard !settings.isPaused, let window = awakeWindow(settings: settings, now: now), window.end > window.start else { return [] }
        let count = max(0, limit(settings: settings) - smokesToday.count - skippedCount)
        guard count > 0 else { return [] }
        let spacing = max(15 * 60, window.end.timeIntervalSince(window.start) / Double(count + 1))
        var moments = (1...count).map { window.start.addingTimeInterval(spacing * Double($0)) }
        if let snoozedUntil, let first = moments.first, snoozedUntil > first {
            let delay = snoozedUntil.timeIntervalSince(first)
            moments = moments.map { $0.addingTimeInterval(delay) }
        }
        return moments.filter { $0 > now && $0 < window.end }
    }

}
