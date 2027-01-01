//
//  HistoryViewModel.swift
//  OneQuest
//
//  Created by 박윤수 on 5/27/26.
//

import Foundation
import Combine
internal import PostgREST
import Supabase

@MainActor
class HistoryViewModel: ObservableObject {
    @Published var certifications: [OQCertification] = []
    @Published var isLoading = false

    private var calendar: Calendar  { DateHelper.calendar }
    private var formatter: DateFormatter { DateHelper.formatter }

    // MARK: - 데이터 로드

    func loadHistory(userId: String) async {
        isLoading = true
        defer { isLoading = false }
        do {
            certifications = try await supabase
                .from("certifications")
                .select()
                .eq("user_id", value: userId)
                .order("date", ascending: false)
                .execute()
                .value
        } catch {
            dlog("히스토리 로드 실패: \(error)")
        }
    }

    // MARK: - 특정 날짜 인증 조회

    func certification(year: Int, month: Int, day: Int) -> OQCertification? {
        let key = String(format: "%04d-%02d-%02d", year, month, day)
        return certifications.first { $0.date == key }
    }

    // MARK: - 달 내 인증된 일자 (1~31 Set)

    func certifiedDays(year: Int, month: Int) -> Set<Int> {
        let prefix = String(format: "%04d-%02d-", year, month)
        return Set(
            certifications
                .filter { $0.date.hasPrefix(prefix) }
                .compactMap { Int($0.date.suffix(2)) }
        )
    }

    // MARK: - 이번 달 통계

    var thisMonthCount: Int {
        let now = DateHelper.questDay()
        let year = calendar.component(.year, from: now)
        let month = calendar.component(.month, from: now)
        return certifiedDays(year: year, month: month).count
    }

    var thisMonthRate: Double {
        let now = DateHelper.questDay()
        let elapsed = calendar.component(.day, from: now)
        guard elapsed > 0 else { return 0 }
        return Double(thisMonthCount) / Double(elapsed)
    }

    // MARK: - 현재 스트릭

    var currentStreak: Int {
        let today = DateHelper.todayString()
        let dates = Set(certifications.map { $0.date })
        var streak = 0
        var check = DateHelper.questDay()

        while true {
            let key = formatter.string(from: check)
            if key > today { check = calendar.date(byAdding: .day, value: -1, to: check)!; continue }
            guard dates.contains(key) else { break }
            streak += 1
            check = calendar.date(byAdding: .day, value: -1, to: check)!
        }
        return streak
    }

    // MARK: - 최고 스트릭

    var bestStreak: Int {
        let sorted = certifications.map { $0.date }.sorted()
        guard !sorted.isEmpty else { return 0 }

        var best = 1
        var current = 1

        for i in 1..<sorted.count {
            let prev = formatter.date(from: sorted[i - 1])!
            let curr = formatter.date(from: sorted[i])!
            let diff = calendar.dateComponents([.day], from: prev, to: curr).day ?? 0
            if diff == 1 {
                current += 1
                best = max(best, current)
            } else if diff > 1 {
                current = 1
            }
        }
        return best
    }
}
