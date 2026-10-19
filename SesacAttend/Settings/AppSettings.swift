import Foundation

/// 알림·마감·수강 기간 설정 (UserDefaults에 JSON으로 저장)
struct AppSettings: Codable, Equatable {
    var morningDeadline = ClockTime(hour: 10, minute: 0)
    var eveningDeadline = ClockTime(hour: 18, minute: 20)
    var morningReminder = ClockTime(hour: 9, minute: 50)
    var eveningReminder = ClockTime(hour: 18, minute: 10)
    var morningReminderOn = true
    var eveningReminderOn = true
    /// "yyyy-MM-dd". nil이면 제한 없음. 기본값은 수강 중인 과정 기간
    var courseStart: String? = "2026-10-14"
    var courseEnd: String? = "2026-12-22"

    func deadline(_ slot: Slot) -> ClockTime { slot == .morning ? morningDeadline : eveningDeadline }
    func reminder(_ slot: Slot) -> ClockTime { slot == .morning ? morningReminder : eveningReminder }
    func reminderOn(_ slot: Slot) -> Bool { slot == .morning ? morningReminderOn : eveningReminderOn }

    func inCourse(dayKey: String) -> Bool {
        if let s = courseStart, dayKey < s { return false }
        if let e = courseEnd, dayKey > e { return false }
        return true
    }

    private static let key = "appSettings"

    static func load(_ defaults: UserDefaults = .standard) -> AppSettings {
        guard let data = defaults.data(forKey: key), let s = try? JSONDecoder().decode(AppSettings.self, from: data) else {
            return AppSettings()
        }
        return s
    }

    func save(_ defaults: UserDefaults = .standard) {
        defaults.set(try? JSONEncoder().encode(self), forKey: Self.key)
    }
}
