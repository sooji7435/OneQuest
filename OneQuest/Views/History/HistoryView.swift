//
//  HistoryView.swift
//  OneQuest
//
//  Created by 박윤수 on 5/27/26.
//

import SwiftUI

struct HistoryView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @StateObject private var historyVM = HistoryViewModel()

    var userId: String? = nil        // nil이면 본인 히스토리
    var nickname: String? = nil      // nil이면 "인증 히스토리"

    @State private var displayYear: Int  = Calendar.current.component(.year,  from: Date())
    @State private var displayMonth: Int = Calendar.current.component(.month, from: Date())
    @State private var selectedCert: OQCertification? = nil

    private let weekdays = ["일", "월", "화", "수", "목", "금", "토"]
    private let columns  = Array(repeating: GridItem(.flexible()), count: 7)

    private var targetUserId: String? { userId ?? authVM.currentUser?.id }
    private var title: String { nickname.map { "\($0)의 인증" } ?? "인증 히스토리" }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                statsRow
                calendarCard
                Spacer(minLength: 100)
            }
            .padding(.horizontal, 16).padding(.top, 12)
        }
        .background(Color.oqBg.ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.large)
        .task {
            guard let uid = targetUserId else { return }
            await historyVM.loadHistory(userId: uid)
        }
        .sheet(item: $selectedCert) { cert in
            CertDetailSheet(cert: cert)
        }
    }

    // MARK: - 통계 카드

    private var statsRow: some View {
        Card {
            HStack(spacing: 0) {
                StatCell(value: "\(historyVM.thisMonthCount)일",
                         label: "이번 달")
                Divider().frame(height: 38)
                StatCell(value: "\(historyVM.currentStreak)일",
                         label: "현재 스트릭")
                Divider().frame(height: 38)
                StatCell(value: "\(historyVM.bestStreak)일",
                         label: "최고 스트릭")
                Divider().frame(height: 38)
                StatCell(value: String(format: "%.0f%%", historyVM.thisMonthRate * 100),
                         label: "이번 달 달성률")
            }
            .padding(.vertical, 16)
        }
    }

    // MARK: - 달력 카드

    private var calendarCard: some View {
        Card {
            VStack(spacing: 12) {
                monthNavigator
                weekdayHeader
                calendarGrid
            }
            .padding(16)
        }
    }

    // MARK: - 월 이동 헤더

    private var monthNavigator: some View {
        HStack {
            Button { shiftMonth(by: -1) } label: {
                Image(systemName: "chevron.left")
                    .font(F.semi(16)).foregroundColor(.oqText)
            }
            Spacer()
            Text(String(format: "%d년 %d월", displayYear, displayMonth))
                .font(F.semi(16)).foregroundColor(.oqText)
            Spacer()
            Button { shiftMonth(by: 1) } label: {
                Image(systemName: "chevron.right")
                    .font(F.semi(16)).foregroundColor(canGoNext ? .oqText : Color.oqHair)
            }
            .disabled(!canGoNext)
        }
    }

    // MARK: - 요일 헤더

    private var weekdayHeader: some View {
        LazyVGrid(columns: columns, spacing: 0) {
            ForEach(weekdays, id: \.self) { day in
                Text(day).font(F.reg(12)).foregroundColor(.oqSub)
                    .frame(height: 28)
            }
        }
    }

    // MARK: - 달력 그리드

    private var calendarGrid: some View {
        let days = makeDays()
        let certified = historyVM.certifiedDays(year: displayYear, month: displayMonth)
        let today = todayComponents()

        return LazyVGrid(columns: columns, spacing: 8) {
            ForEach(days.indices, id: \.self) { i in
                let day = days[i]
                if day == 0 {
                    Color.clear.frame(height: 36)
                } else {
                    let isCertified = certified.contains(day)
                    let isToday = displayYear == today.year && displayMonth == today.month && day == today.day
                    let isFuture = isFutureDay(day: day)

                    Button {
                        if isCertified {
                            selectedCert = historyVM.certification(year: displayYear, month: displayMonth, day: day)
                        }
                    } label: {
                        ZStack {
                            if isCertified {
                                Circle().fill(Color.oqGreen)
                            } else if isToday {
                                Circle().stroke(Color.oqGreen, lineWidth: 1.5)
                            }
                            Text("\(day)")
                                .font(F.reg(14))
                                .foregroundColor(
                                    isCertified ? .white :
                                    isFuture    ? Color.oqHair : .oqText
                                )
                        }
                        .frame(height: 36)
                    }
                    .disabled(!isCertified)
                }
            }
        }
    }

    // MARK: - 헬퍼

    private func makeDays() -> [Int] {
        var cal = Calendar.current
        cal.timeZone = TimeZone(identifier: "Asia/Seoul")!
        var comps = DateComponents()
        comps.year  = displayYear
        comps.month = displayMonth
        comps.day   = 1
        guard let firstDay = cal.date(from: comps) else { return [] }

        let weekday   = cal.component(.weekday, from: firstDay) - 1 // 0=일
        let daysInMonth = cal.range(of: .day, in: .month, for: firstDay)?.count ?? 30

        var days = Array(repeating: 0, count: weekday)
        days += Array(1...daysInMonth)
        return days
    }

    private func todayComponents() -> (year: Int, month: Int, day: Int) {
        var cal = Calendar.current
        cal.timeZone = TimeZone(identifier: "Asia/Seoul")!
        let now = Date()
        return (cal.component(.year, from: now),
                cal.component(.month, from: now),
                cal.component(.day, from: now))
    }

    private func isFutureDay(day: Int) -> Bool {
        let today = todayComponents()
        if displayYear > today.year  { return true }
        if displayYear < today.year  { return false }
        if displayMonth > today.month { return true }
        if displayMonth < today.month { return false }
        return day > today.day
    }

    private var canGoNext: Bool {
        let today = todayComponents()
        return !(displayYear == today.year && displayMonth == today.month)
    }

    private func shiftMonth(by value: Int) {
        var comps = DateComponents()
        comps.year  = displayYear
        comps.month = displayMonth + value
        comps.day   = 1
        if let date = Calendar.current.date(from: comps) {
            let cal = Calendar.current
            displayYear  = cal.component(.year,  from: date)
            displayMonth = cal.component(.month, from: date)
        }
    }
}

// MARK: - 통계 셀

private struct StatCell: View {
    let value: String
    let label: String
    var body: some View {
        VStack(spacing: 4) {
            Text(value).font(F.bold(18)).foregroundColor(.oqText)
            Text(label).font(F.reg(11)).foregroundColor(.oqSub)
        }
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    NavigationView {
        HistoryView()
            .environmentObject(AuthViewModel())
    }
}
