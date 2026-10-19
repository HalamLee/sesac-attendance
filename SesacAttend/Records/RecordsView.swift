import SwiftData
import SwiftUI

struct EditTarget: Identifiable {
    let key: SlotKey
    var id: String { AttendanceRecord.key(key) }
}

/// S4 · 출결 기록
struct RecordsView: View {
    @EnvironmentObject private var model: AppModel
    @Query private var records: [AttendanceRecord]
    @State private var editing: EditTarget?
    @State private var addingHoliday = false

    private var byKey: [SlotKey: AttendanceRecord] {
        Dictionary(records.map { ($0.slotKey, $0) }, uniquingKeysWith: { a, _ in a })
    }

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: .now, by: 60)) { ctx in
                let now = ctx.date
                let today = SeoulClock.dayKey(for: now)
                let map = byKey
                List {
                    Section {
                        todayCard(today: today, now: now, map: map)
                            .listRowInsets(EdgeInsets())
                            .listRowBackground(Color.clear)
                    } header: {
                        // 칸 안에 두면 모서리 둥글게 자르기에 배지 끝이 잘려서 머리말에 둔다
                        expiryBadge(now: now)
                            .textCase(nil)
                            // 카드 왼쪽 끝에 맞추려고 머리말 기본 여백을 없앤다
                            .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 8, trailing: 0))
                    }
                    Section {
                        ForEach(pastDays(today: today, map: map), id: \.self) { day in
                            dayRow(day, map: map)
                        }
                    } header: {
                        HStack {
                            Text(SeoulClock.formatter("M월").string(from: now)).font(.system(size: 17, weight: .bold))
                            Spacer()
                            Text(monthSummary(now: now, map: map)).font(.system(size: 13))
                        }
                        .foregroundStyle(Palette.ink)
                        .textCase(nil)
                    } footer: {
                        SentenceText(text: "칸을 누르면 수정해요. 줄을 길게 누르면 하루 전체를 제외해요.")
                            .font(.system(size: 12))
                    }
                    let upcoming = upcomingExcluded(today: today, map: map)
                    if !upcoming.isEmpty {
                        Section("예정된 쉬는 날") {
                            ForEach(upcoming, id: \.self) { day in dayRow(day, map: map) }
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
            }
            .background(Palette.ground)
            .navigationTitle("출결 기록")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { addingHoliday = true } label: { Label("쉬는 날 추가", systemImage: "calendar.badge.minus") }
                }
            }
            .sheet(item: $editing) { t in RecordEditView(key: t.key).presentationDetents([.large]) }
            .sheet(isPresented: $addingHoliday) { HolidaySheet().presentationDetents([.medium, .large]) }
        }
    }

    // MARK: 조각

    /// 설치(무료 서명) 만료 배지: 하루 전부터 진한 주황, 당일은 빨강
    @ViewBuilder
    private func expiryBadge(now: Date) -> some View {
        if let exp = ProvisioningInfo.appExpiration {
            let d = ExpiryPlanner.daysLeft(expiry: exp, now: now)
            Text("설치 만료 D-\(max(d, 0)) · \(SeoulClock.formatter("M/d(E) HH:mm").string(from: exp))")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(d <= 0 ? .white : Palette.badgeText)
                .padding(.horizontal, 12).padding(.vertical, 6)
                .background(d <= 0 ? Palette.danger : (d <= 1 ? Color(hex: 0xFFC48A) : Palette.badgeBG), in: Capsule())
                .fixedSize()
        }
    }

    private func todayCard(today: String, now: Date, map: [SlotKey: AttendanceRecord]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("오늘 · \(dayLabel(today, format: "M/d(E)"))").font(.system(size: 14, weight: .semibold)).foregroundStyle(Palette.sub)
            HStack(spacing: 10) {
                ForEach(Slot.allCases, id: \.self) { slot in
                    let key = SlotKey(dayKey: today, slot: slot)
                    Button { editing = EditTarget(key: key) } label: {
                        todaySlot(slot, record: map[key], now: now)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(18)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Palette.line))
    }

    private func todaySlot(_ slot: Slot, record: AttendanceRecord?, now: Date) -> some View {
        let s = record?.state
        return VStack(alignment: .leading, spacing: 6) {
            Text("\(slot.label) · 마감 \(model.settings.deadline(slot).text)").font(.system(size: 13)).foregroundStyle(Palette.ink2)
            HStack(spacing: 6) {
                Image(systemName: s?.status.symbol ?? "circle").font(.system(size: 16, weight: .bold))
                Text(s?.status.label ?? "미기록").font(.system(size: 20, weight: .bold))
            }
            .foregroundStyle(s?.status.foreground ?? Palette.ink2)
            Text(slotCaption(slot, state: s)).font(.system(size: 13)).foregroundStyle(Palette.ink2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(s?.status.background ?? Palette.card, in: RoundedRectangle(cornerRadius: 14))
        .overlay {
            if s == nil {
                RoundedRectangle(cornerRadius: 14).stroke(Color(hex: 0x9AA6A0), style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
            }
        }
    }

    private func slotCaption(_ slot: Slot, state: RecordState?) -> String {
        guard let s = state else {
            return model.settings.reminderOn(slot) ? "\(model.settings.reminder(slot).text)에 알려 드릴게요" : "알림 꺼짐"
        }
        let time = SeoulClock.formatter("HH:mm").string(from: s.recordedAt)
        return "\(time) · \(s.source == .auto ? "자동 기록" : "수동")"
    }

    private func dayRow(_ day: String, map: [SlotKey: AttendanceRecord]) -> some View {
        let m = map[SlotKey(dayKey: day, slot: .morning)]?.state
        let e = map[SlotKey(dayKey: day, slot: .evening)]?.state
        let wholeDayExcluded = m?.status == .excluded && e?.status == .excluded
        return HStack(spacing: 8) {
            Text(dayLabel(day, format: "M/d E")).font(.system(size: 15, weight: .semibold)).frame(width: 76, alignment: .leading)
            if wholeDayExcluded {
                Text("— 제외\(m?.memo.map { " · \($0)" } ?? "")").font(.system(size: 14)).foregroundStyle(Palette.sub)
                Spacer()
            } else {
                ForEach(Slot.allCases, id: \.self) { slot in
                    let state = slot == .morning ? m : e
                    Button { editing = EditTarget(key: SlotKey(dayKey: day, slot: slot)) } label: {
                        slotCell(state).frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel("\(day) \(slot.label) \(state?.status.label ?? "미기록")")
                }
            }
        }
        .frame(minHeight: 44)
        .contextMenu {
            if wholeDayExcluded {
                Button("제외 해제") { model.setDayExcluded(false, dayKey: day) }
            } else {
                Button("하루 전체 제외") { model.setDayExcluded(true, dayKey: day) }
            }
        }
    }

    @ViewBuilder
    private func slotCell(_ s: RecordState?) -> some View {
        if let s {
            switch s.status {
            case .attended:
                HStack(spacing: 4) {
                    Text("✓ \(SeoulClock.formatter("HH:mm").string(from: s.recordedAt))").font(.system(size: 14, weight: .semibold))
                    if s.source == .manual { Text("수동").font(.system(size: 12)).foregroundStyle(Palette.sub) }
                }
                .foregroundStyle(s.status.foreground)
            default:
                Text("\(s.status.mark) \(s.status.label)")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(s.status.foreground)
                    .padding(.horizontal, 8).padding(.vertical, 5)
                    .background(s.status.background, in: RoundedRectangle(cornerRadius: 8))
            }
        } else {
            Text("○ 미기록")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Palette.ink2)
                .padding(.horizontal, 8).padding(.vertical, 4)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(hex: 0x6B746F), style: StrokeStyle(lineWidth: 1.5, dash: [4, 3])))
        }
    }

    // MARK: 데이터

    private func dayLabel(_ day: String, format: String) -> String {
        SeoulClock.startOfDay(dayKey: day).map { SeoulClock.formatter(format).string(from: $0) } ?? day
    }

    /// 미기록을 세기 시작하는 날: 수강 시작일, 없으면 첫 기록이 생긴 날
    private func trackingStart(today: String, map: [SlotKey: AttendanceRecord]) -> String {
        model.settings.courseStart ?? map.keys.map(\.dayKey).min() ?? today
    }

    /// 출결을 챙겨야 하는 날인지 (평일 · 수강 기간 안 · 기록 시작 이후)
    private func isTrackedDay(_ day: String, start: String) -> Bool {
        day >= start && !SeoulClock.isWeekend(dayKey: day) && model.settings.inCourse(dayKey: day)
    }

    /// 어제부터 거꾸로 최대 60일. 챙겨야 하는 날이거나 기록이 있는 날.
    private func pastDays(today: String, map: [SlotKey: AttendanceRecord]) -> [String] {
        let recordedDays = Set(map.keys.map(\.dayKey))
        let start = trackingStart(today: today, map: map)
        return (1...60).compactMap { SeoulClock.addingDays(-$0, to: today) }.filter { day in
            recordedDays.contains(day) || isTrackedDay(day, start: start)
        }
    }

    private func upcomingExcluded(today: String, map: [SlotKey: AttendanceRecord]) -> [String] {
        Set(map.filter { $0.key.dayKey > today && $0.value.state.status == .excluded }.map(\.key.dayKey)).sorted()
    }

    private func monthSummary(now: Date, map: [SlotKey: AttendanceRecord]) -> String {
        let cal = SeoulClock.calendar
        guard let monthStart = cal.date(from: cal.dateComponents([.year, .month], from: now)) else { return "" }
        var counts: [AttendStatus: Int] = [:]
        var missing = 0
        var day = SeoulClock.dayKey(for: monthStart)
        let today = SeoulClock.dayKey(for: now)
        let start = trackingStart(today: today, map: map)
        while day <= today {
            for slot in Slot.allCases {
                if let s = map[SlotKey(dayKey: day, slot: slot)]?.state {
                    counts[s.status, default: 0] += 1
                } else if isTrackedDay(day, start: start),
                          let deadline = SeoulClock.date(dayKey: day, time: model.settings.deadline(slot)), deadline < now {
                    missing += 1
                }
            }
            guard let next = SeoulClock.addingDays(1, to: day) else { break }
            day = next
        }
        var parts = ["출석 \(counts[.attended] ?? 0)"]
        if let n = counts[.absent] { parts.append("결석 \(n)") }
        if missing > 0 { parts.append("미기록 \(missing)") }
        if let n = counts[.excluded] { parts.append("제외 \(n)칸") }
        return parts.joined(separator: " · ")
    }
}

/// 앞으로 쉬는 날(휴강·공휴일) 지정
struct HolidaySheet: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var date = Date.now
    @State private var memo = ""

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("날짜", selection: $date, displayedComponents: .date)
                    .environment(\.timeZone, SeoulClock.timeZone)
                TextField("메모 (예: 한글날)", text: $memo)
                SentenceText(text: "이날은 오전·오후 모두 '제외'로 표시하고 알림을 보내지 않아요.")
                    .font(.system(size: 13)).foregroundStyle(Palette.sub)
            }
            .navigationTitle("쉬는 날 추가")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("취소") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("저장") {
                        model.setDayExcluded(true, dayKey: SeoulClock.dayKey(for: date), memo: memo.isEmpty ? nil : memo)
                        dismiss()
                    }
                }
            }
        }
    }
}
