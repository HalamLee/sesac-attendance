import SwiftUI

/// S2 · 출석 화면: 앱 안에서 출석 페이지를 열고 코드·ID를 채운다. 출석하기는 사용자가 직접 누른다.
struct AttendView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss

    let target: AttendTarget
    @StateObject private var web: WebController
    @State private var code: String?
    @State private var editingCode = false
    @State private var codeDraft = ""
    /// 성공인지 알 수 없는 사이트 문구 → 알림을 닫은 뒤 출석이 됐는지 묻는다
    @State private var unknownMessage: String?
    @State private var askAttended = false

    init(target: AttendTarget) {
        self.target = target
        _code = State(initialValue: target.code)
        _web = StateObject(wrappedValue: WebController(url: target.attendURL.url, code: target.code,
                                                        memberID: AppModel.shared.memberID))
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            if web.fillFailed { failBanner }
            ZStack {
                AttendWebView(webView: web.webView)
                if web.isLoading { ProgressView().controlSize(.large) }
                if web.loadFailed { loadError }
            }
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Palette.line))
            .padding(12)
            bottomBar
        }
        .background(Palette.ground.ignoresSafeArea())
        .foregroundStyle(Palette.ink)
        .onAppear {
            web.onSiteAlert = { message in
                // 사용자가 직접 출석하기를 누른 뒤 뜬 문구로만 기록한다. 실패 문구는 기록하지 않는다.
                switch AttendResultClassifier.classify(message) {
                case .success: model.recordAutoAttended(message: message)
                case .unknown: unknownMessage = message
                case .failure, nil: break
                }
            }
        }
        .alert("새싹 출석 페이지", isPresented: Binding(get: { web.siteAlert != nil }, set: { if !$0 { closeSiteAlert() } })) {
            Button("확인") { closeSiteAlert() }
        } message: {
            Text(web.siteAlert ?? "")
        }
        .alert("출석이 됐나요?", isPresented: $askAttended) {
            Button("출석으로 기록") {
                if let m = unknownMessage { model.recordAutoAttended(message: m) }
                unknownMessage = nil
            }
            Button("아직 아니에요", role: .cancel) { unknownMessage = nil }
        } message: {
            Text("사이트 문구로는 출석 여부를 알 수 없었어요.")
        }
        .alert("출석코드 수정", isPresented: $editingCode) {
            TextField("4자리", text: $codeDraft).keyboardType(.numberPad)
            Button("넣기") {
                let c = String(codeDraft.filter(\.isNumber).prefix(4))
                guard c.count == 4 else { return }
                code = c
                web.fill(code: c, memberID: nil)
            }
            Button("취소", role: .cancel) {}
        } message: {
            Text("모니터에 보이는 4자리 숫자를 입력해 주세요.")
        }
    }

    private func closeSiteAlert() {
        guard web.siteAlert != nil else { return }
        web.dismissSiteAlert()
        if unknownMessage != nil {
            // 사이트 알림이 닫히는 애니메이션이 끝난 뒤 묻는다
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { askAttended = true }
        }
    }

    private var topBar: some View {
        VStack(spacing: 14) {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.system(size: 17, weight: .semibold))
                        .frame(width: 44, height: 44)
                        .background(Palette.ground, in: Circle())
                        .overlay(Circle().stroke(Palette.line))
                }
                .accessibilityLabel("닫기")
                Spacer()
                TimelineView(.periodic(from: .now, by: 30)) { ctx in
                    let info = DeadlineInfo(now: ctx.date, settings: model.settings)
                    Text("\(info.slot.label) 출석 · \(info.remainingText)").font(.system(size: 13)).foregroundStyle(Palette.sub)
                }
            }
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("인식한 출석코드").font(.system(size: 13, weight: .semibold)).foregroundStyle(Palette.sub)
                    Text(code ?? "없음")
                        .font(.system(size: code == nil ? 28 : 44, weight: .semibold, design: .monospaced))
                        .tracking(code == nil ? 0 : 8)
                }
                Spacer()
                SentenceText(text: code == nil ? "코드는 직접 입력해 주세요." : "모니터의 숫자와 같은지 확인하세요.")
                    .font(.system(size: 13)).foregroundStyle(Palette.ink2)
                    .frame(maxWidth: 150, alignment: .trailing)
                    .multilineTextAlignment(.trailing)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 16)
        .background(Palette.card)
        .overlay(alignment: .bottom) { Rectangle().fill(Palette.line).frame(height: 1) }
    }

    private var failBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
            SentenceText(text: code.map { "자동 입력에 실패했어요. 코드 \($0)를 직접 입력해 주세요." } ?? "자동 입력에 실패했어요. 직접 입력해 주세요.")
                .font(.system(size: 14, weight: .semibold))
            Spacer(minLength: 0)
            if let code {
                Button("복사") { UIPasteboard.general.string = code }
                    .font(.system(size: 14, weight: .bold))
            }
        }
        .foregroundStyle(.white)
        .padding(14)
        .background(Palette.danger)
    }

    private var loadError: some View {
        VStack(spacing: 12) {
            SentenceText(text: "출석 페이지를 열지 못했어요. 인터넷 연결을 확인해 주세요.", centered: true)
                .font(.system(size: 15))
            if let detail = web.loadErrorDetail {
                Text(detail).font(.system(size: 12)).foregroundStyle(Palette.sub).multilineTextAlignment(.center)
                    .textSelection(.enabled)
            }
            Button("다시 시도") { web.load() }.buttonStyle(FilledButtonStyle(height: 48)).frame(width: 160)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Palette.card)
    }

    private var bottomBar: some View {
        HStack(spacing: 8) {
            barButton("ID 다시 넣기", icon: "person") {
                web.fill(code: nil, memberID: model.memberID)
            }
            .disabled(model.memberID == nil)
            barButton("코드 수정", icon: "pencil") {
                codeDraft = code ?? ""
                editingCode = true
            }
            barButton("다시 스캔", icon: "viewfinder") { dismiss() }
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
    }

    private func barButton(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon).font(.system(size: 18))
                Text(title).font(.system(size: 13, weight: .semibold))
            }
            .frame(maxWidth: .infinity, minHeight: 64)
            .background(Palette.card, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Palette.line))
        }
        .foregroundStyle(Palette.ink)
    }
}
