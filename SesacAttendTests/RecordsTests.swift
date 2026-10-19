import XCTest
@testable import SesacAttend

final class SeoulClockTests: XCTestCase {
    func test_12시_전은_오전_이후는_오후() {
        XCTAssertEqual(SeoulClock.slot(for: seoul(2026, 10, 19, 11, 59)), .morning)
        XCTAssertEqual(SeoulClock.slot(for: seoul(2026, 10, 19, 12, 0)), .evening)
        XCTAssertEqual(SeoulClock.slot(for: seoul(2026, 10, 19, 0, 5)), .morning)
    }

    func test_dayKey는_서울_날짜() {
        XCTAssertEqual(SeoulClock.dayKey(for: seoul(2026, 10, 19, 23, 59)), "2026-10-19")
        XCTAssertEqual(SeoulClock.dayKey(for: seoul(2026, 10, 20, 0, 0)), "2026-10-20")
    }

    func test_dayKey와_시각으로_Date_만들기() {
        XCTAssertEqual(SeoulClock.date(dayKey: "2026-10-19", time: ClockTime(hour: 9, minute: 0)), seoul(2026, 10, 19, 9, 0))
        XCTAssertNil(SeoulClock.date(dayKey: "잘못된", time: ClockTime(hour: 9, minute: 0)))
    }

    func test_주말_판정() {
        XCTAssertFalse(SeoulClock.isWeekend(dayKey: "2026-10-19")) // 월
        XCTAssertTrue(SeoulClock.isWeekend(dayKey: "2026-10-24"))  // 토
        XCTAssertTrue(SeoulClock.isWeekend(dayKey: "2026-10-25"))  // 일
    }
}

final class AttendResultClassifierTests: XCTestCase {
    func test_분류() {
        XCTAssertEqual(AttendResultClassifier.classify("출석이 완료되었습니다."), .success)
        XCTAssertEqual(AttendResultClassifier.classify("정상 처리되었습니다."), .success)
        XCTAssertEqual(AttendResultClassifier.classify("이미 출석하셨습니다."), .success)
        XCTAssertEqual(AttendResultClassifier.classify("출석인증코드가 일치하지 않습니다."), .failure)
        XCTAssertEqual(AttendResultClassifier.classify("서버 오류가 발생했습니다."), .failure)
        XCTAssertEqual(AttendResultClassifier.classify("출석 처리가 완료되지 않았습니다."), .failure)
        XCTAssertEqual(AttendResultClassifier.classify("알 수 없는 문구"), .unknown)
    }

    func test_제출_전_입력_검증_알림은_기록하지_않음() {
        XCTAssertNil(AttendResultClassifier.classify("출석인증코드를 입력해 주세요."))
        XCTAssertNil(AttendResultClassifier.classify("회원ID를 입력해 주세요."))
    }
}

final class AttendanceRulesTests: XCTestCase {
    private let t1 = seoul(2026, 10, 14, 8, 55)
    private let t2 = seoul(2026, 10, 14, 8, 58)

    func test_자동_기록은_출석() {
        let s = AttendanceRules.mergeAuto(existing: nil, message: "완료", at: t1)
        XCTAssertEqual(s, RecordState(status: .attended, source: .auto, recordedAt: t1, siteMessage: "완료", memo: nil))
    }

    func test_결석으로_표시했어도_사이트가_완료를_알리면_출석() {
        let absent = AttendanceRules.manual(existing: nil, status: .absent, memo: nil, at: t1)
        let ok = AttendanceRules.mergeAuto(existing: absent, message: "완료", at: t2)
        XCTAssertEqual(ok.status, .attended)
        XCTAssertEqual(ok.source, .auto)
        XCTAssertEqual(ok.recordedAt, t2)
    }

    func test_수동_변경은_항상_덮고_메모를_남긴다() {
        let ok = AttendanceRules.mergeAuto(existing: nil, message: "완료", at: t1)
        let m = AttendanceRules.manual(existing: ok, status: .excluded, memo: "휴강", at: t2)
        XCTAssertEqual(m.status, .excluded)
        XCTAssertEqual(m.source, .manual)
        XCTAssertEqual(m.memo, "휴강")
        XCTAssertEqual(m.siteMessage, "완료")
    }

    func test_자동_기록은_메모를_보존() {
        let m = AttendanceRules.manual(existing: nil, status: .absent, memo: "메모", at: t1)
        let a = AttendanceRules.mergeAuto(existing: m, message: "완료", at: t2)
        XCTAssertEqual(a.memo, "메모")
    }
}
