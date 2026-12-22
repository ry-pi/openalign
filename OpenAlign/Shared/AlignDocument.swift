import Foundation

struct WearSession: Equatable, Identifiable {
    var id: String
    var start: Int64
    var end: Int64?
    var extras: [String: JSONValue]

    var isOpen: Bool { end == nil }

    func json() -> JSONValue {
        var fields: [String: JSONValue] = [
            "id": .string(id),
            "start": .int(start)
        ]
        if let end {
            fields["end"] = .int(end)
        }
        for (key, value) in extras where fields[key] == nil {
            fields[key] = value
        }
        return .object(fields)
    }

    static func parse(_ value: JSONValue) -> WearSession? {
        guard let fields = value.objectValue,
              let id = fields["id"]?.stringValue,
              let start = fields["start"]?.intValue else { return nil }
        var extras = fields
        extras.removeValue(forKey: "id")
        extras.removeValue(forKey: "start")
        extras.removeValue(forKey: "end")
        let end = fields["end"]?.intValue
        return WearSession(id: id, start: start, end: end, extras: extras)
    }
}

struct AlignerTray: Equatable, Identifiable {
    var id: String
    var number: Int
    var startedAt: Int64
    var expectedEnd: Int64
    var extras: [String: JSONValue]

    func json() -> JSONValue {
        var fields: [String: JSONValue] = [
            "id": .string(id),
            "number": .int(Int64(number)),
            "startedAt": .int(startedAt),
            "expectedEnd": .int(expectedEnd)
        ]
        for (key, value) in extras where fields[key] == nil {
            fields[key] = value
        }
        return .object(fields)
    }

    static func parse(_ value: JSONValue) -> AlignerTray? {
        guard let fields = value.objectValue,
              let id = fields["id"]?.stringValue,
              let number = fields["number"]?.intValue,
              let startedAt = fields["startedAt"]?.intValue,
              let expectedEnd = fields["expectedEnd"]?.intValue else { return nil }
        var extras = fields
        for key in ["id", "number", "startedAt", "expectedEnd"] {
            extras.removeValue(forKey: key)
        }
        return AlignerTray(id: id, number: Int(number), startedAt: startedAt, expectedEnd: expectedEnd, extras: extras)
    }
}

struct AlignSettings: Equatable {
    var reminderMinutes: Int
    var dailyGoalMinutes: Int
    var use24HourClock: Bool
    var darkMode: String
    var language: String
    var extras: [String: JSONValue]

    static let defaults = AlignSettings(
        reminderMinutes: 45,
        dailyGoalMinutes: 1320,
        use24HourClock: false,
        darkMode: "system",
        language: "en",
        extras: [:]
    )

    func json() -> JSONValue {
        var fields: [String: JSONValue] = [
            "reminderMinutes": .int(Int64(reminderMinutes)),
            "dailyGoalMinutes": .int(Int64(dailyGoalMinutes)),
            "use24HourClock": .bool(use24HourClock),
            "darkMode": .string(darkMode),
            "language": .string(language)
        ]
        for (key, value) in extras where fields[key] == nil {
            fields[key] = value
        }
        return .object(fields)
    }

    static func parse(_ value: JSONValue) -> AlignSettings? {
        guard let fields = value.objectValue else { return nil }
        var settings = AlignSettings.defaults
        if let minutes = fields["reminderMinutes"]?.intValue { settings.reminderMinutes = Int(minutes) }
        if let minutes = fields["dailyGoalMinutes"]?.intValue { settings.dailyGoalMinutes = Int(minutes) }
        if let flag = fields["use24HourClock"]?.boolValue { settings.use24HourClock = flag }
        if let mode = fields["darkMode"]?.stringValue { settings.darkMode = mode }
        if let language = fields["language"]?.stringValue { settings.language = language }
        var extras = fields
        for key in AlignJSON.settingsKeys {
            extras.removeValue(forKey: key)
        }
        settings.extras = extras
        return settings
    }
}

struct AlignDocument: Equatable {
    var currentState: String
    var lastTransition: Int64
    var sessions: [WearSession]
    var trays: [AlignerTray]
    var settings: AlignSettings
    var onboardingCompleted: Bool
    var extras: [String: JSONValue]

    var isWearing: Bool { currentState == "wearing" }

    static func fresh(now: Date = Date(), calendar: Calendar = .current) -> AlignDocument {
        let stamp = WearMath.milliseconds(now)
        let end = calendar.date(byAdding: .day, value: 7, to: now) ?? now.addingTimeInterval(TimeInterval(WearMath.week) / 1000)
        let tray = AlignerTray(
            id: "initial-tray",
            number: 1,
            startedAt: stamp,
            expectedEnd: WearMath.milliseconds(end),
            extras: [:]
        )
        return AlignDocument(
            currentState: "out",
            lastTransition: stamp,
            sessions: [],
            trays: [tray],
            settings: .defaults,
            onboardingCompleted: false,
            extras: [:]
        )
    }

    func json() -> JSONValue {
        var fields: [String: JSONValue] = [
            "currentState": .string(currentState),
            "lastTransition": .int(lastTransition),
            "sessions": .array(sessions.map { $0.json() }),
            "trays": .array(trays.map { $0.json() }),
            "settings": settings.json(),
            "onboardingCompleted": .bool(onboardingCompleted)
        ]
        for (key, value) in extras where fields[key] == nil {
            fields[key] = value
        }
        return .object(fields)
    }

    func exportData() -> Data {
        var copy = self
        if copy.settings.darkMode == "oled" {
            copy.settings.darkMode = "dark"
        }
        let text = copy.json().pretty(preferredKeys: AlignJSON.documentKeys) + "\n"
        return Data(text.utf8)
    }

    /// Close impossible open-session states without inventing wear time.
    func repaired(now: Date = Date()) -> AlignDocument {
        var next = self
        let stamp = WearMath.milliseconds(now)
        let opens = next.sessions.indices.filter { next.sessions[$0].end == nil }
        if next.currentState == "out" {
            for index in opens {
                next.sessions[index].end = max(next.lastTransition, next.sessions[index].start)
            }
        } else if next.currentState == "wearing", opens.count > 1 {
            let keep = opens.max { next.sessions[$0].start < next.sessions[$1].start } ?? opens[0]
            for index in opens where index != keep {
                let closeAt = min(stamp, next.sessions[keep].start)
                next.sessions[index].end = max(closeAt, next.sessions[index].start)
            }
        }
        next.sessions = next.sessions.map { session in
            guard let end = session.end, end < session.start else { return session }
            var fixed = session
            fixed.end = session.start
            return fixed
        }
        if next.settings.darkMode == "oled" {
            next.settings.darkMode = "dark"
        }
        return next
    }

    static func parse(_ data: Data) throws -> AlignDocument {
        let value = try JSONValue.parse(data)
        guard let document = parse(value) else {
            throw AlignImportError.invalid
        }
        return document
    }

    static func parse(_ value: JSONValue) -> AlignDocument? {
        guard let fields = value.objectValue,
              let state = fields["currentState"]?.stringValue,
              let sessionsValue = fields["sessions"]?.arrayValue,
              let traysValue = fields["trays"]?.arrayValue,
              let settingsValue = fields["settings"],
              let settings = AlignSettings.parse(settingsValue) else { return nil }
        let sessions = sessionsValue.compactMap(WearSession.parse)
        let trays = traysValue.compactMap(AlignerTray.parse)
        guard sessions.count == sessionsValue.count, trays.count == traysValue.count else { return nil }
        let transition = fields["lastTransition"]?.intValue ?? WearMath.milliseconds(Date())
        let onboarded = fields["onboardingCompleted"]?.boolValue ?? false
        var extras = fields
        for key in AlignJSON.documentKeys {
            extras.removeValue(forKey: key)
        }
        return AlignDocument(
            currentState: state,
            lastTransition: transition,
            sessions: sessions,
            trays: trays,
            settings: settings,
            onboardingCompleted: onboarded,
            extras: extras
        )
    }
}

enum AlignImportError: Error {
    case invalid
}

enum AlignIDs {
    static func make(length: Int = 7) -> String {
        let alphabet = Array("0123456789abcdefghijklmnopqrstuvwxyz")
        return String((0..<length).map { _ in alphabet.randomElement()! })
    }
}
