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

    static func todayString(at now: Date = Date()) -> String {
        formatter.string(from: now)
    }
}
