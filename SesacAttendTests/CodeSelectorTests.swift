import XCTest
import UIKit
@testable import SesacAttend

final class CodeSelectorTests: XCTestCase {
    private let qr = CGRect(x: 100, y: 300, width: 200, height: 200)

    func test_QR_오른쪽의_가장_큰_4자리를_고른다() {
        let texts = [
            RecognizedText(text: "출석코드", rect: CGRect(x: 380, y: 330, width: 120, height: 30)),
            RecognizedText(text: "1092", rect: CGRect(x: 360, y: 380, width: 160, height: 70)),
            RecognizedText(text: "2026", rect: CGRect(x: 360, y: 470, width: 60, height: 20)),
        ]
        XCTAssertEqual(CodeSelector.select(texts: texts, qrRect: qr), "1092")
    }

    func test_QR_왼쪽이나_위쪽_텍스트는_무시() {
        let texts = [
            RecognizedText(text: "5555", rect: CGRect(x: 10, y: 380, width: 160, height: 90)),  // QR 왼쪽
            RecognizedText(text: "7777", rect: CGRect(x: 360, y: 100, width: 160, height: 90)), // QR 위(차시 영역)
            RecognizedText(text: "1092", rect: CGRect(x: 360, y: 380, width: 160, height: 60)),
        ]
        XCTAssertEqual(CodeSelector.select(texts: texts, qrRect: qr), "1092")
    }

    func test_정확히_4자리_숫자만() {
        let texts = [
            RecognizedText(text: "09:00", rect: CGRect(x: 360, y: 380, width: 160, height: 90)),
            RecognizedText(text: "10925", rect: CGRect(x: 360, y: 380, width: 160, height: 90)),
            RecognizedText(text: "1O92", rect: CGRect(x: 360, y: 380, width: 160, height: 90)),
        ]
        XCTAssertNil(CodeSelector.select(texts: texts, qrRect: qr))
    }

    func test_한_줄에_라벨과_숫자가_같이_있어도_숫자를_찾는다() {
        let texts = [RecognizedText(text: "출석코드 1092", rect: CGRect(x: 360, y: 380, width: 200, height: 60))]
        XCTAssertEqual(CodeSelector.select(texts: texts, qrRect: qr), "1092")
    }

    func test_QR_위치를_모르면_가장_큰_4자리() {
        let texts = [
            RecognizedText(text: "2026", rect: CGRect(x: 0, y: 0, width: 60, height: 20)),
            RecognizedText(text: "1092", rect: CGRect(x: 0, y: 100, width: 160, height: 70)),
        ]
        XCTAssertEqual(CodeSelector.select(texts: texts, qrRect: nil), "1092")
    }

    /// 실제 모니터 사진(tests/fixtures/monitor-1092.png)
    private func readFixture() throws -> StillImageReader.Result {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "monitor-1092", withExtension: "png"))
        let image = try XCTUnwrap(UIImage(contentsOfFile: url.path)?.cgImage)
        return try StillImageReader.read(image)
    }

    func test_실사진에서_출석코드_1092를_읽는다() throws {
        let result = try readFixture()
        XCTAssertEqual(CodeSelector.select(texts: result.texts, qrRect: result.qrRect), "1092")
    }

    func test_실사진에서_출석_URL을_읽는다() throws {
        #if targetEnvironment(simulator)
        throw XCTSkip("시뮬레이터 Vision은 QR을 인식하지 못함 — 실기기 테스트에서 검증")
        #else
        let result = try readFixture()
        XCTAssertEqual(result.qrPayload.flatMap(AttendURL.init(qrString:))?.crsTocSn, "123505")
        #endif
    }
}
