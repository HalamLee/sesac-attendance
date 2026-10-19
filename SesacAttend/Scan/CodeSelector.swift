import CoreGraphics
import Foundation

/// 인식된 텍스트 한 덩어리와 위치. 좌표계는 호출하는 쪽에서 통일한다(오른쪽이 +x).
struct RecognizedText: Equatable {
    let text: String
    let rect: CGRect
}

/// 인식 결과 목록에서 출석코드(정확히 4자리 숫자)를 고른다.
/// 규칙: QR보다 오른쪽 + QR 세로 범위 안 → 그중 글자가 가장 큰 것.
/// QR 위치를 모르거나 조건에 맞는 게 없으면 전체에서 가장 큰 4자리.
enum CodeSelector {
    static func select(texts: [RecognizedText], qrRect: CGRect?) -> String? {
        let candidates = texts.flatMap(tokens)
        guard !candidates.isEmpty else { return nil }

        if let qr = qrRect {
            let band = qr.insetBy(dx: 0, dy: -qr.height * 0.2)
            let nearQR = candidates.filter { $0.rect.midX > qr.maxX && $0.rect.midY >= band.minY && $0.rect.midY <= band.maxY }
            if let best = largest(nearQR) { return best.text }
        }
        return largest(candidates)?.text
    }

    /// 한 덩어리에 "출석코드 1092"처럼 여러 단어가 있으면 4자리 숫자 단어만 뽑는다.
    private static func tokens(of item: RecognizedText) -> [RecognizedText] {
        item.text
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { $0.range(of: #"^[0-9]{4}$"#, options: .regularExpression) != nil }
            .map { RecognizedText(text: $0, rect: item.rect) }
    }

    private static func largest(_ items: [RecognizedText]) -> RecognizedText? {
        items.max { $0.rect.height < $1.rect.height }
    }
}
