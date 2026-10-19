import XCTest
@testable import SesacAttend

final class ReminderPlannerTests: XCTestCase {
    private let settings = AppSettings()

    func test_14일_중_평일만_하루_2개씩() {
        let plan = ReminderPlanner.plan(now: seoul(2026, 10, 19, 7, 0), settings: settings, states: [:])
        XCTAssertEqual(plan.count, 20) // 10/19~11/1 중 평일 10일
        XCTAssertFalse(plan.contains { $0.id.contains("2026-10-24") || $0.id.contains("2026-10-25") })
        XCTAssertEqual(plan.first?.fireDate, seoul(2026, 10, 19, 9, 50))
        XCTAssertEqual(plan.first?.title, "오전 출석 아직 안 했어요")
        XCTAssertEqual(plan.first?.body, "마감 10:00까지 10분 남았어요.")
        XCTAssertEqual(plan.first?.userInfo, ["dayKey": "2026-10-19", "slot": "morning"])
    }

    func test_이미_지난_시각은_빠진다() {
        let plan = ReminderPlanner.plan(now: seoul(2026, 10, 19, 10, 0), settings: settings, states: [:])
        XCTAssertFalse(plan.contains { $0.id == "remind-2026-10-19-morning" })
        XCTAssertTrue(plan.contains { $0.id == "remind-2026-10-19-evening" })
    }

    func test_출석_결석_제외는_빠지고_미기록만_남는다() {
        let states: [SlotKey: AttendStatus] = [
            SlotKey(dayKey: "2026-10-20", slot: .morning): .attended,
            SlotKey(dayKey: "2026-10-20", slot: .evening): .absent,
            SlotKey(dayKey: "2026-10-21", slot: .morning): .excluded,
        ]
        let ids = Set(ReminderPlanner.plan(now: seoul(2026, 10, 19, 7, 0), settings: settings, states: states).map(\.id))
        XCTAssertFalse(ids.contains("remind-2026-10-20-morning"))
        XCTAssertFalse(ids.contains("remind-2026-10-20-evening"))
        XCTAssertFalse(ids.contains("remind-2026-10-21-morning"))
        XCTAssertTrue(ids.contains("remind-2026-10-21-evening"))
    }

    func test_알림을_끈_칸과_수강기간_밖은_빠진다() {
        var s = AppSettings()
        s.eveningReminderOn = false
        s.courseEnd = "2026-10-21"
        let plan = ReminderPlanner.plan(now: seoul(2026, 10, 19, 7, 0), settings: s, states: [:])
        XCTAssertEqual(plan.map(\.id), ["remind-2026-10-19-morning", "remind-2026-10-20-morning", "remind-2026-10-21-morning"])
    }

    func test_한도를_넘지_않는다() {
        let plan = ReminderPlanner.plan(now: seoul(2026, 10, 19, 7, 0), settings: settings, states: [:], days: 60, limit: 30)
        XCTAssertEqual(plan.count, 30)
    }
}

final class ExpiryTests: XCTestCase {
    private func provisionData(expiration: String) -> Data {
        let plist = """
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
        <plist version="1.0"><dict><key>ExpirationDate</key><date>\(expiration)</date><key>Name</key><string>iOS Team Provisioning Profile</string></dict></plist>
        """
        var data = Data([0x30, 0x82, 0x0F, 0x00, 0xFF, 0x01]) // CMS 서명 앞부분 흉내
        data.append(plist.data(using: .utf8)!)
        data.append(Data([0xA0, 0x82, 0x00]))
        return data
    }

    func test_서명_파일에서_만료일을_읽는다() {
        // 2026-10-22 21:30 KST = 12:30 UTC
        let d = ProvisioningInfo.expirationDate(fromProvisionData: provisionData(expiration: "2026-10-22T12:30:00Z"))
        XCTAssertEqual(d, seoul(2026, 10, 22, 21, 30))
        XCTAssertNil(ProvisioningInfo.expirationDate(fromProvisionData: Data("plist 없음".utf8)))
    }

    func test_D_n은_서울_날짜_기준() {
        let exp = seoul(2026, 10, 22, 21, 30)
        XCTAssertEqual(ExpiryPlanner.daysLeft(expiry: exp, now: seoul(2026, 10, 19, 23, 0)), 3)
        XCTAssertEqual(ExpiryPlanner.daysLeft(expiry: exp, now: seoul(2026, 10, 22, 9, 0)), 0)
    }

    func test_만료_전날_20시와_당일_8시_알림() {
        let exp = seoul(2026, 10, 22, 21, 30)
        let plan = ExpiryPlanner.plan(expiry: exp, now: seoul(2026, 10, 19, 12, 0))
        XCTAssertEqual(plan.map(\.id), ["expiry-before", "expiry-day"])
        XCTAssertEqual(plan.map(\.fireDate), [seoul(2026, 10, 21, 20, 0), seoul(2026, 10, 22, 8, 0)])
        XCTAssertEqual(plan[0].title, "내일 앱 설치가 만료돼요")
        XCTAssertEqual(plan[0].body, "10/22(목) 21:30에 앱이 열리지 않아요. Mac에서 Xcode ▶를 눌러 다시 설치해 주세요.")
        XCTAssertEqual(plan[1].title, "오늘 앱 설치가 만료돼요")
        XCTAssertEqual(plan[1].body, "오늘 21:30 이후엔 기본 카메라로 출석해 주세요. 재설치해도 기록은 남아요.")
    }

    func test_지났거나_만료_후인_알림은_빠진다() {
        let early = seoul(2026, 10, 22, 7, 0) // 당일 08:00보다 먼저 만료
        XCTAssertEqual(ExpiryPlanner.plan(expiry: early, now: seoul(2026, 10, 19, 12, 0)).map(\.id), ["expiry-before"])
        XCTAssertTrue(ExpiryPlanner.plan(expiry: seoul(2026, 10, 22, 21, 30), now: seoul(2026, 10, 22, 9, 0)).isEmpty)
    }
}
