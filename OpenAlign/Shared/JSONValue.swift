import Foundation

/// JSON that keeps integers as integers and remembers unknown keys.
enum JSONValue: Equatable {
    case null
    case bool(Bool)
    case int(Int64)
    case double(Double)
    case string(String)
    case array([JSONValue])
    case object([String: JSONValue])

    static func parse(_ data: Data) throws -> JSONValue {
        let object = try JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
        return wrap(object)
    }

    static func wrap(_ object: Any) -> JSONValue {
        switch object {
        case let value as String:
            return .string(value)
        case let value as [Any]:
            return .array(value.map(wrap))
        case let value as [String: Any]:
            return .object(value.mapValues(wrap))
        case is NSNull:
            return .null
        case let number as NSNumber:
            if CFGetTypeID(number) == CFBooleanGetTypeID() {
                return .bool(number.boolValue)
            }
            let double = number.doubleValue
            if double.isFinite,
               double.rounded() == double,
               double <= Double(Int64.max),
               double >= Double(Int64.min) {
                return .int(number.int64Value)
            }
            return .double(double)
        default:
            return .null
        }
    }

    var intValue: Int64? {
        if case .int(let value) = self { return value }
        if case .double(let value) = self, value.rounded() == value { return Int64(value) }
        return nil
    }

    var stringValue: String? {
        if case .string(let value) = self { return value }
        return nil
    }

    var boolValue: Bool? {
        if case .bool(let value) = self { return value }
        return nil
    }

    var objectValue: [String: JSONValue]? {
        if case .object(let value) = self { return value }
        return nil
    }

    var arrayValue: [JSONValue]? {
        if case .array(let value) = self { return value }
        return nil
    }

    func pretty(preferredKeys: [String] = []) -> String {
        pretty(indent: 0, preferredKeys: preferredKeys)
    }

    private func pretty(indent: Int, preferredKeys: [String]) -> String {
        switch self {
        case .null:
            return "null"
        case .bool(let value):
            return value ? "true" : "false"
        case .int(let value):
            return String(value)
        case .double(let value):
            return JSONValue.doubleString(value)
        case .string(let value):
            return JSONValue.quote(value)
        case .array(let values):
            if values.isEmpty { return "[]" }
            let pad = String(repeating: "  ", count: indent)
            let inner = String(repeating: "  ", count: indent + 1)
            let lines = values.map { inner + $0.pretty(indent: indent + 1, preferredKeys: []) }
            return "[\n" + lines.joined(separator: ",\n") + "\n" + pad + "]"
        case .object(let fields):
            if fields.isEmpty { return "{}" }
            let pad = String(repeating: "  ", count: indent)
            let inner = String(repeating: "  ", count: indent + 1)
            let keys = JSONValue.orderedKeys(Array(fields.keys), preferred: preferredKeys)
            let lines = keys.map { key in
                let child = fields[key] ?? .null
                return inner + JSONValue.quote(key) + ": " + child.pretty(indent: indent + 1, preferredKeys: [])
            }
            return "{\n" + lines.joined(separator: ",\n") + "\n" + pad + "}"
        }
    }

    private static func orderedKeys(_ keys: [String], preferred: [String]) -> [String] {
        var seen = Set<String>()
        var ordered: [String] = []
        for key in preferred where keys.contains(key) && !seen.contains(key) {
            ordered.append(key)
            seen.insert(key)
        }
        for key in keys.sorted() where !seen.contains(key) {
            ordered.append(key)
        }
        return ordered
    }

    private static func quote(_ value: String) -> String {
        var out = "\""
        for scalar in value.unicodeScalars {
            switch scalar {
            case "\\":
                out += "\\\\"
            case "\"":
                out += "\\\""
            case "\n":
                out += "\\n"
            case "\r":
                out += "\\r"
            case "\t":
                out += "\\t"
            default:
                if scalar.value < 0x20 {
                    out += String(format: "\\u%04x", scalar.value)
                } else {
                    out.unicodeScalars.append(scalar)
                }
            }
        }
        out += "\""
        return out
    }

    private static func doubleString(_ value: Double) -> String {
        if value.rounded() == value, abs(value) < 1e15 {
            return String(Int64(value))
        }
        return String(value)
    }
}

enum AlignJSON {
    static let documentKeys = ["currentState", "lastTransition", "sessions", "trays", "settings", "onboardingCompleted"]
    static let sessionKeys = ["id", "start", "end"]
    static let trayKeys = ["id", "number", "startedAt", "expectedEnd"]
    static let settingsKeys = ["reminderMinutes", "dailyGoalMinutes", "use24HourClock", "darkMode", "language"]
}
