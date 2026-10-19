import SwiftUI

/// S0 · 최초 1회 회원ID 등록
struct OnboardingView: View {
    @EnvironmentObject private var model: AppModel
    @State private var draft = ""
    @State private var invalid = false

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            Image("Logo")
                .resizable()
                .frame(width: 64, height: 64)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Palette.line))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 10) {
                Text("새싹 회원 아이디를\n등록해 주세요")
                    .font(.system(size: 30, weight: .bold))
                SentenceText(text: "출석 페이지가 열리면 이 아이디를 자동으로 넣어 드려요.")
                    .font(.system(size: 16))
                    .foregroundStyle(Palette.sub)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("회원 아이디").font(.system(size: 14, weight: .semibold)).foregroundStyle(Palette.ink2)
                TextField("예: sesac1234", text: $draft)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.system(size: 20, weight: .semibold))
                    .padding(.horizontal, 16)
                    .frame(height: 58)
                    .background(Palette.card, in: RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(invalid ? Palette.danger : Palette.primary, lineWidth: 2))
                Text(invalid ? "공백 없이 아이디를 입력해 주세요." : "대소문자와 철자를 한 번 더 확인해 주세요.")
                    .font(.system(size: 13))
                    .foregroundStyle(invalid ? Palette.danger : Palette.sub)
            }

            VStack(alignment: .leading, spacing: 12) {
                notice("lock", "아이디는 이 iPhone에만 저장돼요. 비밀번호는 묻지 않아요.")
                notice("hand.point.up", "출석하기 버튼은 항상 직접 누르셔야 해요. 앱이 대신 누르지 않아요.")
            }
            .padding(16)
            .background(Palette.soft, in: RoundedRectangle(cornerRadius: 16))

            Spacer()

            VStack(spacing: 10) {
                Button("저장하고 시작하기") { invalid = !model.saveMemberID(draft) }
                    .buttonStyle(FilledButtonStyle())
                Button("나중에 할게요") { model.onboardingDone = true }
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Palette.ink2)
                    .frame(maxWidth: .infinity, minHeight: 48)
                SentenceText(text: "다음 화면에서 카메라 권한을 요청해요. QR과 출석코드를 읽는 데만 써요.", centered: true)
                    .font(.system(size: 13))
                    .foregroundStyle(Palette.sub)
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 48)
        .padding(.bottom, 16)
        .foregroundStyle(Palette.ink)
        .background(Palette.ground)
    }

    private func notice(_ icon: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon).foregroundStyle(Palette.primary).frame(width: 20)
            SentenceText(text: text).font(.system(size: 14)).foregroundStyle(Palette.ink2)
        }
    }
}
