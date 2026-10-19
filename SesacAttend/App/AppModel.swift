import Foundation
import SwiftData
import SwiftUI

enum AppTab: Hashable { case scan, records }

/// 앱 전역 상태: 회원ID, 설정, 출결 기록 저장, 알림 재예약
@MainActor
final class AppModel: ObservableObject {
    static let shared = AppModel()

    let container: ModelContainer
    private let ids = IDStore()

    @Published private(set) var memberID: String?
    @Published var onboardingDone: Bool {
        didSet { UserDefaults.standard.set(onboardingDone, forKey: "onboardingDone") }
    }
    @Published var settings: AppSettings {
        didSet { settings.save(); rescheduleNotifications() }
    }
    @Published var tab: AppTab = .scan
    /// 값이 바뀌면 스캐너를 처음 상태로 다시 시작
    @Published var scanSession = UUID()

    private init() {
        do {
            container = try ModelContainer(for: AttendanceRecord.self)
        } catch {
            fatalError("출결 기록 저장소를 열 수 없어요: \(error)")
        }
        memberID = ids.memberID
        onboardingDone = UserDefaults.standard.bool(forKey: "onboardingDone") || ids.memberID != nil
        settings = AppSettings.load()
    }

    private var context: ModelContext { container.mainContext }

    // MARK: 회원ID

    @discardableResult
    func saveMemberID(_ raw: String) -> Bool {
        guard ids.save(raw) else { return false }
        memberID = ids.memberID
        onboardingDone = true
        return true
    }

    func deleteMemberID() {
        ids.delete()
        memberID = nil
        onboardingDone = false
    }

    // MARK: 출결 기록

    func record(for key: SlotKey) -> AttendanceRecord? {
        let k = AttendanceRecord.key(key)
        var d = FetchDescriptor<AttendanceRecord>(predicate: #Predicate { $0.key == k })
        d.fetchLimit = 1
        return try? context.fetch(d).first
    }

    func allStatuses() -> [SlotKey: AttendStatus] {
        let all = (try? context.fetch(FetchDescriptor<AttendanceRecord>())) ?? []
        return Dictionary(all.map { ($0.slotKey, $0.state.status) }, uniquingKeysWith: { a, _ in a })
    }

    /// 사이트가 출석 완료를 알렸을 때 자동으로 출석 기록 (시도 시각 기준 오전/오후 칸)
    func recordAutoAttended(message: String, at date: Date = .now) {
        let key = SlotKey(dayKey: SeoulClock.dayKey(for: date), slot: SeoulClock.slot(for: date))
        save(AttendanceRules.mergeAuto(existing: record(for: key)?.state, message: message, at: date), for: key)
    }

    /// 지금 시각의 칸
    func currentSlotKey(at date: Date = .now) -> SlotKey {
        SlotKey(dayKey: SeoulClock.dayKey(for: date), slot: SeoulClock.slot(for: date))
    }

    /// 사용자가 직접 바꾼 기록. status가 nil이면 '미기록'(기록 삭제)
    func setManual(status: AttendStatus?, memo: String?, for key: SlotKey) {
        if let status {
            let memo = memo?.trimmingCharacters(in: .whitespacesAndNewlines)
            let s = AttendanceRules.manual(existing: record(for: key)?.state, status: status,
                                           memo: memo?.isEmpty == true ? nil : memo, at: .now)
            save(s, for: key)
        } else if let r = record(for: key) {
            context.delete(r)
            commit()
        }
    }

    func setDayExcluded(_ excluded: Bool, dayKey: String, memo: String? = nil) {
        for slot in Slot.allCases {
            let key = SlotKey(dayKey: dayKey, slot: slot)
            if excluded {
                setManual(status: .excluded, memo: memo ?? record(for: key)?.memo, for: key)
            } else if record(for: key)?.state.status == .excluded {
                setManual(status: nil, memo: nil, for: key)
            }
        }
    }

    private func save(_ state: RecordState, for key: SlotKey) {
        if let r = record(for: key) {
            r.state = state
        } else {
            context.insert(AttendanceRecord(slotKey: key, state: state))
        }
        commit()
    }

    private func commit() {
        try? context.save()
        objectWillChange.send()
        rescheduleNotifications()
    }

    // MARK: 알림

    func rescheduleNotifications() {
        NotificationService.shared.reschedule(states: allStatuses(), settings: settings)
    }

    func openScanner() {
        tab = .scan
        scanSession = UUID()
    }
}
