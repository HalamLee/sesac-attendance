import Foundation

/// 알림·마감·수강 기간 설정 (UserDefaults에 JSON으로 저장)
struct AppSettings: Codable, Equatable {
    var morningDeadline = ClockTime(hour: 9, minute: 15)
    var eveningDeadline = ClockTime(hour: 14, minute: 15)
    var morningReminder = ClockTime(hour: 9, minute: 0)
    var eveningReminder = ClockTime(hour: 14, minute: 0)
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

    /// 2026-12-14 출결 시간 변경(입실 09:00~09:15, 중간 14:00~14:15)을 저장된 설정에 한 번만 덮어쓴다.
    private static let scheduleMigrationKey = "scheduleMigration2026-12-14"

    static func load(_ defaults: UserDefaults = .standard) -> AppSettings {
        var s = defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(AppSettings.self, from: $0) } ?? AppSettings()
        if !defaults.bool(forKey: scheduleMigrationKey) {
            let new = AppSettings()
            s.morningDeadline = new.morningDeadline
            s.morningReminder = new.morningReminder
            s.eveningDeadline = new.eveningDeadline
            s.eveningReminder = new.eveningReminder
            s.save(defaults)
            defaults.set(true, forKey: scheduleMigrationKey)
        }
        return s
    }

    func save(_ defaults: UserDefaults = .standard) {
        defaults.set(try? JSONEncoder().encode(self), forKey: Self.key)
    }
}
