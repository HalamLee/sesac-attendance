import XCTest
@testable import SesacAttend

final class AttendURLTests: XCTestCase {
    func test_정상_QR은_통과하고_URL을_다시_조립한다() {
        let u = AttendURL(qrString: "https://sesac.seoul.kr/sesac/attendance/attendCertForm.do?crsTocSn=123505")
        XCTAssertEqual(u?.crsTocSn, "123505")
        XCTAssertEqual(u?.url.absoluteString, "https://sesac.seoul.kr/sesac/attendance/attendCertForm.do?crsTocSn=123505")
    }

    func test_앞뒤_공백은_허용() {
        XCTAssertNotNil(AttendURL(qrString: "  https://sesac.seoul.kr/sesac/attendance/attendCertForm.do?crsTocSn=1\n"))
    }

    func test_다른_도메인이나_경로는_거부() {
        let rejected = [
            "https://sesac.seoul.kr.evil.com/sesac/attendance/attendCertForm.do?crsTocSn=1",
            "https://evil.com/sesac/attendance/attendCertForm.do?crsTocSn=1",
            "http://sesac.seoul.kr/sesac/attendance/attendCertForm.do?crsTocSn=1",
            "https://sesac.seoul.kr/sesac/attendance/atndcExec.do?crsTocSn=1",
            "https://sesac.seoul.kr/sesac/attendance/attendCertForm.do",
            "https://sesac.seoul.kr/sesac/attendance/attendCertForm.do?crsTocSn=12a",
            "https://user@sesac.seoul.kr/sesac/attendance/attendCertForm.do?crsTocSn=1",
            "https://sesac.seoul.kr:8443/sesac/attendance/attendCertForm.do?crsTocSn=1",
            "그냥 텍스트",
        ]
        for s in rejected {
            XCTAssertNil(AttendURL(qrString: s), s)
        }
    }

    func test_WebView_이동은_sesac_https만_허용() {
        XCTAssertTrue(AttendURL.allowsMainFrameNavigation(to: URL(string: "https://sesac.seoul.kr/sesac/main/main.do")!))
        XCTAssertFalse(AttendURL.allowsMainFrameNavigation(to: URL(string: "https://example.com")!))
        XCTAssertFalse(AttendURL.allowsMainFrameNavigation(to: URL(string: "http://sesac.seoul.kr/")!))
    }
}
