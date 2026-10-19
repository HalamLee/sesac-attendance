import Foundation

struct PlannedNotification: Equatable {
    let id: String
    let fireDate: Date
    let title: String
    let body: String
    var userInfo: [String: String] = [:]
}

/// 마감 전 알림 예약 목록을 만든다 (순수 로직).
/// 평일·수강 기간 안·알림 켜짐·아직 기록이 없는 칸만, 지금 이후 시각만.
enum ReminderPlanner {
    static let idPrefix = "remind-"

    static func plan(now: Date, settings: AppSettings, states: [SlotKey: AttendStatus],
                     days: Int = 14, limit: Int = 60) -> [PlannedNotification] {
        let today = SeoulClock.dayKey(for: now)
        var result: [PlannedNotification] = []
        for offset in 0..<days {
            guard let day = SeoulClock.addingDays(offset, to: today) else { continue }
            guard !SeoulClock.isWeekend(dayKey: day), settings.inCourse(dayKey: day) else { continue }
            for slot in Slot.allCases where settings.reminderOn(slot) {
                if states[SlotKey(dayKey: day, slot: slot)] != nil { continue }
                let remind = settings.reminder(slot), deadline = settings.deadline(slot)
                guard let fire = SeoulClock.date(dayKey: day, time: remind), fire > now else { continue }
                let minutes = deadline.totalMinutes - remind.totalMinutes
                let body = minutes > 0 ? "마감 \(deadline.text)까지 \(minutes)분 남았어요." : "마감 시간이에요."
                result.append(PlannedNotification(
                    id: "\(idPrefix)\(day)-\(slot.rawValue)", fireDate: fire,
                    title: "\(slot.label) 출석 아직 안 했어요", body: body,
                    userInfo: ["dayKey": day, "slot": slot.rawValue]))
                if result.count >= limit { return result }
            }
        }
        return result
    }
}

/// 설치(무료 서명) 만료 알림: 전날 20:00, 당일 08:00
enum ExpiryPlanner {
    static let idPrefix = "expiry-"

    static func daysLeft(expiry: Date, now: Date) -> Int {
        let cal = SeoulClock.calendar
        return cal.dateComponents([.day], from: cal.startOfDay(for: now), to: cal.startOfDay(for: expiry)).day ?? 0
    }

    static func plan(expiry: Date, now: Date) -> [PlannedNotification] {
        let expiryDay = SeoulClock.dayKey(for: expiry)
        let time = SeoulClock.formatter("HH:mm").string(from: expiry)
        let dateText = SeoulClock.formatter("M/d(E)").string(from: expiry)
        var result: [PlannedNotification] = []

        if let prevDay = SeoulClock.addingDays(-1, to: expiryDay),
           let fire = SeoulClock.date(dayKey: prevDay, time: ClockTime(hour: 20, minute: 0)), fire > now, fire < expiry {
            result.append(PlannedNotification(
                id: "\(idPrefix)before", fireDate: fire, title: "내일 앱 설치가 만료돼요",
                body: "\(dateText) \(time)에 앱이 열리지 않아요. Mac에서 Xcode ▶를 눌러 다시 설치해 주세요."))
        }
        if let fire = SeoulClock.date(dayKey: expiryDay, time: ClockTime(hour: 8, minute: 0)), fire > now, fire < expiry {
            result.append(PlannedNotification(
                id: "\(idPrefix)day", fireDate: fire, title: "오늘 앱 설치가 만료돼요",
                body: "오늘 \(time) 이후엔 기본 카메라로 출석해 주세요. 재설치해도 기록은 남아요."))
        }
        return result
    }
}

/// 앱에 들어 있는 서명 파일(embedded.mobileprovision)에서 만료일을 읽는다.
enum ProvisioningInfo {
    static func expirationDate(fromProvisionData data: Data) -> Date? {
        guard let start = data.range(of: Data("<?xml".utf8)),
              let end = data.range(of: Data("</plist>".utf8), in: start.lowerBound..<data.endIndex)
        else { return nil }
        let plistData = data.subdata(in: start.lowerBound..<end.upperBound)
        let plist = try? PropertyListSerialization.propertyList(from: plistData, format: nil) as? [String: Any]
        return plist?["ExpirationDate"] as? Date
    }

    /// 서명 파일이 없으면 nil (시뮬레이터 DEBUG에서는 화면 확인용으로 7일 뒤 샘플 값)
    static var appExpiration: Date? {
        guard let url = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
              let data = try? Data(contentsOf: url) else {
            #if DEBUG && targetEnvironment(simulator)
            return simulatorSampleExpiration
            #else
            return nil
            #endif
        }
        return expirationDate(fromProvisionData: data)
    }

    #if DEBUG && targetEnvironment(simulator)
    private static let simulatorSampleExpiration = Date.now.addingTimeInterval(7 * 24 * 3600)
    #endif
}
