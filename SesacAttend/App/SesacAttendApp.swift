import SwiftUI

@main
struct SesacAttendApp: App {
    @StateObject private var model = AppModel.shared
    @Environment(\.scenePhase) private var scenePhase

    init() {
        NotificationService.shared.configure()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(model)
                .modelContainer(model.container)
        }
        .onChange(of: scenePhase) { _, phase in
            // 앱을 열 때마다 앞으로 14일 치 알림을 다시 건다
            if phase == .active { model.rescheduleNotifications() }
        }
    }
}

struct ContentView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        if model.onboardingDone {
            TabView(selection: $model.tab) {
                ScannerScreen()
                    .tabItem { Label("스캔", systemImage: "viewfinder") }
                    .tag(AppTab.scan)
                RecordsView()
                    .tabItem { Label("출결 기록", systemImage: "calendar.badge.checkmark") }
                    .tag(AppTab.records)
            }
            .tint(Palette.primary)
            .onAppear { NotificationService.shared.requestAuthorization() }
        } else {
            OnboardingView()
        }
    }
}
