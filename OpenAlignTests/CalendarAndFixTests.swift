import XCTest
@testable import OpenAlign

final class CalendarAndFixTests: XCTestCase {
    private var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        calendar.firstWeekday = 1
        return calendar
    }

    func testTrayCoversStartInclusiveAndEndExclusiveAcrossMonthBoundary() {
        let calendar = utc
        let start = calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 1, day: 30, hour: 22))!
        let end = calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 2, day: 6, hour: 1))!
        let tray = AlignerTray(id: "t", number: 3, startedAt: WearMath.milliseconds(start), expectedEnd: WearMath.milliseconds(end), extras: [:])
        let jan30 = calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 1, day: 30))!
        let feb5 = calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 2, day: 5))!
        let feb6 = calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 2, day: 6))!
        XCTAssertTrue(TrayCalendar.covers(tray, day: jan30, calendar: calendar, among: [tray]))
        XCTAssertTrue(TrayCalendar.covers(tray, day: feb5, calendar: calendar, among: [tray]))
        XCTAssertFalse(TrayCalendar.covers(tray, day: feb6, calendar: calendar, among: [tray]))
    }

    func testSevenDayTrayDoesNotIncludeSwitchDay() {
        let calendar = utc
        let start = calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 12, day: 9, hour: 20))!
        let end = calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 12, day: 16, hour: 20))!
        let tray = AlignerTray(id: "t14", number: 14, startedAt: WearMath.milliseconds(start), expectedEnd: WearMath.milliseconds(end), extras: [:])
        let dec15 = calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 12, day: 15))!
        let dec16 = calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 12, day: 16))!
        XCTAssertTrue(TrayCalendar.covers(tray, day: start, calendar: calendar, among: [tray]))
        XCTAssertTrue(TrayCalendar.covers(tray, day: dec15, calendar: calendar, among: [tray]))
        XCTAssertFalse(TrayCalendar.covers(tray, day: dec16, calendar: calendar, among: [tray]))
    }

    func testAdjacentTrayEndIsExclusiveOnSwitchDay() {
        let calendar = utc
        let firstStart = calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 12, day: 2))!
        let switchDay = calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 12, day: 9))!
        let trays = [
            AlignerTray(id: "t13", number: 13, startedAt: WearMath.milliseconds(firstStart), expectedEnd: WearMath.milliseconds(switchDay), extras: [:]),
            AlignerTray(id: "t14", number: 14, startedAt: WearMath.milliseconds(switchDay), expectedEnd: WearMath.milliseconds(calendar.date(byAdding: .day, value: 7, to: switchDay)!), extras: [:])
        ]
        XCTAssertEqual(TrayCalendar.tray(on: switchDay, in: trays, calendar: calendar)?.id, "t14")
        XCTAssertFalse(TrayCalendar.covers(trays[0], day: switchDay, calendar: calendar, among: trays))
    }

    func testGappedTrayIncludesItsEndDate() {
        let calendar = utc
        let start = calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 11, day: 25))!
        let end = calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 12, day: 1))!
        let next = calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 12, day: 2))!
        let trays = [
            AlignerTray(id: "t12", number: 12, startedAt: WearMath.milliseconds(start), expectedEnd: WearMath.milliseconds(end), extras: [:]),
            AlignerTray(id: "t13", number: 13, startedAt: WearMath.milliseconds(next), expectedEnd: WearMath.milliseconds(calendar.date(byAdding: .day, value: 7, to: next)!), extras: [:])
        ]
        XCTAssertEqual(TrayCalendar.tray(on: end, in: trays, calendar: calendar)?.id, "t12")
        XCTAssertEqual(TrayCalendar.tray(on: end, in: trays, calendar: calendar)?.number, 12)
    }

    func testDecemberGridDropsTrailingOutOfMonthWeek() {
        var calendar = utc
        calendar.firstWeekday = 1
        let month = calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 12, day: 1))!
        let now = calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 12, day: 13, hour: 22))!
        let grid = TrayCalendar.grid(month: month, trays: [], sessions: [], now: now, calendar: calendar)
        XCTAssertEqual(grid.count, 35)
        XCTAssertFalse(grid.suffix(7).allSatisfy { !$0.inMonth })
    }

    func testOverlapPrefersLaterTrayAndMarksSwitch() {
        let calendar = utc
        let firstStart = calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 3, day: 1))!
        let secondStart = calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 3, day: 6))!
        let trays = [
            AlignerTray(id: "a", number: 1, startedAt: WearMath.milliseconds(firstStart), expectedEnd: WearMath.milliseconds(calendar.date(byAdding: .day, value: 7, to: firstStart)!), extras: [:]),
            AlignerTray(id: "b", number: 2, startedAt: WearMath.milliseconds(secondStart), expectedEnd: WearMath.milliseconds(calendar.date(byAdding: .day, value: 7, to: secondStart)!), extras: [:])
        ]
        let overlap = secondStart
        XCTAssertEqual(TrayCalendar.tray(on: overlap, in: trays, calendar: calendar)?.id, "b")
        let now = calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 3, day: 7, hour: 12))!
        let grid = TrayCalendar.grid(month: firstStart, trays: trays, sessions: [], now: now, calendar: calendar)
        let day = grid.first { calendar.isDate($0.date, inSameDayAs: overlap) }
        XCTAssertEqual(day?.isSwitch, true)
        XCTAssertEqual(day?.overlapping.count, 2)
    }

    func testGapBetweenTrays() {
        let calendar = utc
        let firstStart = calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 4, day: 1))!
        let secondStart = calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 4, day: 12))!
        let trays = [
            AlignerTray(id: "a", number: 1, startedAt: WearMath.milliseconds(firstStart), expectedEnd: WearMath.milliseconds(calendar.date(byAdding: .day, value: 6, to: firstStart)!), extras: [:]),
            AlignerTray(id: "b", number: 2, startedAt: WearMath.milliseconds(secondStart), expectedEnd: WearMath.milliseconds(calendar.date(byAdding: .day, value: 6, to: secondStart)!), extras: [:])
        ]
        let gap = calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 4, day: 9))!
        XCTAssertNil(TrayCalendar.tray(on: gap, in: trays, calendar: calendar))
    }

    func testMidnightSessionDoesNotSpillIntoNextDay() {
        let calendar = utc
        let day = calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 5, day: 2))!
        let start = WearMath.milliseconds(day)
        let session = WearSession(id: "s", start: start - WearMath.hour, end: start, extras: [:])
        XCTAssertEqual(WearMath.worn(sessions: [session], day: day, now: day.addingTimeInterval(3600), calendar: calendar), 0)
        XCTAssertTrue(WearMath.sessions(on: day, in: [session], calendar: calendar).isEmpty)
        let previous = calendar.date(byAdding: .day, value: -1, to: day)!
        XCTAssertEqual(WearMath.worn(sessions: [session], day: previous, now: day, calendar: calendar), WearMath.hour)
    }

    func testWornPlusRemainingUsesWholeMinutes() {
        let calendar = utc
        let day = calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 1, day: 1))!
        let start = WearMath.milliseconds(day)
        var document = AlignDocument.fresh(now: day, calendar: calendar)
        document.settings.dailyGoalMinutes = 1320
        document.sessions = [WearSession(id: "a", start: start, end: start + 20 * WearMath.hour + 21 * WearMath.minute + 30_000, extras: [:])]
        let stats = WearMath.today(document, now: day.addingTimeInterval(21 * 3600), calendar: calendar)
        XCTAssertEqual(WearMath.minutes(stats.worn), 20 * 60 + 21)
        XCTAssertEqual(WearMath.minutes(stats.remaining), 99)
        XCTAssertEqual(WearMath.compactDuration(stats.worn), "20h 21m")
        XCTAssertEqual(WearMath.compactDuration(stats.remaining), "1h 39m")
    }

    func testDSTDayStillCountsCalendarDaysLeft() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        let start = calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 3, day: 6, hour: 12))!
        let end = calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 3, day: 13, hour: 12))!
        let tray = AlignerTray(id: "dst", number: 1, startedAt: WearMath.milliseconds(start), expectedEnd: WearMath.milliseconds(end), extras: [:])
        let now = calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 3, day: 10, hour: 9))!
        XCTAssertEqual(WearMath.daysLeft(tray: tray, now: now, calendar: calendar), 3)
    }

    func testNextTrayClosesPreviousAndUsesCalendarWeek() {
        let calendar = utc
        let now = calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 6, day: 1, hour: 15))!
        var document = AlignDocument.fresh(now: now, calendar: calendar)
        AlignMutations.nextTray(&document, now: now, calendar: calendar)
        XCTAssertEqual(document.trays.count, 2)
        XCTAssertEqual(document.trays[0].expectedEnd, WearMath.milliseconds(now))
        let expected = WearMath.milliseconds(calendar.date(byAdding: .day, value: 7, to: now)!)
        XCTAssertEqual(document.trays[1].expectedEnd, expected)
    }

    func testOLEDExportsAsDarkAndImportKeepsStyle() throws {
        var document = AlignDocument.fresh()
        document.settings.darkMode = "oled"
        document.onboardingCompleted = true
        let exported = String(decoding: document.exportData(), as: UTF8.self)
        XCTAssertTrue(exported.contains("\"darkMode\": \"dark\""))
        XCTAssertFalse(exported.contains("oled"))
        let parsed = try AlignDocument.parse(document.exportData())
        XCTAssertEqual(parsed.settings.darkMode, "dark")
    }

    func testUIStylePersistsOutsideBackup() {
        let suite = "openalign.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        UIPreferences.store = defaults
        UIPreferences.style = .modern
        UIPreferences.appearance = .oled
        XCTAssertEqual(UIPreferences.style, .modern)
        XCTAssertEqual(UIPreferences.resolvedAppearance(documentMode: "dark"), .oled)
        UIPreferences.store = .standard
    }

    func testEveryCopyKeyHasEnglishAndSpanish() {
        for key in Copy.Key.allCases {
            XCTAssertNotNil(Copy.english[key], "missing English \(key.rawValue)")
            XCTAssertNotNil(Copy.spanish[key], "missing Spanish \(key.rawValue)")
            XCTAssertFalse((Copy.spanish[key] ?? "").isEmpty)
        }
        XCTAssertEqual(Copy(language: "es").text(.uiStyle), "Interfaz")
        XCTAssertEqual(Copy(language: "es").text(.calendar), "Calendario de alineadores")
        XCTAssertEqual(Copy(language: "es").text(.projected), "Previsto")
        XCTAssertEqual(Copy(language: "es").text(.oled), "OLED")
    }

    func testRepairClosesOpenSessionWhenOut() {
        var document = AlignDocument.fresh()
        document.currentState = "out"
        document.sessions = [WearSession(id: "open", start: 10, end: nil, extras: [:])]
        document.lastTransition = 50
        let repaired = document.repaired(now: Date(timeIntervalSince1970: 1))
        XCTAssertEqual(repaired.sessions.first?.end, 50)
    }
}
