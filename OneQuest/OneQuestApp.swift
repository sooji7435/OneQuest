import SwiftUI
import KakaoSDKCommon
import KakaoSDKAuth

@main
struct OneQuestApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject private var authVM        = AuthViewModel()
    @StateObject private var questVM       = QuestViewModel()
    @StateObject private var crewVM        = CrewViewModel()
    @StateObject private var subVM         = SubscriptionManager()
    @StateObject private var customQuestVM = CustomQuestViewModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(authVM)
                .environmentObject(questVM)
                .environmentObject(crewVM)
                .environmentObject(subVM)
                .environmentObject(customQuestVM)
                .onOpenURL { url in
                    // 카카오 딥링크
                    if AuthApi.isKakaoTalkLoginUrl(url) {
                        _ = AuthController.handleOpenUrl(url: url)
                    } else {
                        // 크루 초대 딥링크: onequest://crew/join?code=ABC123
                        DeepLinkHandler.shared.handle(url)
                    }
                }
        }
    }
}

// MARK: - AppDelegate

class AppDelegate: NSObject, UIApplicationDelegate,
                   UNUserNotificationCenterDelegate {

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {

        // 카카오 SDK 초기화
        let kakaoKey = Bundle.main.infoDictionary?["KAKAO_NATIVE_APP_KEY"] as? String ?? ""
        KakaoSDK.initSDK(appKey: kakaoKey)

        // 푸시 알림 권한 + 등록
        UNUserNotificationCenter.current().delegate = self
        application.registerForRemoteNotifications()

        return true
    }

    // FCM 토큰 수신 (Firebase Messaging 없이 APNs 토큰 직접 사용)
    func application(_ application: UIApplication,
                     didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        let token = deviceToken.map { String(format: "%02.2hhx", $0) }.joined()
        Task {
            // AuthViewModel에서 로그인한 유저 ID로 저장
            // AppDelegate에서 직접 접근 어려우니 Notification으로 전달
            NotificationCenter.default.post(
                name: .didReceiveDeviceToken,
                object: token
            )
        }
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                 willPresent notification: UNNotification) async
    -> UNNotificationPresentationOptions {
        return [.banner, .sound, .badge]
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                 didReceive response: UNNotificationResponse) async {
        let info = response.notification.request.content.userInfo
        if let code = info["inviteCode"] as? String {
            DeepLinkHandler.shared.pendingInviteCode = code
        }
    }
}

extension Notification.Name {
    static let didReceiveDeviceToken = Notification.Name("didReceiveDeviceToken")
}
