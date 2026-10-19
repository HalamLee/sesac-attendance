import SwiftUI

/// S1-b · 숫자가 흐릿할 때: 후보 중에 고르거나 직접 입력
struct ScanFallbackView: View {
    let candidates: [String]
    let onOpen: (String) -> Void
    let onRescan: () -> Void

    @State private var code: String

    init(candidates: [String], onOpen: @escaping (String) -> Void, onRescan: @escaping () -> Void) {
        self.candidates = candidates
        self.onOpen = onOpen
        self.onRescan = onRescan
        _code = State(initialValue: candidates.first ?? "")
    }

    private var isValid: Bool { code.range(of: #"^[0-9]{4}$"#, options: .regularExpression) != nil }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle").foregroundStyle(Palette.warn)
                    Text("숫자가 흐릿했어요").font(.system(size: 22, weight: .bold))
                }
                SentenceText(text: "모니터를 보고 맞는 숫자를 골라 주세요. QR은 인식됐어요.")
                    .font(.system(size: 15)).foregroundStyle(Color(hex: 0xB8C3BD))
            }

            if !candidates.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text("이 중에 있나요?").font(.system(size: 14)).foregroundStyle(Color(hex: 0xB8C3BD))
                    HStack(spacing: 10) {
                        ForEach(candidates, id: \.self) { c in
                            Button { code = c } label: {
                                Text(c)
                                    .font(.system(size: 28, weight: .semibold, design: .monospaced)).tracking(5)
                                    .frame(maxWidth: .infinity, minHeight: 64)
                                    .background(code == c ? Palette.okBG : Palette.darkCard, in: RoundedRectangle(cornerRadius: 16))
                                    .overlay(RoundedRectangle(cornerRadius: 16)
                                        .stroke(code == c ? Palette.neon : Palette.darkLine, lineWidth: code == c ? 2 : 1))
                            }
                            .accessibilityLabel("후보 \(c)")
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("직접 입력").font(.system(size: 14)).foregroundStyle(Color(hex: 0xB8C3BD))
                TextField("4자리", text: $code)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.center)
                    .font(.system(size: 28, weight: .semibold, design: .monospaced))
                    .frame(height: 60)
                    .background(Palette.darkCard, in: RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color(hex: 0x3B4A43)))
                    .onChange(of: code) { _, v in code = String(v.filter(\.isNumber).prefix(4)) }
            }

            Spacer()

            VStack(spacing: 10) {
                Button(isValid ? "\(code)로 출석 페이지 열기" : "4자리를 입력해 주세요") { onOpen(code) }
                    .buttonStyle(FilledButtonStyle(background: Palette.neon, foreground: Color(hex: 0x08140E), height: 60))
                    .disabled(!isValid)
                    .opacity(isValid ? 1 : 0.45)
                Button("다시 찍기", action: onRescan).buttonStyle(OutlineButtonStyle())
            }
        }
        .padding(20)
        .padding(.top, 12)
        .foregroundStyle(Palette.darkText)
        .background(Palette.darkGround.ignoresSafeArea())
    }
}
