import SwiftUI
import Combine
internal import PostgREST
import Supabase

@MainActor
class QuestViewModel: ObservableObject {
    @Published var todayQuest: OQQuest?
    @Published var isLoading = false

    private var refreshTimer: Timer?

    deinit { refreshTimer?.invalidate() }

    func fetchTodayQuest() async {
        if isLoading { return }
        isLoading = true
        defer { isLoading = false }

        do {
            let quests: [OQQuest] = try await supabase
                .rpc("get_today_quest")
                .execute()
                .value

            if var quest = quests.first {
                var calendar = Calendar.current
                calendar.timeZone = TimeZone(identifier: "Asia/Seoul")!
                
                // 오전 5:59:59 = 퀘스트 만료 (오전 6시에 바뀜)
                let expiresAt = calendar.date(
                    bySettingHour: 5, minute: 59, second: 59, of: Date()
                )!
                
                // 이미 오전 6시 이후면 내일 5:59:59
                quest.expiresAt = expiresAt < Date()
                    ? calendar.date(byAdding: .day, value: 1, to: expiresAt)!
                    : expiresAt
                
                todayQuest = quest
            }

        } catch is CancellationError {
            print("퀘스트 요청 취소됨")
        } catch {
            print("퀘스트 로드 실패: \(error)")
        }

        scheduleRefresh()
    }

    private func scheduleRefresh() {
        refreshTimer?.invalidate()

        guard let next6am = DateHelper.calendar.nextDate(
            after: Date(),
            matching: DateComponents(hour: 6, minute: 0, second: 0),
            matchingPolicy: .nextTime
        ) else { return }

        refreshTimer = Timer.scheduledTimer(
            withTimeInterval: next6am.timeIntervalSinceNow,
            repeats: false
        ) { [weak self] _ in
            Task { await self?.fetchTodayQuest() }
        }
    }

    
    static func todayString() -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.timeZone = TimeZone(identifier: "Asia/Seoul")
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
