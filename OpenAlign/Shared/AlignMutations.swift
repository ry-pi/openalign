import Foundation

enum AlignMutations {
    static func putIn(_ document: inout AlignDocument, now: Date) {
        guard document.currentState != "wearing" else { return }
        let stamp = WearMath.milliseconds(now)
        closeOpenSessions(&document, at: stamp)
        document.sessions.append(WearSession(id: AlignIDs.make(), start: stamp, end: nil, extras: [:]))
        document.currentState = "wearing"
        document.lastTransition = stamp
    }

    static func takeOut(_ document: inout AlignDocument, now: Date) {
        guard document.currentState != "out" else { return }
        let stamp = WearMath.milliseconds(now)
        closeOpenSessions(&document, at: stamp)
        document.currentState = "out"
        document.lastTransition = stamp
    }

    static func closeOpenSessions(_ document: inout AlignDocument, at stamp: Int64) {
        document.sessions = document.sessions.map { session in
            guard session.end == nil else { return session }
            var closed = session
            closed.end = max(stamp, session.start)
            return closed
        }
    }

    static func toggle(_ document: inout AlignDocument, now: Date) {
        if document.isWearing {
            takeOut(&document, now: now)
        } else {
            putIn(&document, now: now)
        }
    }

    static func setWearing(_ document: inout AlignDocument, wearing: Bool, now: Date) {
        if wearing {
            putIn(&document, now: now)
        } else {
            takeOut(&document, now: now)
        }
    }

    static func addSession(_ document: inout AlignDocument, start: Int64, end: Int64?) {
        document.sessions.append(WearSession(id: "session-manual-\(AlignIDs.make())", start: start, end: end, extras: [:]))
    }

    static func updateSession(_ document: inout AlignDocument, id: String, start: Int64, end: Int64?) {
        let open = document.sessions.first { $0.end == nil }
        document.sessions = document.sessions.map { session in
            guard session.id == id else { return session }
            var updated = session
            updated.start = start
            updated.end = end
            return updated
        }
        if open?.id == id {
            document.lastTransition = start
        }
    }

    static func deleteSession(_ document: inout AlignDocument, id: String, now: Date) {
        let target = document.sessions.first { $0.id == id }
        document.sessions.removeAll { $0.id == id }
        if target?.end == nil {
            document.currentState = "out"
            document.lastTransition = WearMath.milliseconds(now)
        }
    }

    static func updateTray(_ document: inout AlignDocument, id: String, number: Int, startedAt: Int64, expectedEnd: Int64) {
        let end = max(expectedEnd, startedAt)
        document.trays = document.trays.map { tray in
            guard tray.id == id else { return tray }
            var updated = tray
            updated.number = max(1, number)
            updated.startedAt = startedAt
            updated.expectedEnd = end
            return updated
        }
    }

    static func deleteTray(_ document: inout AlignDocument, id: String) {
        document.trays.removeAll { $0.id == id }
    }

    static func nextTray(_ document: inout AlignDocument, now: Date, calendar: Calendar = .current) {
        let stamp = WearMath.milliseconds(now)
        if let index = document.trays.indices.last {
            if document.trays[index].expectedEnd > stamp {
                document.trays[index].expectedEnd = stamp
            }
        }
        let number = (document.trays.map(\.number).max() ?? 0) + 1
        let endDate = calendar.date(byAdding: .day, value: 7, to: now) ?? now.addingTimeInterval(TimeInterval(WearMath.week) / 1000)
        document.trays.append(AlignerTray(
            id: AlignIDs.make(),
            number: number,
            startedAt: stamp,
            expectedEnd: WearMath.milliseconds(endDate),
            extras: [:]
        ))
    }

    static func completeOnboarding(
        _ document: inout AlignDocument,
        trayNumber: Int,
        startedAt: Int64,
        wearing: Bool,
        outMinutesToday: Int,
        now: Date,
        calendar: Calendar = .current
    ) {
        let stamp = WearMath.milliseconds(now)
        let count = max(1, trayNumber)
        var trays: [AlignerTray] = []
        for number in 1..<count {
            let startDate = calendar.date(byAdding: .day, value: -7 * (count - number), to: WearMath.date(startedAt)) ?? WearMath.date(startedAt)
            let start = WearMath.milliseconds(calendar.startOfDay(for: startDate))
            let end = WearMath.milliseconds(calendar.date(byAdding: .day, value: 7, to: WearMath.date(start)) ?? WearMath.date(start))
            trays.append(AlignerTray(
                id: "tray-\(number)-\(AlignIDs.make(length: 3))",
                number: number,
                startedAt: start,
                expectedEnd: end,
                extras: [:]
            ))
        }
        let currentEnd = WearMath.milliseconds(calendar.date(byAdding: .day, value: 7, to: WearMath.date(startedAt)) ?? WearMath.date(startedAt))
        trays.append(AlignerTray(
            id: "tray-\(count)-\(AlignIDs.make(length: 3))",
            number: count,
            startedAt: startedAt,
            expectedEnd: currentEnd,
            extras: [:]
        ))

        var sessions: [WearSession] = []
        let todayStartDate = calendar.startOfDay(for: now)
        var cursorDate = calendar.startOfDay(for: WearMath.date(trays[0].startedAt))
        while cursorDate < todayStartDate {
            let cursor = WearMath.milliseconds(cursorDate)
            let wearStart = calendar.date(byAdding: .hour, value: 1, to: cursorDate) ?? cursorDate
            let wearEnd = calendar.date(byAdding: .minute, value: 22 * 60, to: wearStart) ?? wearStart
            sessions.append(WearSession(
                id: "session-mock-\(cursor)-\(AlignIDs.make(length: 3))",
                start: WearMath.milliseconds(wearStart),
                end: WearMath.milliseconds(wearEnd),
                extras: [:]
            ))
            cursorDate = calendar.date(byAdding: .day, value: 1, to: cursorDate) ?? cursorDate.addingTimeInterval(86_400)
        }
        let todayStart = WearMath.milliseconds(todayStartDate)
        let elapsed = stamp - todayStart
        let outMS = Int64(outMinutesToday) * WearMath.minute
        let worn = max(0, elapsed - outMS)
        if worn > 0 {
            let start = todayStart + WearMath.hour
            sessions.append(WearSession(
                id: "session-today-worn-\(AlignIDs.make(length: 3))",
                start: start,
                end: start + worn,
                extras: [:]
            ))
        }
        if wearing {
            sessions.append(WearSession(id: "session-active-\(AlignIDs.make(length: 3))", start: stamp, end: nil, extras: [:]))
            document.currentState = "wearing"
        } else {
            document.currentState = "out"
        }
        document.lastTransition = stamp
        document.sessions = sessions
        document.trays = trays
        document.onboardingCompleted = true
    }
}
