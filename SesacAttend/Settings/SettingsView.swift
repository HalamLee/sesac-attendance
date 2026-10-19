import SwiftUI

/// S3 · 설정
struct SettingsView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var editingID = false
    @State private var idDraft = ""
    @State private var confirmDelete = false

    var body: some View {
        NavigationStack {
            Form {
                Section("회원 아이디") {
                    HStack {
                        Text(model.memberID ?? "미등록").font(.system(size: 17, weight: .semibold))
                        Spacer()
                        Button(model.memberID == nil ? "등록" : "수정") {
                            idDraft = model.memberID ?? ""
                            editingID = true
                        }
                    }
                    if model.memberID != nil {
                        Button("아이디 삭제", role: .destructive) { confirmDelete = true }
                    }
                }

                Section {
                    reminderRow(.morning, on: $model.settings.morningReminderOn, time: $model.settings.morningReminder)
                    reminderRow(.evening, on: $model.settings.eveningReminderOn, time: $model.settings.eveningReminder)
                } header: {
                    Text("출석 알림 · 기록이 없을 때만 울려요")
                }

                Section("출석 마감") {
                    DatePicker("오전 마감", selection: clock($model.settings.morningDeadline), displayedComponents: .hourAndMinute)
                    DatePicker("오후 마감", selection: clock($model.settings.eveningDeadline), displayedComponents: .hourAndMinute)
                }
                .environment(\.timeZone, SeoulClock.timeZone)

                Section {
                    courseRow("시작일", value: $model.settings.courseStart)
                    courseRow("종료일", value: $model.settings.courseEnd)
                } header: {
                    Text("수강 기간 · 이 기간의 평일에만 알림")
                }

                Section("앱 설치") {
                    if let exp = ProvisioningInfo.appExpiration {
                        HStack {
                            Text("만료 \(SeoulClock.formatter("M/d(E) HH:mm").string(from: exp))").font(.system(size: 16, weight: .semibold))
                            Spacer()
                            Text("D-\(max(ExpiryPlanner.daysLeft(expiry: exp, now: .now), 0))")
                                .font(.system(size: 13, weight: .bold)).foregroundStyle(Palette.badgeText)
                                .padding(.horizontal, 10).padding(.vertical, 4)
                                .background(Palette.badgeBG, in: Capsule())
                        }
                    } else {
                        Text("서명 정보를 읽을 수 없어요 (시뮬레이터 등)").foregroundStyle(Palette.sub)
                    }
                    SentenceText(text: "만료 전날 20:00, 당일 08:00에 알려 드려요. Mac에서 Xcode ▶를 한 번 누르면 7일 연장되고, 기록은 그대로 남아요.")
                        .font(.system(size: 13)).foregroundStyle(Palette.sub)
                }

                Section {
                    SentenceText(text: "이 앱은 출석하기를 대신 누르지 않고, 새싹 서버에 따로 요청을 보내지 않아요. 기록은 이 iPhone에만 저장돼요.")
                        .font(.system(size: 13)).foregroundStyle(Palette.ink2)
                }
            }
            .navigationTitle("설정")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("완료") { dismiss() } } }
            .alert("회원 아이디", isPresented: $editingID) {
                TextField("예: sesac1234", text: $idDraft)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                Button("저장") { model.saveMemberID(idDraft) }
                Button("취소", role: .cancel) {}
            } message: {
                Text("공백 없이 입력해 주세요.")
            }
            .confirmationDialog("저장된 아이디를 지울까요?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("삭제", role: .destructive) { model.deleteMemberID(); dismiss() }
            } message: {
                Text("다음 출석부터 직접 입력해야 해요.")
            }
        }
    }

    private func reminderRow(_ slot: Slot, on: Binding<Bool>, time: Binding<ClockTime>) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(slot.label) 알림").font(.system(size: 16, weight: .semibold))
                Text("마감 \(model.settings.deadline(slot).text)").font(.system(size: 13)).foregroundStyle(Palette.sub)
            }
            Spacer()
            DatePicker("", selection: clock(time), displayedComponents: .hourAndMinute)
                .labelsHidden()
                .environment(\.timeZone, SeoulClock.timeZone)
                .disabled(!on.wrappedValue)
            Toggle("", isOn: on).labelsHidden()
        }
    }

    private func courseRow(_ title: String, value: Binding<String?>) -> some View {
        let isOn = Binding(get: { value.wrappedValue != nil },
                           set: { value.wrappedValue = $0 ? SeoulClock.dayKey(for: .now) : nil })
        let date = Binding(get: { value.wrappedValue.flatMap(SeoulClock.startOfDay(dayKey:)) ?? .now },
                           set: { value.wrappedValue = SeoulClock.dayKey(for: $0) })
        return VStack {
            Toggle(title, isOn: isOn)
            if isOn.wrappedValue {
                DatePicker(title, selection: date, displayedComponents: .date)
                    .environment(\.timeZone, SeoulClock.timeZone)
            }
        }
    }

    /// ClockTime ↔ 오늘 날짜의 Date (서울 기준)
    private func clock(_ t: Binding<ClockTime>) -> Binding<Date> {
        Binding(
            get: { SeoulClock.date(dayKey: SeoulClock.dayKey(for: .now), time: t.wrappedValue) ?? .now },
            set: {
                let c = SeoulClock.calendar.dateComponents([.hour, .minute], from: $0)
                t.wrappedValue = ClockTime(hour: c.hour ?? 0, minute: c.minute ?? 0)
            })
    }
}
