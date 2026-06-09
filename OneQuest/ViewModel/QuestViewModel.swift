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
                let cal = DateHelper.calendar
                let expiresAt = cal.date(bySettingHour: 5, minute: 59, second: 59, of: Date())!
                quest.expiresAt = expiresAt < Date()
                    ? cal.date(byAdding: .day, value: 1, to: expiresAt)!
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
