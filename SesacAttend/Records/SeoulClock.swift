import Foundation

struct ClockTime: Codable, Equatable {
    var hour: Int
    var minute: Int

    var text: String { String(format: "%02d:%02d", hour, minute) }
    var totalMinutes: Int { hour * 60 + minute }
}

/// 날짜 계산은 모두 Asia/Seoul 고정
enum SeoulClock {
    static let timeZone = TimeZone(identifier: "Asia/Seoul")!

    static let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = timeZone
        c.locale = Locale(identifier: "ko_KR")
        return c
    }()

    private static let dayKeyFormatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = calendar
        f.timeZone = timeZone
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static func formatter(_ format: String) -> DateFormatter {
        let f = DateFormatter()
        f.calendar = calendar
        f.timeZone = timeZone
        f.locale = Locale(identifier: "ko_KR")
        f.dateFormat = format
        return f
    }

    /// 12:00 전이면 오전 칸, 이후면 오후 칸
    static func slot(for date: Date) -> Slot {
        calendar.component(.hour, from: date) < 12 ? .morning : .evening
    }

    static func dayKey(for date: Date) -> String { dayKeyFormatter.string(from: date) }

    static func startOfDay(dayKey: String) -> Date? {
        dayKeyFormatter.date(from: dayKey).map { calendar.startOfDay(for: $0) }
    }

    static func date(dayKey: String, time: ClockTime) -> Date? {
        guard let start = startOfDay(dayKey: dayKey) else { return nil }
        return calendar.date(bySettingHour: time.hour, minute: time.minute, second: 0, of: start)
    }

    static func isWeekend(dayKey: String) -> Bool {
        guard let d = startOfDay(dayKey: dayKey) else { return false }
        return calendar.isDateInWeekend(d)
    }

    static func addingDays(_ n: Int, to dayKey: String) -> String? {
        guard let d = startOfDay(dayKey: dayKey), let r = calendar.date(byAdding: .day, value: n, to: d) else { return nil }
        return self.dayKey(for: r)
    }
}
