import UserNotifications
import UIKit

actor NotificationService {
    static let shared = NotificationService()

    // MARK: - 권한 요청

    func requestPermission() async -> Bool {
        let center  = UNUserNotificationCenter.current()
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

        let comps   = Calendar.current.dateComponents([.year,.month,.day,.hour,.minute], from: triggerDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        center.add(UNNotificationRequest(identifier: "quest_reminder", content: content, trigger: trigger))
    }

    // MARK: - 댓글 푸시 알림

    func notifyComment(certOwnerUserId: String, commenterId: String, commenterNickname: String) async {
        guard
            let urlStr  = Bundle.main.infoDictionary?["SUPABASE_URL"]      as? String,
            let anonKey = Bundle.main.infoDictionary?["SUPABASE_ANON_KEY"] as? String,
            let url     = URL(string: "\(urlStr)/functions/v1/notify-comment")
        else { return }

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(anonKey)", forHTTPHeaderField: "Authorization")
        req.httpBody = try? JSONSerialization.data(withJSONObject: [
            "certOwnerUserId":   certOwnerUserId,
            "commenterId":       commenterId,
            "commenterNickname": commenterNickname,
        ])
        _ = try? await URLSession.shared.data(for: req)
    }

    // MARK: - 크루원 인증 푸시 알림 (Supabase Edge Function 호출)

    func notifyCert(crewId: String, certifierNickname: String, excludeUserId: String) async {
        guard
            let urlStr  = Bundle.main.infoDictionary?["SUPABASE_URL"]      as? String,
            let anonKey = Bundle.main.infoDictionary?["SUPABASE_ANON_KEY"] as? String,
            let url     = URL(string: "\(urlStr)/functions/v1/notify-cert")
        else { return }

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(anonKey)", forHTTPHeaderField: "Authorization")
        req.httpBody = try? JSONSerialization.data(withJSONObject: [
            "crewId":             crewId,
            "certifierNickname":  certifierNickname,
            "excludeUserId":      excludeUserId,
        ])
        _ = try? await URLSession.shared.data(for: req)
    }
}

/*
 ──────────────────────────────────────────────────────
 supabase/functions/notify-crew/index.ts

 import { createClient } from "https://esm.sh/@supabase/supabase-js@2"

 Deno.serve(async (req) => {
   const { crewId } = await req.json()
   const supabase = createClient(
     Deno.env.get("SUPABASE_URL")!,
     Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
   )

   // 크루 멤버 device_token 수집
   const { data: members } = await supabase
     .from("crew_members")
     .select("user_id, users(device_token)")
     .eq("crew_id", crewId)

   const tokens = members
     ?.map((m: any) => m.users?.device_token)
     .filter(Boolean) ?? []

   // FCM 전송 (Firebase Admin SDK 없이 FCM HTTP v1 직접 호출)
   for (const token of tokens) {
     await fetch("https://fcm.googleapis.com/fcm/send", {
       method: "POST",
       headers: {
         "Authorization": `key=${Deno.env.get("FCM_SERVER_KEY")}`,
         "Content-Type": "application/json",
       },
       body: JSON.stringify({
         to: token,
         notification: {
           title: "🎉 크루 전원 달성!",
           body: "오늘 모두가 퀘스트를 완료했어요!",
         },
       }),
     })
   }

   return new Response(JSON.stringify({ ok: true }))
 })

 배포: supabase functions deploy notify-crew
 환경변수: supabase secrets set FCM_SERVER_KEY=<your_key>
 ──────────────────────────────────────────────────────
*/
