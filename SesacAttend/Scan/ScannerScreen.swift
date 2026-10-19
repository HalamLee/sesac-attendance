import AVFoundation
import SwiftUI
import VisionKit

/// 출석 화면으로 넘길 값
struct AttendTarget: Identifiable {
    let attendURL: AttendURL
    let code: String?
    var id: String { attendURL.crsTocSn + (code ?? "-") }
}

/// S1 · 스캐너
struct ScannerScreen: View {
    @EnvironmentObject private var model: AppModel

    @State private var voter = CodeVoter()
    @State private var attendURL: AttendURL?
    @State private var qrSeenAt: Date?
    @State private var lastVoteAt = Date.distantPast
    @State private var confirmedCode: String?
    @State private var autoOpen: Task<Void, Never>?
    @State private var target: AttendTarget?
    @State private var showFallback = false
    @State private var fallbackShown = false
    @State private var showSettings = false
    @State private var cameraAllowed: Bool?

    var body: some View {
        VStack(spacing: 18) {
            header
            camera
            chips
            actions
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 12)
        .background(Palette.darkGround.ignoresSafeArea())
        .foregroundStyle(Palette.darkText)
        .onChange(of: model.scanSession) { _, _ in reset() }
        .task { await checkCamera() }
        .fullScreenCover(item: $target, onDismiss: reset) { t in
            AttendView(target: t)
        }
        .sheet(isPresented: $showFallback) {
            ScanFallbackView(candidates: Array(voter.ranked.prefix(2))) { code in
                showFallback = false
                if let u = attendURL { open(u, code: code) }
            } onRescan: {
                showFallback = false
                reset()
            }
            .presentationDetents([.large])
        }
        .sheet(isPresented: $showSettings) { SettingsView() }
    }

    // MARK: 화면 조각

    private var header: some View {
        TimelineView(.periodic(from: .now, by: 30)) { ctx in
            let info = DeadlineInfo(now: ctx.date, settings: model.settings)
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(info.slot.label) 출석 · 마감 \(info.deadline.text)")
                        .font(.system(size: 13)).foregroundStyle(Palette.darkSub)
                    Text(info.remainingText).font(.system(size: 22, weight: .bold))
                }
                Spacer()
                Button { showSettings = true } label: {
                    Image(systemName: "gearshape").font(.system(size: 20))
                        .frame(width: 44, height: 44)
                        .background(Palette.darkCard, in: Circle())
                        .overlay(Circle().stroke(Palette.darkLine))
                }
                .accessibilityLabel("설정")
            }
        }
    }

    private var camera: some View {
        ZStack(alignment: .bottom) {
            if cameraAllowed == false {
                unavailable("카메라 권한이 필요해요. 설정 > 새싹 출석 > 카메라에서 허용해 주세요.")
            } else if DataScannerView.isSupported {
                DataScannerView(isActive: target == nil && !showFallback && !showSettings && cameraAllowed == true, onItems: handle)
            } else {
                unavailable("이 기기에서는 카메라 인식을 쓸 수 없어요.")
            }
            Text("QR과 출석코드가 한 화면에 들어오게 비춰주세요")
                .font(.system(size: 13))
                .padding(.horizontal, 12).padding(.vertical, 6)
                .background(.black.opacity(0.55), in: Capsule())
                .padding(.bottom, 14)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 360)
        .background(Color(hex: 0x26302B))
        .clipShape(RoundedRectangle(cornerRadius: 24))
    }

    private func unavailable(_ message: String) -> some View {
        VStack(spacing: 14) {
            Image(systemName: "camera.metering.unknown").font(.system(size: 34)).foregroundStyle(Palette.darkSub)
            SentenceText(text: message, centered: true).font(.system(size: 14)).foregroundStyle(Palette.darkSub)
            #if targetEnvironment(simulator)
            // 시뮬레이터 확인용: 실제 모니터 사진 값으로 출석 화면 열기
            Button("샘플 값으로 열기 (시뮬레이터)") { open(AttendURL(crsTocSn: "123505"), code: "1092") }
                .font(.system(size: 14, weight: .semibold)).foregroundStyle(Palette.neon)
            #endif
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var chips: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                chip(ok: attendURL != nil) {
                    Text(attendURL != nil ? "QR 확인" : "QR 찾는 중")
                        .font(.system(size: 15, weight: .semibold))
                        .lineLimit(1)
                }
                // QR 칸은 글자 길이만큼만 차지하고, 남는 폭은 코드 칸이 쓴다
                .fixedSize(horizontal: true, vertical: false)
                chip(ok: confirmedCode != nil) {
                    HStack(spacing: 8) {
                        Text("코드").font(.system(size: 13)).foregroundStyle(Color(hex: 0xA9C9B8))
                        Text(confirmedCode ?? voter.ranked.first ?? "····")
                            .font(.system(size: 26, weight: .semibold, design: .monospaced))
                            .tracking(5)
                            .opacity(confirmedCode == nil ? 0.5 : 1)
                    }
                }
            }
            HStack(spacing: 8) {
                Image(systemName: "person").foregroundStyle(Palette.darkSub)
                Text("아이디").font(.system(size: 14)).foregroundStyle(Palette.darkSub)
                Text(model.memberID ?? "미등록").font(.system(size: 15, weight: .semibold))
                Spacer()
                Text(model.memberID == nil ? "설정에서 등록" : "저장됨").font(.system(size: 13)).foregroundStyle(Palette.darkSub)
            }
            .padding(.horizontal, 14)
            .frame(height: 48)
            .background(Palette.darkCard, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Palette.darkLine))
        }
    }

    private func chip<Content: View>(ok: Bool, @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 8) {
            Image(systemName: ok ? "checkmark" : "circle.dotted")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(ok ? Color(hex: 0x5BE3A6) : Palette.darkSub)
            content()
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .frame(maxWidth: .infinity, minHeight: 56)
        .background(ok ? Palette.okBG : Palette.darkCard, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(ok ? Palette.okLine : Palette.darkLine))
    }

    private var actions: some View {
        VStack(spacing: 10) {
            Button {
                if let u = attendURL, let c = confirmedCode { open(u, code: c) }
            } label: {
                HStack(spacing: 10) {
                    if autoOpen != nil { ProgressView().tint(Color(hex: 0x08140E)) }
                    Text("출석 페이지 열기")
                }
            }
            .buttonStyle(FilledButtonStyle(background: Palette.neon, foreground: Color(hex: 0x08140E), height: 60))
            .disabled(attendURL == nil || confirmedCode == nil)
            .opacity(attendURL == nil || confirmedCode == nil ? 0.45 : 1)

            SentenceText(text: autoOpen != nil ? "곧 자동으로 열려요. 탭하면 바로 열려요."
                                               : "QR과 숫자를 모두 읽으면 자동으로 열려요.", centered: true)
                .font(.system(size: 13)).foregroundStyle(Palette.darkSub)

            // 숫자를 못 읽어도 QR만 있으면 아이디만 채운 채로 연다
            Button("숫자는 직접 입력하고 열기") { if let u = attendURL { open(u, code: nil) } }
                .buttonStyle(OutlineButtonStyle())
                .disabled(attendURL == nil)
                .opacity(attendURL == nil ? 0.45 : 1)
        }
    }

    // MARK: 동작

    private func handle(_ items: [RecognizedItem]) {
        guard target == nil, confirmedCode == nil else { return }
        let frame = ScanFrame(items: items)
        if let u = frame.attendURL {
            if attendURL != u { attendURL = u; qrSeenAt = .now }
        }
        // 비슷한 프레임이 몰려 확정되지 않도록 0.15초 간격으로만 투표
        if let code = frame.code, Date.now.timeIntervalSince(lastVoteAt) > 0.15 {
            lastVoteAt = .now
            voter.add(code)
        }
        if let c = voter.confirmed, let u = attendURL {
            confirmedCode = c
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            autoOpen = Task {
                try? await Task.sleep(for: .milliseconds(800))
                if !Task.isCancelled { open(u, code: c) }
            }
        } else if let seen = qrSeenAt, !fallbackShown, Date.now.timeIntervalSince(seen) > 3, !voter.ranked.isEmpty {
            // QR은 보이는데 숫자가 3초 넘게 확정되지 않으면 직접 고르게 한다
            fallbackShown = true
            showFallback = true
        }
    }

    private func open(_ u: AttendURL, code: String?) {
        autoOpen?.cancel()
        autoOpen = nil
        target = AttendTarget(attendURL: u, code: code)
    }

    private func reset() {
        autoOpen?.cancel()
        autoOpen = nil
        voter.reset()
        attendURL = nil
        qrSeenAt = nil
        confirmedCode = nil
        fallbackShown = false
    }

    private func checkCamera() async {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: cameraAllowed = true
        case .notDetermined: cameraAllowed = await AVCaptureDevice.requestAccess(for: .video)
        default: cameraAllowed = false
        }
    }
}

/// 지금 시각 기준 칸과 마감까지 남은 시간
struct DeadlineInfo {
    let slot: Slot
    let deadline: ClockTime
    let remainingText: String

    init(now: Date, settings: AppSettings) {
        slot = SeoulClock.slot(for: now)
        deadline = settings.deadline(slot)
        let end = SeoulClock.date(dayKey: SeoulClock.dayKey(for: now), time: deadline) ?? now
        let minutes = Int(ceil(end.timeIntervalSince(now) / 60))
        if minutes <= 0 {
            remainingText = "마감 시간이 지났어요"
        } else if minutes >= 60 {
            remainingText = "마감까지 \(minutes / 60)시간 \(minutes % 60)분"
        } else {
            remainingText = "마감까지 \(minutes)분"
        }
    }
}
