//
//  OneQuestTests.swift
//  OneQuestTests
//
//  Created by 박윤수 on 5/26/26.
//

import XCTest
@testable import OneQuest

final class OneQuestTests: XCTestCase {

    // MARK: - DateHelper

    func testTodayStringFormat() {
        let result = DateHelper.todayString()
        let regex = try! NSRegularExpression(pattern: "^\\d{4}-\\d{2}-\\d{2}$")
        let range = NSRange(result.startIndex..., in: result)
        XCTAssertNotNil(regex.firstMatch(in: result, range: range),
                        "날짜 형식이 yyyy-MM-dd 아님: \(result)")
    }

    func testDateHelperTimezone() {
        XCTAssertEqual(DateHelper.seoulTimeZone.identifier, "Asia/Seoul")
        XCTAssertEqual(DateHelper.calendar.timeZone.identifier, "Asia/Seoul")
        XCTAssertEqual(DateHelper.formatter.timeZone?.identifier, "Asia/Seoul")
    }

    // MARK: - DeepLinkHandler

    @MainActor
    func testDeepLinkValidURL() {
        let handler = DeepLinkHandler()
        handler.handle(URL(string: "onequest://crew/join?code=ABC123")!)
        XCTAssertEqual(handler.pendingInviteCode, "ABC123")
    }

    @MainActor
    func testDeepLinkInvalidScheme() {
        let handler = DeepLinkHandler()
        handler.handle(URL(string: "https://crew/join?code=ABC123")!)
        XCTAssertNil(handler.pendingInviteCode)
    }

    @MainActor
    func testDeepLinkInvalidHost() {
        let handler = DeepLinkHandler()
        handler.handle(URL(string: "onequest://other/join?code=ABC123")!)
        XCTAssertNil(handler.pendingInviteCode)
    }

    @MainActor
    func testDeepLinkMissingCode() {
        let handler = DeepLinkHandler()
        handler.handle(URL(string: "onequest://crew/join")!)
        XCTAssertNil(handler.pendingInviteCode)
    }

    // MARK: - QuestViewModel

    @MainActor
    func testRemainingTimeWhenExpired() {
        let vm = QuestViewModel()
        vm.todayQuest = OQQuest(
            id: "t", title: "테스트", emoji: "🎯", subtitle: "sub",
            date: DateHelper.todayString(),
            expiresAt: Date().addingTimeInterval(-100)
        )
        XCTAssertEqual(vm.remainingTime(), "마감")
    }

    @MainActor
    func testRemainingTimeWhenValid() {
        let vm = QuestViewModel()
        vm.todayQuest = OQQuest(
            id: "t", title: "테스트", emoji: "🎯", subtitle: "sub",
            date: DateHelper.todayString(),
            expiresAt: Date().addingTimeInterval(3700.5)
        )
        XCTAssertEqual(vm.remainingTime(), "01:01:40")
    }

    @MainActor
    func testRemainingTimeWhenNoQuest() {
        let vm = QuestViewModel()
        XCTAssertEqual(vm.remainingTime(), "")
    }

    // MARK: - OQUser Codable

    func testUserDefaultStreakShields() throws {
        let json = """
        {
            "id": "kakao_123",
            "nickname": "테스트",
            "profile_image": null,
            "device_token": null,
            "created_at": "2026-01-01T00:00:00Z"
        }
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let user = try decoder.decode(OQUser.self, from: json)
        XCTAssertEqual(user.streakShields, 0, "streak_shields 없을 때 기본값 0")
    }

    func testUserWithStreakShields() throws {
        let json = """
        {
            "id": "kakao_123",
            "nickname": "테스트",
            "profile_image": null,
            "device_token": null,
            "streak_shields": 3,
            "created_at": "2026-01-01T00:00:00Z"
        }
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let user = try decoder.decode(OQUser.self, from: json)
        XCTAssertEqual(user.streakShields, 3)
    }

    // MARK: - Streak 계산

    func testStreakThreeDays() {
        let cal = DateHelper.calendar
        let fmt = DateHelper.formatter
        let dates = [
            fmt.string(from: Date()),
            fmt.string(from: cal.date(byAdding: .day, value: -1, to: Date())!),
            fmt.string(from: cal.date(byAdding: .day, value: -2, to: Date())!),
        ]
        XCTAssertEqual(streakCount(dates: dates), 3, "3일 연속 → 스트릭 3")
    }

    func testStreakBrokenByGap() {
        let cal = DateHelper.calendar
        let fmt = DateHelper.formatter
        let dates = [
            fmt.string(from: Date()),
            fmt.string(from: cal.date(byAdding: .day, value: -3, to: Date())!),
        ]
        XCTAssertEqual(streakCount(dates: dates), 1, "2일 갭 → 스트릭 1")
    }

    func testStreakEmpty() {
        XCTAssertEqual(streakCount(dates: []), 0, "인증 없음 → 스트릭 0")
    }

    func testStreakOnlyYesterday() {
        let cal = DateHelper.calendar
        let fmt = DateHelper.formatter
        let dates = [fmt.string(from: cal.date(byAdding: .day, value: -1, to: Date())!)]
        XCTAssertEqual(streakCount(dates: dates), 1, "어제만 인증 → 스트릭 1")
    }
}

// MARK: - 스트릭 계산 헬퍼 (StreakViewModel과 동일한 로직)

private func streakCount(dates: [String]) -> Int {
    let cal     = DateHelper.calendar
    let fmt     = DateHelper.formatter
    let dateSet = Set(dates)
    let today     = fmt.string(from: Date())
    let yesterday = fmt.string(from: cal.date(byAdding: .day, value: -1, to: Date())!)

    guard dateSet.contains(today) || dateSet.contains(yesterday) else { return 0 }

    var streak = 0
    var check  = Date()
    if !dateSet.contains(fmt.string(from: check)) {
        check = cal.date(byAdding: .day, value: -1, to: check)!
    }
    while true {
        let key = fmt.string(from: check)
        if dateSet.contains(key) {
            streak += 1
            check = cal.date(byAdding: .day, value: -1, to: check)!
        } else { break }
    }
    return streak
}
