import Foundation
import UserNotifications

/// 로컬 알림 예약·처리. 서버 푸시는 쓰지 않는다.
final class NotificationService: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationService()

    static let reminderCategory = "ATTEND_REMINDER"
    static let attendNowAction = "ATTEND_NOW"
    static let alreadyDoneAction = "ALREADY_DONE"

    private let center = UNUserNotificationCenter.current()

    func configure() {
        center.delegate = self
        let now = UNNotificationAction(identifier: Self.attendNowAction, title: "지금 출석", options: [.foreground])
        let done = UNNotificationAction(identifier: Self.alreadyDoneAction, title: "이미 했어요", options: [])
        center.setNotificationCategories([
            UNNotificationCategory(identifier: Self.reminderCategory, actions: [now, done], intentIdentifiers: [])
        ])
    }

    func requestAuthorization() {
        center.requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    /// 마감 전 알림(14일 치) + 설치 만료 알림을 지우고 다시 건다.
    func reschedule(states: [SlotKey: AttendStatus], settings: AppSettings, now: Date = .now) {
        let reminders = ReminderPlanner.plan(now: now, settings: settings, states: states)
        let expiry = ProvisioningInfo.appExpiration.map { ExpiryPlanner.plan(expiry: $0, now: now) } ?? []

        center.getPendingNotificationRequests { [center] pending in
            let ours = pending.map(\.identifier).filter {
                $0.hasPrefix(ReminderPlanner.idPrefix) || $0.hasPrefix(ExpiryPlanner.idPrefix)
            }
            center.removePendingNotificationRequests(withIdentifiers: ours)

            for (plan, isReminder) in reminders.map({ ($0, true) }) + expiry.map({ ($0, false) }) {
                let interval = plan.fireDate.timeIntervalSince(now)
                guard interval > 0 else { continue }
                let content = UNMutableNotificationContent()
                content.title = plan.title
                content.body = plan.body
                content.sound = .default
                content.userInfo = plan.userInfo
                if isReminder { content.categoryIdentifier = Self.reminderCategory }
                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
                center.add(UNNotificationRequest(identifier: plan.id, content: content, trigger: trigger))
            }
        }
    }

    // 앱을 보고 있을 때도 배너로 보여 준다
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let info = response.notification.request.content.userInfo
        let action = response.actionIdentifier
        let isReminder = response.notification.request.identifier.hasPrefix(ReminderPlanner.idPrefix)
        Task { @MainActor in
            let model = AppModel.shared
            if action == Self.alreadyDoneAction,
               let day = info["dayKey"] as? String, let slot = (info["slot"] as? String).flatMap(Slot.init(rawValue:)) {
                model.setManual(status: .attended, memo: "알림에서 '이미 했어요'로 기록", for: SlotKey(dayKey: day, slot: slot))
            } else if isReminder {
                model.openScanner()
            }
            completionHandler()
        }
    }
}
