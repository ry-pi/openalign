import Foundation

struct TrayDay: Equatable, Identifiable {
    var date: Date
    var tray: AlignerTray?
    var overlapping: [AlignerTray]
    var isSwitch: Bool
    var isToday: Bool
    var isPast: Bool
    var isProjected: Bool
    var isActive: Bool
    var inMonth: Bool
    var worn: Int64

    var id: TimeInterval { date.timeIntervalSince1970 }
}

enum TrayCalendar {
    static func startOfDay(_ ms: Int64, calendar: Calendar) -> Date {
        calendar.startOfDay(for: WearMath.date(ms))
    }

    /// Start day is inclusive. The end day is exclusive only when another tray starts that day,
    /// or when this is the active tray and the end date is its planned switch day.
    static func covers(_ tray: AlignerTray, day: Date, calendar: Calendar, among trays: [AlignerTray] = []) -> Bool {
        let dayStart = calendar.startOfDay(for: day)
        let start = startOfDay(tray.startedAt, calendar: calendar)
        let end = startOfDay(tray.expectedEnd, calendar: calendar)
        guard dayStart >= start else { return false }
        if dayStart < end { return true }
        guard dayStart == end else { return false }
        let nextStarts = trays.contains { other in
            other.id != tray.id && startOfDay(other.startedAt, calendar: calendar) == end
        }
        if nextStarts { return false }
        if activeTray(in: trays)?.id == tray.id { return false }
        return true
    }

    static func coveringTrays(on day: Date, in trays: [AlignerTray], calendar: Calendar) -> [AlignerTray] {
        trays.filter { covers($0, day: day, calendar: calendar, among: trays) }
            .sorted { lhs, rhs in
                if lhs.startedAt != rhs.startedAt { return lhs.startedAt < rhs.startedAt }
                return lhs.number < rhs.number
            }
    }

    /// When ranges overlap, the tray that started later owns the day.
    static func tray(on day: Date, in trays: [AlignerTray], calendar: Calendar) -> AlignerTray? {
        coveringTrays(on: day, in: trays, calendar: calendar).last
    }

    static func activeTray(in trays: [AlignerTray]) -> AlignerTray? {
        trays.max { lhs, rhs in
            if lhs.number != rhs.number { return lhs.number < rhs.number }
            return lhs.startedAt < rhs.startedAt
        } ?? trays.last
    }

    static func monthStart(_ date: Date, calendar: Calendar) -> Date {
        let parts = calendar.dateComponents([.year, .month], from: date)
        return calendar.date(from: parts) ?? calendar.startOfDay(for: date)
    }

    static func months(trays: [AlignerTray], now: Date, calendar: Calendar) -> [Date] {
        let today = calendar.startOfDay(for: now)
        var start = monthStart(today, calendar: calendar)
        var end = start
        if let first = trays.map({ startOfDay($0.startedAt, calendar: calendar) }).min() {
            start = monthStart(first, calendar: calendar)
        }
        if let last = trays.map({ startOfDay($0.expectedEnd, calendar: calendar) }).max() {
            end = monthStart(max(last, today), calendar: calendar)
        } else {
            end = monthStart(today, calendar: calendar)
        }
        var months: [Date] = []
        var cursor = start
        while cursor <= end {
            months.append(cursor)
            guard let next = calendar.date(byAdding: .month, value: 1, to: cursor) else { break }
            cursor = next
        }
        return months
    }

    static func grid(month: Date, trays: [AlignerTray], sessions: [WearSession], now: Date, calendar: Calendar) -> [TrayDay] {
        let monthStart = monthStart(month, calendar: calendar)
        let weekday = calendar.component(.weekday, from: monthStart)
        let leading = (weekday - calendar.firstWeekday + 7) % 7
        let gridStart = calendar.date(byAdding: .day, value: -leading, to: monthStart) ?? monthStart
        let today = calendar.startOfDay(for: now)
        let active = activeTray(in: trays)
        let activeEnd = active.map { startOfDay($0.expectedEnd, calendar: calendar) }
        var days: [TrayDay] = []
        for offset in 0..<42 {
            guard let date = calendar.date(byAdding: .day, value: offset, to: gridStart) else { continue }
            let covering = coveringTrays(on: date, in: trays, calendar: calendar)
            let owner = covering.last
            let previous = calendar.date(byAdding: .day, value: -1, to: date).flatMap { tray(on: $0, in: trays, calendar: calendar) }
            let isSwitch = owner != nil && previous?.id != owner?.id
            let projected = owner?.id == active?.id && date > today && (activeEnd.map { date < $0 || (date == $0 && coveringTrays(on: date, in: trays, calendar: calendar).contains { $0.id == active?.id }) } ?? false)
            days.append(TrayDay(
                date: date,
                tray: owner,
                overlapping: covering,
                isSwitch: isSwitch && covering.isEmpty == false,
                isToday: calendar.isDate(date, inSameDayAs: today),
                isPast: date < today,
                isProjected: projected,
                isActive: owner?.id == active?.id,
                inMonth: calendar.isDate(date, equalTo: monthStart, toGranularity: .month),
                worn: WearMath.worn(sessions: sessions, day: date, now: now, calendar: calendar)
            ))
        }
        if days.count == 42, days.suffix(7).allSatisfy({ !$0.inMonth }) {
            days.removeLast(7)
        }
        return days
    }
}
