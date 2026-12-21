import XCTest
@testable import SesacAttend

final class AppSettingsMigrationTests: XCTestCase {
    private var defaults: UserDefaults!
    private let suite = "AppSettingsMigrationTests"

    override func setUp() {
        defaults = UserDefaults(suiteName: suite)
        defaults.removePersistentDomain(forName: suite)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suite)
    }

    private func saveOldSettings() {
        var old = AppSettings()
        old.morningDeadline = ClockTime(hour: 10, minute: 0)
        old.morningReminder = ClockTime(hour: 9, minute: 50)
        old.eveningDeadline = ClockTime(hour: 18, minute: 20)
        old.eveningReminder = ClockTime(hour: 17, minute: 50)
        old.eveningReminderOn = false
        old.courseStart = "2026-11-01"
        old.courseEnd = "2026-12-22"
        old.save(defaults)
    }

    func test_저장된_옛_시간은_새_시간으로_덮어쓰고_나머지는_유지() {
        saveOldSettings()
        let s = AppSettings.load(defaults)
        XCTAssertEqual(s.morningDeadline, ClockTime(hour: 9, minute: 15))
        XCTAssertEqual(s.morningReminder, ClockTime(hour: 9, minute: 0))
        XCTAssertEqual(s.eveningDeadline, ClockTime(hour: 14, minute: 15))
        XCTAssertEqual(s.eveningReminder, ClockTime(hour: 14, minute: 0))
        XCTAssertFalse(s.eveningReminderOn)
        XCTAssertEqual(s.courseStart, "2026-11-01")
    }

    func test_수강_종료일은_2027_03_05로_덮어쓴다() {
        saveOldSettings()
        XCTAssertEqual(AppSettings.load(defaults).courseEnd, "2027-03-05")
        XCTAssertEqual(AppSettings().courseEnd, "2027-03-05")
    }

    func test_종료일_변경은_한_번만_덮어쓰고_이후_수정은_유지() {
        saveOldSettings()
        var s = AppSettings.load(defaults)
        s.courseEnd = "2027-04-01"
        s.save(defaults)
        XCTAssertEqual(AppSettings.load(defaults).courseEnd, "2027-04-01")
    }

    func test_한_번만_적용되고_이후_설정_변경은_유지() {
        saveOldSettings()
        var s = AppSettings.load(defaults)
        s.morningDeadline = ClockTime(hour: 9, minute: 30)
        s.save(defaults)
        XCTAssertEqual(AppSettings.load(defaults).morningDeadline, ClockTime(hour: 9, minute: 30))
    }

    func test_저장값이_없으면_기본값() {
        XCTAssertEqual(AppSettings.load(defaults), AppSettings())
    }
}
