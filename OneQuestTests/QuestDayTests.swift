import XCTest
@testable import OneQuest

/// 퀘스트의 하루가 한국 시간 오전 6시에 시작하는지 확인합니다.
/// 2027년 1월 5일은 화요일, 1월 6일은 수요일입니다.
@MainActor
final class QuestDayTests: XCTestCase {

    /// "2027-01-06 01:00" 같은 한국 시간을 Date로 바꿉니다.
    private func korea(_ text: String) throws -> Date {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "Asia/Seoul")
        f.dateFormat = "yyyy-MM-dd HH:mm"
        return try XCTUnwrap(f.date(from: text))
    }

    func test_새벽1시에_인증하면_전날_퀘스트로_저장된다() throws {
        XCTAssertEqual(DateHelper.todayString(at: try korea("2027-01-06 01:00")), "2027-01-05")
    }

    func test_오전5시59분까지는_전날이다() throws {
        XCTAssertEqual(DateHelper.todayString(at: try korea("2027-01-06 05:59")), "2027-01-05")
    }

    func test_오전6시부터_새로운_날이다() throws {
        XCTAssertEqual(DateHelper.todayString(at: try korea("2027-01-06 06:00")), "2027-01-06")
    }

    func test_밤11시59분은_그날이다() throws {
        XCTAssertEqual(DateHelper.todayString(at: try korea("2027-01-05 23:59")), "2027-01-05")
    }

    func test_새해_첫날_새벽은_작년_마지막날이다() throws {
        XCTAssertEqual(DateHelper.todayString(at: try korea("2027-01-01 05:59")), "2026-12-31")
    }

    // MARK: - 퀘스트 알림 (밤 9시)

    func test_아직_인증하지_않았으면_오늘_밤9시에_알린다() throws {
        let result = DateHelper.nextReminder(doneToday: false, at: try korea("2027-01-06 10:00"))
        XCTAssertEqual(result, try korea("2027-01-06 21:00"))
    }

    func test_이미_인증했으면_다음날_밤9시에_알린다() throws {
        let result = DateHelper.nextReminder(doneToday: true, at: try korea("2027-01-06 10:00"))
        XCTAssertEqual(result, try korea("2027-01-07 21:00"))
    }

    func test_새벽에_열어도_새벽에_울리지_않는다() throws {
        let result = DateHelper.nextReminder(doneToday: false, at: try korea("2027-01-06 01:00"))
        XCTAssertEqual(result, try korea("2027-01-06 21:00"))
    }
}
