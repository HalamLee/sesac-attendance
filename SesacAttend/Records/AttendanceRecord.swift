import Foundation
import SwiftData

/// 기기 안 개인 출결 기록 (하루 오전/오후 칸 하나당 한 줄). 기록이 없으면 '미기록'.
@Model
final class AttendanceRecord {
    @Attribute(.unique) var key: String
    var dayKey: String
    var slotRaw: String
    var statusRaw: String
    var sourceRaw: String
    var recordedAt: Date
    var siteMessage: String?
    var memo: String?

    init(slotKey: SlotKey, state: RecordState) {
        key = Self.key(slotKey)
        dayKey = slotKey.dayKey
        slotRaw = slotKey.slot.rawValue
        statusRaw = state.status.rawValue
        sourceRaw = state.source.rawValue
        recordedAt = state.recordedAt
        siteMessage = state.siteMessage
        memo = state.memo
    }

    static func key(_ k: SlotKey) -> String { "\(k.dayKey)-\(k.slot.rawValue)" }

    var slotKey: SlotKey { SlotKey(dayKey: dayKey, slot: Slot(rawValue: slotRaw) ?? .morning) }

    var state: RecordState {
        get {
            RecordState(status: AttendStatus(rawValue: statusRaw) ?? .absent,
                        source: RecordSource(rawValue: sourceRaw) ?? .manual,
                        recordedAt: recordedAt, siteMessage: siteMessage, memo: memo)
        }
        set {
            statusRaw = newValue.status.rawValue
            sourceRaw = newValue.source.rawValue
            recordedAt = newValue.recordedAt
            siteMessage = newValue.siteMessage
            memo = newValue.memo
        }
    }
}
