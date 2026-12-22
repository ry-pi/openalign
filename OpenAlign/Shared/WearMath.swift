import Foundation

enum WearMath {
    static let minute: Int64 = 60_000
    static let hour: Int64 = 3_600_000
    static let day: Int64 = 86_400_000
    static let week: Int64 = 10080 * minute
    static let minSafe: Int64 = 20 * hour

    static func milliseconds(_ date: Date) -> Int64 {
        Int64((date.timeIntervalSince1970 * 1000).rounded())
    }

    static func date(_ ms: Int64) -> Date {
        Date(timeIntervalSince1970: Double(ms) / 1000)
    }

    static func startOfDay(_ ms: Int64, calendar: Calendar = .current) -> Int64 {
        let start = calendar.startOfDay(for: date(ms))
        return milliseconds(start)
    }

    static func dayEnd(_ dayStart: Int64, calendar: Calendar = .current) -> Int64 {
        let next = calendar.date(byAdding: .day, value: 1, to: date(dayStart)) ?? date(dayStart + day)
        return milliseconds(next)
    }

    static func addDays(_ dayStart: Date, _ days: Int, calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: .day, value: days, to: calendar.startOfDay(for: dayStart)) ?? dayStart
    }

    static func minutes(_ ms: Int64) -> Int64 {
        max(0, ms) / minute
    }

    /// Wear time overlapping the calendar day of `day`, matching AlignTrack's session sum.
    static func worn(sessions: [WearSession], day: Date, now: Date, calendar: Calendar = .current) -> Int64 {
        let start = startOfDay(milliseconds(day), calendar: calendar)
        let end = dayEnd(start, calendar: calendar)
        let nowMS = milliseconds(now)
        var total: Int64 = 0
        for session in sessions {
            let open = session.end ?? nowMS
            if session.start >= end || open <= start { continue }
            let lower = max(session.start, start)
            let upper = min(open, end)
            if upper > lower { total += upper - lower }
        }
        return total
    }

    struct TodayStats: Equatable {
        var worn: Int64
        var goal: Int64
        var remaining: Int64
        var out: Int64
        var budgetLeft: Int64
        var over: Bool
        var progress: Double
        var session: Int64
    }

    static func today(_ document: AlignDocument, now: Date, calendar: Calendar = .current) -> TodayStats {
        let nowMS = milliseconds(now)
        let worn = worn(sessions: document.sessions, day: now, now: now, calendar: calendar)
        let goalMinutes = Int64(max(0, document.settings.dailyGoalMinutes))
        let goal = goalMinutes * minute
        let wornMinutes = minutes(worn)
        let remaining = max(0, goalMinutes - wornMinutes) * minute
        let elapsed = max(0, nowMS - startOfDay(nowMS, calendar: calendar))
        let out = max(0, elapsed - worn)
        let budget = max(0, Int64(1440 - document.settings.dailyGoalMinutes) * minute)
        let left = budget - out
        let progress = goal > 0 ? Double(worn) / Double(goal) : 0
        return TodayStats(
            worn: worn,
            goal: goal,
            remaining: remaining,
            out: out,
            budgetLeft: left,
            over: left < 0,
            progress: progress,
            session: max(0, nowMS - document.lastTransition)
        )
    }

    static func percent(worn: Int64, goalMinutes: Int) -> Int {
        let goal = Int64(goalMinutes) * minute
        guard goal > 0 else { return 0 }
        return Int((Double(worn) / Double(goal) * 100).rounded())
    }

    static func hoursMinutes(_ ms: Int64) -> (hours: Int, minutes: Int) {
        let minutes = Int(ms / minute)
        return (minutes / 60, abs(minutes % 60))
    }

    /// AlignTrack card duration: "20hrs 21mins", "28mins", "0 mins", "2hrs".
    static func cardDuration(_ ms: Int64) -> String {
        let parts = hoursMinutes(abs(ms))
        if parts.hours == 0 && parts.minutes == 0 { return "0 mins" }
        if parts.hours == 0 { return "\(parts.minutes)mins" }
        if parts.minutes == 0 { return "\(parts.hours)hrs" }
        return "\(parts.hours)hrs \(parts.minutes)mins"
    }

    static func shortDuration(_ ms: Int64) -> String {
        let parts = hoursMinutes(abs(ms))
        return "\(parts.hours)h \(parts.minutes)m"
    }

    /// App-wide compact duration: "20h 21m", "2h", "28m", "0m".
    static func compactDuration(_ ms: Int64) -> String {
        let parts = hoursMinutes(abs(ms))
        if parts.hours == 0 { return "\(parts.minutes)m" }
        if parts.minutes == 0 { return "\(parts.hours)h" }
        return "\(parts.hours)h \(parts.minutes)m"
    }

    static func clock(_ ms: Int64) -> String {
        let seconds = max(0, ms / 1000)
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        let remain = seconds % 60
        return String(format: "%02d:%02d:%02d", hours, minutes, remain)
    }

    static func chartDays(now: Date, calendar: Calendar = .current) -> [Date] {
        let today = calendar.startOfDay(for: now)
        return (0..<7).reversed().compactMap { offset in
            calendar.date(byAdding: .day, value: -offset, to: today)
        }
    }

    static func logDays(now: Date, count: Int = 14, calendar: Calendar = .current) -> [Date] {
        let today = calendar.startOfDay(for: now)
        return (0..<count).compactMap { offset in
            calendar.date(byAdding: .day, value: -offset, to: today)
        }
    }

    static func sessions(on day: Date, in sessions: [WearSession], calendar: Calendar = .current) -> [WearSession] {
        let start = startOfDay(milliseconds(day), calendar: calendar)
        let end = dayEnd(start, calendar: calendar)
        return sessions.filter { session in
            let startsInside = session.start >= start && session.start < end
            let endsInside = session.end.map { $0 > start && $0 < end } ?? false
            let covers = session.start < start && (session.end == nil || (session.end ?? 0) > start)
            return startsInside || endsInside || covers
        }
        .sorted { $0.start < $1.start }
    }

    static func daysLeft(tray: AlignerTray, now: Date, calendar: Calendar = .current) -> Int {
        let today = calendar.startOfDay(for: now)
        let end = calendar.startOfDay(for: date(tray.expectedEnd))
        let days = calendar.dateComponents([.day], from: today, to: end).day ?? 0
        return max(0, days)
    }

    static func trayProgress(tray: AlignerTray, now: Date) -> Double {
        let span = tray.expectedEnd - tray.startedAt
        guard span > 0 else { return 0 }
        let raw = Double(milliseconds(now) - tray.startedAt) / Double(span)
        return min(1, max(0, raw))
    }

    static func barHeight(worn: Int64) -> Double {
        let percent = Double(worn) / Double(day) * 100
        return min(100, max(3, percent))
    }

    static func isSafe(worn: Int64) -> Bool {
        worn >= minSafe
    }
}

enum AlignDates {
    static func formatter(language: String, format: String, calendar: Calendar = .current) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: language == "es" ? "es_ES" : "en_US")
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = format
        return formatter
    }

    static func home(_ date: Date, language: String, calendar: Calendar = .current) -> String {
        formatter(language: language, format: "EEEE, MMM d", calendar: calendar).string(from: date).uppercased()
    }

    static func homeTitle(_ date: Date, language: String, calendar: Calendar = .current) -> String {
        formatter(language: language, format: "EEEE, MMM d", calendar: calendar).string(from: date)
    }

    static func longDay(_ date: Date, language: String, calendar: Calendar = .current) -> String {
        formatter(language: language, format: "EEEE, MMMM d", calendar: calendar).string(from: date)
    }

    static func trayDate(_ ms: Int64, language: String, calendar: Calendar = .current) -> String {
        formatter(language: language, format: "MMMM d, yyyy", calendar: calendar).string(from: WearMath.date(ms))
    }

    static func shortDay(_ ms: Int64, language: String, calendar: Calendar = .current) -> String {
        formatter(language: language, format: "MMM d", calendar: calendar).string(from: WearMath.date(ms))
    }

    static func narrowWeekday(_ date: Date, language: String, calendar: Calendar = .current) -> String {
        formatter(language: language, format: "EEEEE", calendar: calendar).string(from: date).uppercased()
    }

    /// Clock time. The 24-hour setting forces the pattern so every clock in the app follows it.
    static func time(_ ms: Int64, use24: Bool, calendar: Calendar = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: use24 ? "en_GB" : "en_US")
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = use24 ? "HH:mm" : "h:mm a"
        return formatter.string(from: WearMath.date(ms))
    }

    static func sameDay(_ ms: Int64, as day: Date, calendar: Calendar = .current) -> Bool {
        calendar.isDate(WearMath.date(ms), inSameDayAs: day)
    }
}
