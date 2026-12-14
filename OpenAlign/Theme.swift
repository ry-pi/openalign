import SwiftUI

struct Palette {
    var scheme: ColorScheme

    var dark: Bool { scheme == .dark }
    var background: Color { dark ? .black : Color(red: 244 / 255, green: 244 / 255, blue: 246 / 255) }
    var card: Color { dark ? Color(red: 28 / 255, green: 28 / 255, blue: 30 / 255) : .white }
    var field: Color { dark ? Color.white.opacity(0.06) : Color.black.opacity(0.04) }
    var segment: Color { dark ? Color(white: 0.07) : Color(red: 0.93, green: 0.93, blue: 0.94) }
    var text: Color { dark ? Color(red: 0.96, green: 0.96, blue: 0.97) : Color(red: 0.09, green: 0.09, blue: 0.11) }
    var secondary: Color { dark ? Color(white: 0.70) : Color(white: 0.32) }
    var muted: Color { dark ? Color(white: 0.48) : Color(white: 0.55) }
    var line: Color { dark ? Color.white.opacity(0.08) : Color.black.opacity(0.06) }
    var track: Color { dark ? Color(white: 0.18) : Color(white: 0.90) }
    var pillText: Color { dark ? .black : .white }
    var takeOutFill: Color { dark ? Color(red: 0.96, green: 0.96, blue: 0.97) : Color(red: 0.09, green: 0.09, blue: 0.11) }
    var takeOutText: Color { dark ? Color(red: 0.05, green: 0.05, blue: 0.06) : .white }

    static let green = Color(red: 16 / 255, green: 185 / 255, blue: 129 / 255)
    static let orange = Color(red: 249 / 255, green: 115 / 255, blue: 22 / 255)
    static let blue = Color(red: 59 / 255, green: 130 / 255, blue: 246 / 255)
}

struct Card<Content: View>: View {
    var palette: Palette
    var content: Content

    init(palette: Palette, @ViewBuilder content: () -> Content) {
        self.palette = palette
        self.content = content()
    }

    var body: some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.card)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(palette.line, lineWidth: 1)
            )
    }
}

struct SectionLabel: View {
    var text: String
    var palette: Palette

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .bold))
            .tracking(0.8)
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
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(palette.text)
            Text(subtitle)
                .font(.system(size: 15))
                .foregroundStyle(palette.secondary)
                .multilineTextAlignment(centered ? .center : .leading)
        }
        .frame(maxWidth: .infinity, alignment: centered ? .center : .leading)
    }
}
