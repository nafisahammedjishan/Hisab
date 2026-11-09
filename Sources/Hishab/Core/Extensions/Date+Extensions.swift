import Foundation

public extension Date {
    /// Returns the start of the day (00:00:00) in current calendar
    var startOfDay: Date {
        Calendar.current.startOfDay(for: self)
    }

    /// Returns the end of the day (23:59:59) in current calendar
    var endOfDay: Date {
        var components = DateComponents()
        components.day = 1
        components.second = -1
        return Calendar.current.date(byAdding: components, to: self.startOfDay) ?? self
    }

    /// Calculates whole calendar days between self and another date.
    /// If targetDate is in the future, returns positive days.
    func daysRemaining(until targetDate: Date) -> Int {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: self)
        let end = calendar.startOfDay(for: targetDate)
        let components = calendar.dateComponents([.day], from: start, to: end)
        return max(0, components.day ?? 0)
    }

    /// Days remaining in current calendar month
    var daysRemainingInMonth: Int {
        let calendar = Calendar.current
        guard let range = calendar.range(of: .day, in: .month, for: self) else { return 1 }
        let currentDay = calendar.component(.day, from: self)
        return max(1, range.count - currentDay + 1)
    }

    /// Returns the start and end dates for a custom budget cycle based on cycleStartDay (e.g. 1st or 10th of month)
    static func currentCycleBounds(cycleStartDay: Int, referenceDate: Date = Date()) -> (start: Date, end: Date, daysRemaining: Int) {
        let calendar = Calendar.current
        let clampedDay = min(max(cycleStartDay, 1), 28) // Clamp to 28 for safe month-wrapping
        let currentDay = calendar.component(.day, from: referenceDate)
        
        var startComponents = calendar.dateComponents([.year, .month], from: referenceDate)
        startComponents.day = clampedDay
        startComponents.hour = 0
        startComponents.minute = 0
        startComponents.second = 0
        
        let cycleStartDate: Date
        if currentDay >= clampedDay {
            // Cycle started this month
            cycleStartDate = calendar.date(from: startComponents) ?? referenceDate.startOfDay
        } else {
            // Cycle started last month
            let previousMonthDate = calendar.date(byAdding: .month, value: -1, to: referenceDate) ?? referenceDate
            var prevComponents = calendar.dateComponents([.year, .month], from: previousMonthDate)
            prevComponents.day = clampedDay
            cycleStartDate = calendar.date(from: prevComponents) ?? referenceDate.startOfDay
        }
        
        // Cycle ends on clampedDay - 1 in next month
        let nextCycleStart = calendar.date(byAdding: .month, value: 1, to: cycleStartDate) ?? referenceDate
        let cycleEndDate = calendar.date(byAdding: .second, value: -1, to: nextCycleStart) ?? referenceDate
        
        let remaining = max(1, referenceDate.daysRemaining(until: nextCycleStart))
        return (cycleStartDate, cycleEndDate, remaining)
    }

    /// Formats as relative time (e.g. "Today", "Yesterday", or "12 Nov")
    func formattedRelative(useBangla: Bool = false) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(self) {
            return useBangla ? "আজ" : "Today"
        } else if calendar.isDateInYesterday(self) {
            return useBangla ? "গতকাল" : "Yesterday"
        } else {
            let formatter = DateFormatter()
            formatter.dateFormat = "d MMM"
            let str = formatter.string(from: self)
            return useBangla ? str.convertingToBanglaDigits() : str
        }
    }
}

