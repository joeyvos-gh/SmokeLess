
import Foundation
import UserNotifications

final class NotificationManager: NSObject {
    static let shared = NotificationManager()

    private let center = UNUserNotificationCenter.current()

    private override init() {
        super.init()
        center.delegate = self
    }

    func requestPermission(completion: ((Bool) -> Void)? = nil) {
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                completion?(granted)
            }
        }
    }

    func cancelAll() {
        center.removeAllPendingNotificationRequests()
    }

    func schedule(
        settings: AppSettings,
        smokes: [Smoke],
        skippedCount: Int = 0,
        snoozedUntil: Date? = nil,
        sound: Bool
    ) {
        cancelAll()

        guard settings.hasCompletedOnboarding,
              settings.notificationsEnabled,
              !settings.isPaused else {
            return
        }

        let moments = PlanEngine.futureMoments(
            settings: settings,
            smokesToday: smokes,
            skippedCount: skippedCount,
            snoozedUntil: snoozedUntil
        ).prefix(64)

        for (index, date) in moments.enumerated() {
            let content = UNMutableNotificationContent()
            content.title = "SmokeLess"
            content.body = "Je geplande rookmoment is aangebroken. Je hebt vandaag \(smokes.count) van je \(PlanEngine.limit(settings: settings)) sigaretten gebruikt."
            content.sound = sound ? .default : nil

            let components = Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute],
                from: date
            )

            let trigger = UNCalendarNotificationTrigger(
                dateMatching: components,
                repeats: false
            )

            let request = UNNotificationRequest(
                identifier: "smokeless-slot-\(index)",
                content: content,
                trigger: trigger
            )

            center.add(request)
        }
    }
}

extension NotificationManager: UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list, .sound])
    }
}
