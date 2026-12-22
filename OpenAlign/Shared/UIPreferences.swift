import Foundation
import SwiftUI

enum UIStyle: String, CaseIterable {
    case openalign
    case modern
}

enum AppearanceMode: String, CaseIterable {
    case light
    case dark
    case oled
    case system

    /// AlignTrack only understands light, dark, and system.
    var alignTrackValue: String {
        switch self {
        case .oled: return "dark"
        default: return rawValue
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .light: return .light
        case .dark, .oled: return .dark
        case .system: return nil
        }
    }

    static func fromAlignTrack(_ value: String) -> AppearanceMode {
        switch value {
        case "light": return .light
        case "dark": return .dark
        case "oled": return .oled
        default: return .system
        }
    }
}

enum UIPreferences {
    static let styleKey = "openalign.uiStyle"
    static let appearanceKey = "openalign.appearance"
    static var store: UserDefaults = .standard

    static var style: UIStyle {
        get { UIStyle(rawValue: store.string(forKey: styleKey) ?? "") ?? .openalign }
        set { store.set(newValue.rawValue, forKey: styleKey) }
    }

    static var appearance: AppearanceMode? {
        get {
            guard let raw = store.string(forKey: appearanceKey) else { return nil }
            return AppearanceMode(rawValue: raw)
        }
        set {
            if let newValue {
                store.set(newValue.rawValue, forKey: appearanceKey)
            } else {
                store.removeObject(forKey: appearanceKey)
            }
        }
    }

    static func resolvedAppearance(documentMode: String) -> AppearanceMode {
        appearance ?? AppearanceMode.fromAlignTrack(documentMode)
    }
}
