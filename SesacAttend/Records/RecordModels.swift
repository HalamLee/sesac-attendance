import Foundation

enum Slot: String, CaseIterable, Codable {
    case morning, evening

    var label: String { self == .morning ? "오전" : "오후" }
}

/// 기록이 없으면 '미기록'이라 상태값에는 넣지 않는다.
/// 기록이 있는 칸(출석·결석·제외)은 마감 전 알림을 보내지 않는다.
enum AttendStatus: String, CaseIterable, Codable {
    case attended, absent, excluded

    var label: String {
        switch self {
        case .attended: return "출석"
        case .absent: return "결석"
        case .excluded: return "제외"
        }
    }
}

enum RecordSource: String, Codable {
    case auto, manual
}

struct SlotKey: Hashable {
    let dayKey: String
    let slot: Slot
}

struct RecordState: Equatable {
    var status: AttendStatus
    var source: RecordSource
    var recordedAt: Date
    var siteMessage: String?
    var memo: String?
}

/// 기록을 합치는 규칙
enum AttendanceRules {
    /// 사이트가 출석 완료를 알렸을 때 자동 기록. 메모는 남긴다.
    static func mergeAuto(existing: RecordState?, message: String, at date: Date) -> RecordState {
        RecordState(status: .attended, source: .auto, recordedAt: date, siteMessage: message, memo: existing?.memo)
    }

    /// 사용자가 직접 바꾼 기록은 항상 덮는다.
    static func manual(existing: RecordState?, status: AttendStatus, memo: String?, at date: Date) -> RecordState {
        var s = existing ?? RecordState(status: status, source: .manual, recordedAt: date, siteMessage: nil, memo: nil)
        s.status = status
        s.source = .manual
        s.recordedAt = date
        s.memo = memo
        return s
    }
}

/// 출석하기를 누른 뒤 사이트가 띄운 문구의 뜻
enum SiteResult: Equatable {
    /// 출석 완료 → 자동으로 출석 기록
    case success
    /// 코드 불일치 등 → 기록하지 않음 (미기록으로 남아 다시 시도)
    case failure
    /// 판단할 수 없음 → 사용자에게 출석이 됐는지 묻는다
    case unknown
}

/// 사이트 alert 문구 → 결과. 제출 전 입력 검증 알림이면 nil(무시).
/// 실제 성공·실패 문구를 확인하면 키워드를 보강한다.
enum AttendResultClassifier {
    static let ignoreKeywords = ["입력해 주세요", "입력해주세요"]
    static let alreadyKeywords = ["이미 출석"]
    static let failureKeywords = ["않", "일치하지", "올바르지", "오류", "실패", "만료", "없습니다", "아닙니다"]
    static let successKeywords = ["완료", "정상", "되었습니다", "됐습니다", "성공"]

    static func classify(_ message: String) -> SiteResult? {
        let m = message.trimmingCharacters(in: .whitespacesAndNewlines)
        if ignoreKeywords.contains(where: m.contains) { return nil }
        if alreadyKeywords.contains(where: m.contains) { return .success }
        if failureKeywords.contains(where: m.contains) { return .failure }
        if successKeywords.contains(where: m.contains) { return .success }
        return .unknown
    }
}
