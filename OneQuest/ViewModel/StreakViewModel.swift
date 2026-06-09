//
//  StreakViewModel.swift
//  OneQuest
//
//  Created by 박윤수 on 5/27/26.
//

import Foundation
import Combine
import Supabase

@MainActor
class StreakViewModel: ObservableObject {
    @Published var currentStreak = 0
    @Published var shieldCount   = 0
    @Published var isLoading     = false

    private var calendar: Calendar = {
        var cal = Calendar.current
        cal.timeZone = TimeZone(identifier: "Asia/Seoul")!
        return cal
    }()

    private var formatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.timeZone = TimeZone(identifier: "Asia/Seoul")
        return f
    }()

    // MARK: - 로드

    func load(userId: String) async {
        isLoading = true
        defer { isLoading = false }

        async let certs = fetchRecentCerts(userId: userId)
        async let user  = fetchUser(userId: userId)

        let (certDates, fetchedUser) = await (certs, user)
        shieldCount   = fetchedUser?.streakShields ?? 0
        currentStreak = calculateStreak(dates: certDates)
    }

    // MARK: - 보호권 사용 (스트릭이 끊겼을 때)

    func useShield(userId: String) async {
        guard shieldCount > 0 else { return }
        let newCount = shieldCount - 1
        do {
            try await supabase
                .from("users")
                .update(["streak_shields": newCount])
                .eq("id", value: userId)
                .execute()
            shieldCount   = newCount
            currentStreak += 1
        } catch {
            print("보호권 사용 실패: \(error)")
        }
    }

    // MARK: - 스트릭이 오늘 위험한지 (어제 인증 O, 오늘 인증 X)

    var streakAtRisk: Bool {
        // streak > 0 이지만 오늘 아직 인증 안 한 상태는 StreakCard에서 myDone으로 판단
        // 여기서는 streak == 0 이면서 보호권이 있을 때를 true로 표시
        return currentStreak == 0 && shieldCount > 0
    }

    // MARK: - Private

    private func fetchRecentCerts(userId: String) async -> [String] {
        let since = formatter.string(from: calendar.date(byAdding: .day, value: -90, to: Date())!)
        let certs: [OQCertification] = (try? await supabase
            .from("certifications")
            .select()
            .eq("user_id", value: userId)
            .gte("date", value: since)
            .execute()
            .value) ?? []
        return certs.map { $0.date }
    }

    private func fetchUser(userId: String) async -> OQUser? {
        try? await supabase
            .from("users")
            .select()
            .eq("id", value: userId)
            .single()
            .execute()
            .value
    }

    private func calculateStreak(dates: [String]) -> Int {
        let dateSet = Set(dates)
        let today     = formatter.string(from: Date())
        let yesterday = formatter.string(from: calendar.date(byAdding: .day, value: -1, to: Date())!)

        // 오늘도 어제도 인증 없으면 스트릭 0
        guard dateSet.contains(today) || dateSet.contains(yesterday) else { return 0 }

        var streak = 0
        var check  = Date()

        while true {
            let key = formatter.string(from: check)
            if dateSet.contains(key) {
                streak += 1
                check = calendar.date(byAdding: .day, value: -1, to: check)!
            } else {
                break
            }
        }
        return streak
    }
}
