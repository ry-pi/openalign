import XCTest
@testable import OpenAlign

final class RoundTripTests: XCTestCase {
    func testFixtureRoundTrip() throws {
        let url = try XCTUnwrap(Bundle(for: RoundTripTests.self).url(forResource: "aligntrack-export", withExtension: "json"))
        let data = try Data(contentsOf: url)
        let document = try AlignDocument.parse(data)
        XCTAssertEqual(document.currentState, "wearing")
        XCTAssertEqual(document.lastTransition, 1_797_213_600_000)
        XCTAssertEqual(document.sessions.count, 233)
        XCTAssertEqual(document.trays.count, 14)
        XCTAssertEqual(document.trays.last?.number, 14)
        XCTAssertEqual(document.settings.reminderMinutes, 45)
        XCTAssertEqual(document.settings.dailyGoalMinutes, 1320)
        XCTAssertFalse(document.settings.use24HourClock)
        XCTAssertEqual(document.settings.darkMode, "dark")
        XCTAssertEqual(document.settings.language, "en")
        XCTAssertTrue(document.onboardingCompleted)
        XCTAssertEqual(document.sessions.last?.id, "9i5aimd")
        XCTAssertNil(document.sessions.last?.end)

        let exported = document.exportData()
        let again = try AlignDocument.parse(exported)
        XCTAssertEqual(document, again)

        let text = String(decoding: exported, as: UTF8.self)
        let marker = "\"id\": \"9i5aimd\""
        let range = try XCTUnwrap(text.range(of: marker))
        let tail = text[range.upperBound...]
        let close = try XCTUnwrap(tail.firstIndex(of: "}"))
        XCTAssertFalse(tail[..<close].contains("end"))
        XCTAssertFalse(text.contains("1797213600000.0"))
    }

    func testUnknownKeysSurvive() throws {
        let url = try XCTUnwrap(Bundle(for: RoundTripTests.self).url(forResource: "aligntrack-export", withExtension: "json"))
        var document = try AlignDocument.parse(Data(contentsOf: url))
        document.extras["clinic"] = .string("keep")
        document.sessions[0].extras["note"] = .string("hello")
        document.settings.extras["custom"] = .int(3)
        document.trays[0].extras["source"] = .string("import")
        let again = try AlignDocument.parse(document.exportData())
        XCTAssertEqual(again.extras["clinic"], .string("keep"))
        XCTAssertEqual(again.sessions[0].extras["note"], .string("hello"))
        XCTAssertEqual(again.settings.extras["custom"], .int(3))
        XCTAssertEqual(again.trays[0].extras["source"], .string("import"))
        XCTAssertEqual(again.sessions.count, document.sessions.count)
    }

    func testInvalidBackupRejected() {
        XCTAssertThrowsError(try AlignDocument.parse(Data("{}".utf8)))
        XCTAssertThrowsError(try AlignDocument.parse(Data("[]".utf8)))
    }

    func testMissingSettingsFilledFromDefaults() throws {
        let raw = """
        {"currentState":"out","lastTransition":10,"sessions":[],"trays":[],"settings":{"dailyGoalMinutes":1200}}
        """
        let document = try AlignDocument.parse(Data(raw.utf8))
        XCTAssertEqual(document.settings.dailyGoalMinutes, 1200)
        XCTAssertEqual(document.settings.reminderMinutes, 45)
        XCTAssertEqual(document.settings.language, "en")
        XCTAssertEqual(document.settings.darkMode, "system")
        XCTAssertFalse(document.settings.use24HourClock)
    }
}

final class WearMathTests: XCTestCase {
    private var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    func testCardAndShortDurations() {
        XCTAssertEqual(WearMath.cardDuration(20 * WearMath.hour + 21 * WearMath.minute), "20hrs 21mins")
        XCTAssertEqual(WearMath.cardDuration(1 * WearMath.hour + 38 * WearMath.minute), "1hrs 38mins")
        XCTAssertEqual(WearMath.cardDuration(28 * WearMath.minute), "28mins")
        XCTAssertEqual(WearMath.cardDuration(2 * WearMath.hour), "2hrs")
        XCTAssertEqual(WearMath.cardDuration(0), "0 mins")
        XCTAssertEqual(WearMath.shortDuration(21 * WearMath.hour + 40 * WearMath.minute), "21h 40m")
        XCTAssertEqual(WearMath.compactDuration(20 * WearMath.hour + 21 * WearMath.minute), "20h 21m")
        XCTAssertEqual(WearMath.compactDuration(28 * WearMath.minute), "28m")
        XCTAssertEqual(WearMath.clock(3_661_000), "01:01:01")
    }

    func testPercentMatchesScreenshot() {
        let worn = 20 * WearMath.hour + 21 * WearMath.minute
        XCTAssertEqual(WearMath.percent(worn: worn, goalMinutes: 1320), 93)
    }

    func testTodayBudget() {
        let calendar = utc
        let day = calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 1, day: 1))!
        let start = WearMath.milliseconds(day)
        var document = AlignDocument.fresh(now: day, calendar: calendar)
        document.settings.dailyGoalMinutes = 1320
        document.sessions = [WearSession(id: "a", start: start, end: start + 2 * WearMath.hour, extras: [:])]
        let now = day.addingTimeInterval(3 * 3600)
        let stats = WearMath.today(document, now: now, calendar: calendar)
        XCTAssertEqual(stats.worn, 2 * WearMath.hour)
        XCTAssertEqual(stats.out, WearMath.hour)
        XCTAssertEqual(stats.budgetLeft, WearMath.hour)
        XCTAssertFalse(stats.over)
        XCTAssertEqual(stats.remaining, 20 * WearMath.hour)
    }

    func testGoalRemainingIsNeverNegative() {
        let calendar = utc
        let day = calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 1, day: 1))!
        let start = WearMath.milliseconds(day)
        var document = AlignDocument.fresh(now: day, calendar: calendar)
        document.settings.dailyGoalMinutes = 1320
        document.sessions = [WearSession(id: "a", start: start, end: start + 23 * WearMath.hour, extras: [:])]
        let stats = WearMath.today(document, now: day.addingTimeInterval(23 * 3600), calendar: calendar)
        XCTAssertEqual(stats.remaining, 0)
        XCTAssertGreaterThan(stats.worn, stats.goal)
    }

    func testOutBudgetOver() {
        let calendar = utc
        let day = calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 1, day: 1))!
        let start = WearMath.milliseconds(day)
        var document = AlignDocument.fresh(now: day, calendar: calendar)
        document.settings.dailyGoalMinutes = 1320
        document.sessions = [WearSession(id: "a", start: start, end: start + WearMath.hour, extras: [:])]
        let now = day.addingTimeInterval(4 * 3600)
        let stats = WearMath.today(document, now: now, calendar: calendar)
        XCTAssertEqual(stats.out, 3 * WearMath.hour)
        XCTAssertTrue(stats.over)
        XCTAssertEqual(stats.budgetLeft, -WearMath.hour)
        XCTAssertEqual(WearMath.cardDuration(abs(stats.budgetLeft)), "1hrs")
    }

    func testToggleClosesOpenSession() {
        var document = AlignDocument.fresh(now: Date(timeIntervalSince1970: 1_000))
        let put = Date(timeIntervalSince1970: 1_000)
        AlignMutations.putIn(&document, now: put)
        XCTAssertEqual(document.currentState, "wearing")
        XCTAssertNil(document.sessions.last?.end)
        let before = document.sessions.count
        AlignMutations.putIn(&document, now: put.addingTimeInterval(10))
        XCTAssertEqual(document.sessions.count, before)
        let taken = Date(timeIntervalSince1970: 2_000)
        AlignMutations.takeOut(&document, now: taken)
        XCTAssertEqual(document.currentState, "out")
        XCTAssertEqual(document.sessions.last?.end, WearMath.milliseconds(taken))
        AlignMutations.takeOut(&document, now: taken.addingTimeInterval(10))
        XCTAssertEqual(document.sessions.last?.end, WearMath.milliseconds(taken))
    }

    func testOnboardingBackfillsTwentyTwoHours() {
        let calendar = utc
        let now = calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 6, day: 10, hour: 15))!
        let started = calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 6, day: 8))!
        var document = AlignDocument.fresh(now: now, calendar: calendar)
        AlignMutations.completeOnboarding(
            &document,
            trayNumber: 2,
            startedAt: WearMath.milliseconds(started),
            wearing: true,
            outMinutesToday: 30,
            now: now,
            calendar: calendar
        )
        XCTAssertTrue(document.onboardingCompleted)
        XCTAssertEqual(document.trays.count, 2)
        XCTAssertEqual(document.currentState, "wearing")
        XCTAssertNil(document.sessions.last?.end)
        let mocks = document.sessions.filter { $0.id.hasPrefix("session-mock-") }
        XCTAssertFalse(mocks.isEmpty)
        for session in mocks {
            XCTAssertEqual(session.end! - session.start, 22 * WearMath.hour)
        }
    }

    func testChartIsSevenRollingDaysEndingToday() {
        let calendar = utc
        let now = calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 12, day: 13, hour: 10))!
        let days = WearMath.chartDays(now: now, calendar: calendar)
        XCTAssertEqual(days.count, 7)
        XCTAssertTrue(calendar.isDate(days[0], inSameDayAs: calendar.date(from: DateComponents(timeZone: calendar.timeZone, year: 2026, month: 12, day: 7))!))
        XCTAssertTrue(calendar.isDate(days[6], inSameDayAs: now))
    }
}

final class AppGroupTests: XCTestCase {
    func testSideStoreGroupIsTriedFirst() {
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
        <plist version="1.0"><dict>
        <key>ApplicationIdentifierPrefix</key>
        <array><string>3RXRHWMP6P</string></array>
        <key>Entitlements</key>
        <dict>
        <key>application-identifier</key>
        <string>3RXRHWMP6P.com.local.openalign</string>
        <key>com.apple.security.application-groups</key>
        <array><string>group.com.SideStore.SideStore.3RXRHWMP6P</string></array>
        </dict>
        </dict></plist>
        """
        let ids = AppGroup.candidateIDs(
            provisionData: [Data(xml.utf8)],
            binaryData: [],
            plistGroups: ["group.com.local.openalign"],
            bundleIDs: ["com.local.openalign"],
            knownTeams: []
        )
        XCTAssertEqual(ids.first, "group.com.SideStore.SideStore.3RXRHWMP6P")
        XCTAssertTrue(ids.contains("group.com.local.openalign"))
        XCTAssertTrue(ids.contains("group.com.local.openalign.3RXRHWMP6P"))
        XCTAssertLessThan(ids.firstIndex(of: "group.com.SideStore.SideStore.3RXRHWMP6P")!, ids.firstIndex(of: "group.com.local.openalign")!)
    }

    func testTidyRejectsUnexpandedBuildSettings() {
        XCTAssertNil(AppGroup.tidy("group.com.local.openalign.$(TEAM_ID)"))
        XCTAssertEqual(AppGroup.tidy("group.com.local.openalign"), "group.com.local.openalign")
    }
}
