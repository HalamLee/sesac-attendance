import SwiftUI

/// S4-b · 기록 수정
struct RecordEditView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss

    let key: SlotKey
    @State private var status: AttendStatus?
    @State private var memo = ""
    @State private var original: RecordState?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(dayText) · \(key.slot.label) · 마감 \(model.settings.deadline(key.slot).text)")
                            .font(.system(size: 13)).foregroundStyle(Palette.sub)
                        Text("기록 수정").font(.system(size: 22, weight: .bold))
                    }
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").font(.system(size: 16, weight: .semibold))
                            .frame(width: 44, height: 44).background(Color(hex: 0xEEF1EF), in: Circle())
                    }
                    .accessibilityLabel("닫기")
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("상태").font(.system(size: 14, weight: .semibold)).foregroundStyle(Palette.ink2)
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        option(.attended, "✓ 출석")
                        option(.absent, "✕ 결석")
                        option(nil, "○ 미기록")
                        option(.excluded, "— 제외")
                    }
                    SentenceText(text: "제외는 휴강·공휴일처럼 출석할 필요가 없는 날이에요. 결석·제외로 표시하면 알림이 울리지 않아요.")
                        .font(.system(size: 13)).foregroundStyle(Palette.sub)
                }

                if let o = original, o.siteMessage != nil || o.source == .auto {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("\(o.source == .auto ? "자동 기록" : "수동 기록") · \(SeoulClock.formatter("HH:mm").string(from: o.recordedAt))")
                            .font(.system(size: 13, weight: .semibold)).foregroundStyle(Palette.sub)
                        if let msg = o.siteMessage {
                            Text("사이트 문구: “\(msg)”").font(.system(size: 15))
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(Palette.ground, in: RoundedRectangle(cornerRadius: 14))
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("메모").font(.system(size: 14, weight: .semibold)).foregroundStyle(Palette.ink2)
                    TextField("예: 매니저님께 출석 확인 받음", text: $memo, axis: .vertical)
                        .lineLimit(2...4)
                        .padding(12)
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color(hex: 0xC9D1CD)))
                        .disabled(status == nil)
                }

                Button("저장") {
                    model.setManual(status: status, memo: memo, for: key)
                    dismiss()
                }
                .buttonStyle(FilledButtonStyle())

                Text("직접 바꾼 기록에는 ‘수동’ 표시가 붙어요")
                    .font(.system(size: 13)).foregroundStyle(Palette.sub)
                    .frame(maxWidth: .infinity)
            }
            .padding(20)
        }
        .foregroundStyle(Palette.ink)
        .onAppear {
            original = model.record(for: key)?.state
            status = original?.status
            memo = original?.memo ?? ""
        }
    }

    private var dayText: String {
        SeoulClock.startOfDay(dayKey: key.dayKey).map { SeoulClock.formatter("M/d(E)").string(from: $0) } ?? key.dayKey
    }

    private func option(_ value: AttendStatus?, _ title: String) -> some View {
        let selected = status == value
        let fg = value?.foreground ?? Palette.ink2
        return Button { status = value } label: {
            Text(title)
                .font(.system(size: 16, weight: selected ? .bold : .semibold))
                .foregroundStyle(fg)
                .frame(maxWidth: .infinity, minHeight: 56)
                .background(selected ? (value?.background ?? Color(hex: 0xEEF1EF)) : Palette.card, in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(selected ? fg : Palette.line, lineWidth: selected ? 2 : 1))
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
