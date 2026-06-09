import UserNotifications
import UIKit

actor NotificationService {
    static let shared = NotificationService()

    // MARK: - 권한 요청

    func requestPermission() async -> Bool {
        let center = UNUserNotificationCenter.current()
        return (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    // MARK: - 퀘스트 마감 1시간 전 로컬 알림

    func scheduleQuestReminder(expiresAt: Date) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["quest_reminder"])

        let triggerDate = expiresAt.addingTimeInterval(-3600)
        guard triggerDate > Date() else { return }

        let content   = UNMutableNotificationContent()
        content.title = "⏰ 퀘스트 마감 1시간 전!"
        content.body  = "오늘 퀘스트 아직 안 했어요. 지금 바로 인증하세요 💪"
        content.sound = .default

        let comps   = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: triggerDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        center.add(UNNotificationRequest(identifier: "quest_reminder", content: content, trigger: trigger))
    }

    // MARK: - 댓글 푸시 알림

    func notifyComment(certOwnerUserId: String, commenterId: String, commenterNickname: String) async {
        guard let req = edgeFunctionRequest(
            path: "notify-comment",
            body: [
                "certOwnerUserId":   certOwnerUserId,
                "commenterId":       commenterId,
                "commenterNickname": commenterNickname,
            ]
        ) else { return }
        _ = try? await URLSession.shared.data(for: req)
    }

    // MARK: - 크루원 인증 푸시 알림

    func notifyCert(crewId: String, certifierNickname: String, excludeUserId: String) async {
        guard let req = edgeFunctionRequest(
            path: "notify-cert",
            body: [
                "crewId":            crewId,
                "certifierNickname": certifierNickname,
                "excludeUserId":     excludeUserId,
            ]
        ) else { return }
        _ = try? await URLSession.shared.data(for: req)
    }

    // MARK: - Private

    private func edgeFunctionRequest(path: String, body: [String: Any]) -> URLRequest? {
        guard
            let urlStr  = Bundle.main.infoDictionary?["SUPABASE_URL"]      as? String,
            let anonKey = Bundle.main.infoDictionary?["SUPABASE_ANON_KEY"] as? String,
            let url     = URL(string: "\(urlStr)/functions/v1/\(path)")
        else { return nil }

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(anonKey)", forHTTPHeaderField: "Authorization")
        req.httpBody = try? JSONSerialization.data(withJSONObject: body)
        return req
    }
}
