import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

/// 디자인 캔버스(Claude Design)의 색 토큰
enum Palette {
    // 밝은 화면
    static let ground = Color(hex: 0xF3F5F4)
    static let ink = Color(hex: 0x121A16)
    static let ink2 = Color(hex: 0x2C3631)
    static let sub = Color(hex: 0x4A5650)
    static let card = Color.white
    static let line = Color(hex: 0xDCE3DF)
    static let soft = Color(hex: 0xE4EBE7)
    static let primary = Color(hex: 0x16683F)
    static let danger = Color(hex: 0xA12A1E)
    static let autoBorder = Color(hex: 0xE07B12)
    static let badgeBG = Color(hex: 0xFFE3C2)
    static let badgeText = Color(hex: 0x7A3D00)

    // 스캐너(어두운 화면)
    static let darkGround = Color(hex: 0x0D1310)
    static let darkText = Color(hex: 0xF2F5F3)
    static let darkSub = Color(hex: 0xA9B5AE)
    static let darkCard = Color(hex: 0x17201C)
    static let darkLine = Color(hex: 0x2B3832)
    static let neon = Color(hex: 0x3DDC97)
    static let okBG = Color(hex: 0x133626)
    static let okLine = Color(hex: 0x2E7A55)
    static let warn = Color(hex: 0xFFB45E)
}

extension AttendStatus {
    var symbol: String {
        switch self {
        case .attended: return "checkmark"
        case .absent: return "xmark"
        case .excluded: return "minus"
        }
    }
    /// 목록에 쓰는 글자 기호
    var mark: String {
        switch self {
        case .attended: return "✓"
        case .absent: return "✕"
        case .excluded: return "—"
        }
    }
    var foreground: Color {
        switch self {
        case .attended: return Color(hex: 0x0F4F2F)
        case .absent: return Color(hex: 0x8A3B00)
        case .excluded: return Palette.sub
        }
    }
    var background: Color {
        switch self {
        case .attended: return Color(hex: 0xDDF0E5)
        case .absent: return Color(hex: 0xFFE6CF)
        case .excluded: return Color(hex: 0xE7EAE8)
        }
    }
}

/// 문장 단위 줄바꿈: 한 문장은 한 덩어리로 두고, 줄이 넘치면 다음 문장을 통째로 아랫줄로 내린다.
/// (문장 하나가 한 줄보다 길 때만 그 문장 안에서 줄바꿈)
struct SentenceText: View {
    let text: String
    var centered = false

    var body: some View {
        SentenceFlow(centered: centered) {
            ForEach(Array(Self.sentences(text).enumerated()), id: \.offset) { _, s in
                Text(s).fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    static func sentences(_ text: String) -> [String] {
        var result: [String] = []
        var current = ""
        let chars = Array(text)
        for (i, ch) in chars.enumerated() {
            current.append(ch)
            let isEnd = ".!?".contains(ch) && (i + 1 == chars.count || chars[i + 1] == " ")
            if isEnd {
                result.append(current.trimmingCharacters(in: .whitespaces))
                current = ""
            }
        }
        let rest = current.trimmingCharacters(in: .whitespaces)
        if !rest.isEmpty { result.append(rest) }
        return result
    }
}

struct SentenceFlow: Layout {
    var centered = false
    var gap: CGFloat = 4
    var lineGap: CGFloat = 2

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(maxWidth: proposal.width ?? .infinity, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let a = arrange(maxWidth: bounds.width, subviews: subviews)
        for (i, frame) in a.frames.enumerated() {
            let shift = centered ? (bounds.width - a.lineWidths[a.lineOf[i]]) / 2 : 0
            subviews[i].place(at: CGPoint(x: bounds.minX + frame.minX + shift, y: bounds.minY + frame.minY),
                              proposal: ProposedViewSize(frame.size))
        }
    }

    private func arrange(maxWidth: CGFloat, subviews: Subviews)
        -> (size: CGSize, frames: [CGRect], lineOf: [Int], lineWidths: [CGFloat]) {
        var frames: [CGRect] = [], lineOf: [Int] = [], lineWidths: [CGFloat] = [0]
        var x: CGFloat = 0, y: CGFloat = 0, lineHeight: CGFloat = 0
        for sv in subviews {
            var size = sv.sizeThatFits(.unspecified)
            if size.width > maxWidth { size = sv.sizeThatFits(ProposedViewSize(width: maxWidth, height: nil)) }
            if x > 0 && x + gap + size.width > maxWidth {
                x = 0; y += lineHeight + lineGap; lineHeight = 0; lineWidths.append(0)
            }
            if x > 0 { x += gap }
            frames.append(CGRect(origin: CGPoint(x: x, y: y), size: size))
            lineOf.append(lineWidths.count - 1)
            x += size.width
            lineHeight = max(lineHeight, size.height)
            lineWidths[lineWidths.count - 1] = x
        }
        let width = maxWidth.isFinite ? maxWidth : (lineWidths.max() ?? 0)
        return (CGSize(width: width, height: y + lineHeight), frames, lineOf, lineWidths)
    }
}

/// 큰 버튼 공통 모양
struct FilledButtonStyle: ButtonStyle {
    var background: Color = Palette.primary
    var foreground: Color = .white
    var height: CGFloat = 58

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 18, weight: .bold))
            .frame(maxWidth: .infinity, minHeight: height)
            .foregroundStyle(foreground)
            .background(background.opacity(configuration.isPressed ? 0.8 : 1), in: RoundedRectangle(cornerRadius: 16))
    }
}

struct OutlineButtonStyle: ButtonStyle {
    var foreground: Color = Palette.darkText
    var border: Color = Palette.darkLine
    var height: CGFloat = 48

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .medium))
            .frame(maxWidth: .infinity, minHeight: height)
            .foregroundStyle(foreground)
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(border))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}
