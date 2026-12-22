import SwiftUI

/// Frozen clock for snapshots. Nil means the live clock and the device calendar.
struct AlignContext: Equatable {
    var now: Date?
    var calendar: Calendar?

    func date(_ live: Date = Date()) -> Date { now ?? live }

    func resolvedCalendar() -> Calendar { calendar ?? .current }
}

private struct AlignContextKey: EnvironmentKey {
    static let defaultValue = AlignContext()
}

private struct SnapshotExpandedKey: EnvironmentKey {
    static let defaultValue = false
}

private struct AppearanceKey: EnvironmentKey {
    static let defaultValue = AppearanceMode.system
}

private struct ModernKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var alignContext: AlignContext {
        get { self[AlignContextKey.self] }
        set { self[AlignContextKey.self] = newValue }
    }

    var snapshotExpanded: Bool {
        get { self[SnapshotExpandedKey.self] }
        set { self[SnapshotExpandedKey.self] = newValue }
    }

    var openAlignAppearance: AppearanceMode {
        get { self[AppearanceKey.self] }
        set { self[AppearanceKey.self] = newValue }
    }

    var openAlignModern: Bool {
        get { self[ModernKey.self] }
        set { self[ModernKey.self] = newValue }
    }
}

struct Palette {
    var scheme: ColorScheme
    var appearance: AppearanceMode = .system
    var modern: Bool = false

    var dark: Bool { scheme == .dark }
    var oled: Bool { appearance == .oled || (!modern && dark) }
    /// Classic AlignTrack dark is OLED black. Modern Dark uses #121214 / #1C1C1E. OLED is pure black with #111113 cards.
    var background: Color {
        if !dark { return modern ? Color(.systemGroupedBackground) : Color(red: 244 / 255, green: 244 / 255, blue: 246 / 255) }
        if modern && !oled { return Self.modernDarkBackground }
        return .black
    }
    var card: Color {
        if !dark { return modern ? Color(.secondarySystemGroupedBackground) : .white }
        if modern && oled { return Self.modernOLEDCard }
        if modern { return Self.modernDarkCard }
        return Self.zinc900
    }
    var field: Color { dark ? .black.opacity(0.35) : Color.black.opacity(0.03) }
    var segment: Color { dark ? Self.zinc950 : Color(red: 0.93, green: 0.93, blue: 0.94) }
    var text: Color { dark ? Self.zinc100 : Color(red: 0.09, green: 0.09, blue: 0.11) }
    var secondary: Color { dark ? Self.zinc400 : Color(white: 0.32) }
    var fieldLabel: Color { dark ? Self.zinc300 : Color(red: 63 / 255, green: 63 / 255, blue: 70 / 255) }
    var muted: Color { dark ? Self.zinc500 : Color(white: 0.55) }
    var line: Color { dark ? Self.zinc800.opacity(0.8) : Color.black.opacity(0.08) }
    var track: Color { dark ? Self.zinc800 : Color(white: 0.90) }
    var takeOutFill: Color { dark ? Self.zinc100 : Color(red: 0.09, green: 0.09, blue: 0.11) }
    var takeOutText: Color { dark ? Color(red: 0.05, green: 0.05, blue: 0.06) : .white }

    static let green = Color(red: 16 / 255, green: 185 / 255, blue: 129 / 255)
    static let orange = Color(red: 249 / 255, green: 115 / 255, blue: 22 / 255)
    static let blue = Color(red: 59 / 255, green: 130 / 255, blue: 246 / 255)
    static let zinc100 = Color(red: 244 / 255, green: 244 / 255, blue: 245 / 255)
    static let zinc300 = Color(red: 212 / 255, green: 212 / 255, blue: 216 / 255)
    static let zinc400 = Color(red: 161 / 255, green: 161 / 255, blue: 170 / 255)
    static let zinc500 = Color(red: 113 / 255, green: 113 / 255, blue: 122 / 255)
    static let zinc800 = Color(red: 39 / 255, green: 39 / 255, blue: 42 / 255)
    static let zinc900 = Color(red: 24 / 255, green: 24 / 255, blue: 27 / 255)
    static let zinc950 = Color(red: 9 / 255, green: 9 / 255, blue: 11 / 255)
    static let modernDarkBackground = Color(red: 18 / 255, green: 18 / 255, blue: 20 / 255)
    static let modernDarkCard = Color(red: 28 / 255, green: 28 / 255, blue: 30 / 255)
    static let modernOLEDCard = Color(red: 17 / 255, green: 17 / 255, blue: 19 / 255)
    static let amber = Color(red: 245 / 255, green: 158 / 255, blue: 11 / 255)
    static let danger = Color(red: 239 / 255, green: 68 / 255, blue: 68 / 255)
}

struct Card<Content: View>: View {
    var palette: Palette
    var padding: CGFloat
    var radius: CGFloat
    var content: Content

    init(palette: Palette, padding: CGFloat = 20, radius: CGFloat = 16, @ViewBuilder content: () -> Content) {
        self.palette = palette
        self.padding = padding
        self.radius = radius
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.card)
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(palette.line, lineWidth: 1)
            )
    }
}

struct SectionLabel: View {
    var text: String
    var palette: Palette

    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .bold))
            .tracking(0.6)
            .textCase(.uppercase)
            .foregroundStyle(palette.muted)
    }
}

struct PageTitle: View {
    var title: String
    var subtitle: String
    var palette: Palette
    var centered = false

    var body: some View {
        VStack(alignment: centered ? .center : .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 24, weight: .bold))
                .tracking(-0.4)
                .foregroundStyle(palette.text)
            Text(subtitle)
                .font(.system(size: 13))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .foregroundStyle(palette.secondary)
                .multilineTextAlignment(centered ? .center : .leading)
        }
        .frame(maxWidth: .infinity, alignment: centered ? .center : .leading)
    }
}
