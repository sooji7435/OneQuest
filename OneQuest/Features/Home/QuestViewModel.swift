import SwiftUI
import Combine
internal import PostgREST
import Supabase

@MainActor
class QuestViewModel: ObservableObject {
    @Published var todayQuest: OQQuest?
    @Published var isLoading = false

    func fetchTodayQuest() async {
        if isLoading { return }

        isLoading = true
        defer { isLoading = false }

        do {
            let quests: [OQQuest] = try await supabase
                .rpc("get_today_quest")
                .execute()
                .value

            todayQuest = quests.first

        } catch is CancellationError {
            print("퀘스트 요청 취소됨")

        } catch {
            print("퀘스트 로드 실패: \(error)")
        }
    }

    
    static func todayString() -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }
     

    func remainingTime() -> String {
        guard let quest = todayQuest else { return "" }
        let diff = quest.expiresAt.timeIntervalSinceNow
        guard diff > 0 else { return "마감" }
        let h = Int(diff) / 3600
        let m = (Int(diff) % 3600) / 60
        let s = Int(diff) % 60
        return String(format: "%02d:%02d:%02d", h, m, s)
    }
}
