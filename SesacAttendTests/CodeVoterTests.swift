import XCTest
@testable import SesacAttend

final class CodeVoterTests: XCTestCase {
    func test_같은_값_3회면_확정() {
        var v = CodeVoter()
        XCTAssertNil(v.add("1092"))
        XCTAssertNil(v.add("1092"))
        XCTAssertEqual(v.add("1092"), "1092")
    }

    func test_흔들리면_비율_60퍼센트_미만은_확정하지_않음() {
        var v = CodeVoter()
        // 1092 3회 / 전체 6회 = 50%
        for c in ["1092", "1082", "1092", "1082", "7092", "1092"] { _ = v.add(c) }
        XCTAssertNil(v.confirmed)
    }

    func test_5개_중_3개면_60퍼센트로_확정() {
        var v = CodeVoter()
        for c in ["1092", "1082", "1092", "1082"] { _ = v.add(c) }
        XCTAssertEqual(v.add("1092"), "1092")
    }

    func test_버퍼는_최근_7개만_유지() {
        var v = CodeVoter()
        for _ in 0..<7 { _ = v.add("1111") }
        for _ in 0..<5 { _ = v.add("2222") }
        // 최근 7개: 1111 ×2, 2222 ×5
        XCTAssertEqual(v.confirmed, "2222")
    }

    func test_후보는_많이_나온_순() {
        var v = CodeVoter()
        for c in ["1082", "1092", "1092"] { _ = v.add(c) }
        XCTAssertEqual(v.ranked, ["1092", "1082"])
    }

    func test_reset() {
        var v = CodeVoter()
        for _ in 0..<3 { _ = v.add("1092") }
        v.reset()
        XCTAssertNil(v.confirmed)
        XCTAssertTrue(v.ranked.isEmpty)
    }
}
