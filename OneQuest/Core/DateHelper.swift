//
//  DateHelper.swift
//  OneQuest
//
//  Created by 박윤수 on 5/27/26.
//

import Foundation

enum DateHelper {
    static let seoulTimeZone = TimeZone(identifier: "Asia/Seoul")!

    static var calendar: Calendar = {
        var cal = Calendar.current
        cal.timeZone = seoulTimeZone
        return cal
    }()

    static var formatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.timeZone = seoulTimeZone
        return f
    }()

    /// 퀘스트의 하루가 시작하는 시각. 서버 함수 get_today_quest도 같은 기준을 쓴다.
    static let dayStartHour = 6

    /// 지금이 속한 퀘스트 날짜. 오전 6시 전이면 전날로 본다.
    /// 6시간을 빼서, 연·월·일만 읽었을 때 퀘스트 날짜가 나오게 한다.
    static func questDay(at now: Date = Date()) -> Date {
        now.addingTimeInterval(-Double(dayStartHour) * 3600)
    }

    static func todayString(at now: Date = Date()) -> String {
        formatter.string(from: questDay(at: now))
    }
}
