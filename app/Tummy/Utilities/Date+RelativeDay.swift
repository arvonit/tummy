//
//  Date+RelativeDay.swift
//  Tummy
//
//  Created by Arvind on 11/27/26.
//

import Foundation

extension Date {
    /// Today, Yesterday, a weekday within the last week, or "November 8"
    var relativeDayText: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(self) { return "Today" }
        if calendar.isDateInYesterday(self) { return "Yesterday" }
        if let days = calendar.dateComponents([.day], from: self, to: .now).day, days < 7 {
            return formatted(.dateTime.weekday(.wide))
        }
        return formatted(.dateTime.month(.wide).day())
    }
}
