import XCTest

/// 시뮬레이터에서 주요 화면을 차례로 눌러 보고 스크린샷을 남긴다.
/// 출석 페이지는 실제 사이트를 열지만 '출석하기'는 절대 누르지 않는다.
final class FlowUITests: XCTestCase {
    private let app = XCUIApplication()
    private let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    override func setUp() {
        continueAfterFailure = false
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    private func allowSystemAlerts() {
        for label in ["Allow", "허용", "OK", "확인"] {
            let b = springboard.buttons[label]
            if b.waitForExistence(timeout: 2) { b.tap() }
        }
    }

    func test_주요_흐름() {
        app.launch()

        // S0 아이디 등록
        XCTAssertTrue(app.staticTexts["회원 아이디"].waitForExistence(timeout: 5))
        shot("01-onboarding")
        let field = app.textFields.firstMatch
        field.tap()
        field.typeText("sesac1234")
        app.buttons["저장하고 시작하기"].tap()
        allowSystemAlerts()

        // S1 스캐너 (시뮬레이터는 카메라 인식 불가 → 샘플 값 버튼)
        let sample = app.buttons["샘플 값으로 열기 (시뮬레이터)"]
        XCTAssertTrue(sample.waitForExistence(timeout: 5))
        shot("02-scanner")
        sample.tap()

        // S2 실제 출석 페이지에 값이 채워졌는지
        let codeField = app.webViews.textFields.element(boundBy: 0)
        XCTAssertTrue(codeField.waitForExistence(timeout: 20))
        let filled = NSPredicate(format: "value == '1092'")
        expectation(for: filled, evaluatedWith: codeField)
        waitForExpectations(timeout: 10)
        XCTAssertEqual(app.webViews.textFields.element(boundBy: 1).value as? String, "sesac1234")
        shot("03-attend-filled")

        // 코드 수정 대화상자
        app.buttons["코드 수정"].tap()
        XCTAssertTrue(app.alerts["출석코드 수정"].waitForExistence(timeout: 3))
        shot("04-code-edit")
        app.alerts.buttons["취소"].tap()

        app.buttons["닫기"].tap()

        // S4 출결 기록
        app.tabBars.buttons["출결 기록"].tap()
        XCTAssertTrue(app.navigationBars["출결 기록"].waitForExistence(timeout: 5))
        shot("05-records")

        // 오늘 오전 칸 → 수정 시트
        app.buttons.matching(NSPredicate(format: "label CONTAINS '오전 · 마감'")).firstMatch.tap()
        XCTAssertTrue(app.staticTexts["기록 수정"].waitForExistence(timeout: 3))
        app.buttons["✓ 출석"].tap()
        sleep(1)
        shot("06-record-edit")
        app.buttons["저장"].tap()
        shot("07-records-after-edit")

        // 쉬는 날 추가 시트
        app.buttons["쉬는 날 추가"].tap()
        XCTAssertTrue(app.navigationBars["쉬는 날 추가"].waitForExistence(timeout: 3))
        shot("08-holiday")
        app.buttons["취소"].tap()

        // S3 설정
        app.tabBars.buttons["스캔"].tap()
        app.buttons["설정"].tap()
        XCTAssertTrue(app.navigationBars["설정"].waitForExistence(timeout: 3))
        shot("09-settings")
        app.swipeUp()
        shot("10-settings-bottom")
    }
}
