import XCTest
@testable import SesacAttend

final class FillScriptTests: XCTestCase {
    func test_제출_관련_토큰이_스크립트에_없다() {
        let scripts = [
            FillScript.make(code: "1092", memberID: "sesac1234"),
            FillScript.make(code: nil, memberID: "sesac1234"),
            FillScript.make(code: "1092", memberID: nil),
        ]
        for js in scripts {
            for token in FillScript.forbiddenTokens {
                XCTAssertFalse(js.localizedCaseInsensitiveContains(token), "금지 토큰 발견: \(token)")
            }
        }
    }

    func test_금지_토큰_목록() {
        XCTAssertEqual(Set(FillScript.forbiddenTokens),
                       ["click", "submit", "fnAtnd", "atndcExec", "focus", "KeyboardEvent", "XMLHttpRequest", "fetch(", "ajax"])
    }

    func test_값은_JSON으로_이스케이프된다() {
        let js = FillScript.make(code: "1092", memberID: "a\"b'</script>\\")
        XCTAssertTrue(js.contains(#""a\"b'<\/script>\\""#) || js.contains(#""a\"b'</script>\\""#), js)
    }

    func test_두_입력칸_선택자를_정확히_쓴다() {
        let js = FillScript.make(code: "1092", memberID: "x")
        XCTAssertTrue(js.contains("#atndcCertNo"))
        XCTAssertTrue(js.contains("#mbrId"))
    }

    func test_결과_파싱() {
        XCTAssertEqual(FillScript.parseResult(#"{"code":true,"id":false}"#), FillScript.Result(code: true, id: false))
        XCTAssertNil(FillScript.parseResult(nil))
        XCTAssertNil(FillScript.parseResult("깨진값"))
    }
}
