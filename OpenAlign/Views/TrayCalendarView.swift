import SwiftUI

struct TrayCalendarView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.alignContext) private var alignContext
    @Environment(\.openAlignAppearance) private var appearance
    @Environment(\.openAlignModern) private var modern
    var now: Date
    var onEditTray: (AlignerTray) -> Void
    var onViewDay: (Date) -> Void
    @State private var month: Date?
    @State private var selected: Date?

    private var calendar: Calendar { alignContext.resolvedCalendar() }

    var body: some View {
        let palette = Palette(scheme: colorScheme, appearance: appearance, modern: modern)
        let copy = model.copy
        let months = TrayCalendar.months(trays: model.document.trays, now: now, calendar: calendar)
        let current = month ?? TrayCalendar.monthStart(now, calendar: calendar)
        let days = TrayCalendar.grid(
            month: current,
            trays: model.document.trays,
            sessions: model.document.sessions,
            now: now,
            calendar: calendar
        )
        VStack(alignment: .leading, spacing: modern ? 10 : 12) {
            HStack {
                if !modern {
                    SectionLabel(text: copy.text(.calendar), palette: palette)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                } else {
                    Text(copy.text(.calendar))
                        .font(.headline)
                        .lineLimit(1)
                }
                Spacer()
                Button {
                    shiftMonth(-1, months: months, current: current)
                } label: {
                    Image(systemName: "chevron.left")
                        .frame(width: 36, height: 36)
                }
                .buttonStyle(.plain)
                .disabled(months.first.map { current <= $0 } ?? true)
                Text(monthTitle(current))
                    .font(.system(size: modern ? 15 : 14, weight: .semibold))
                    .foregroundStyle(palette.text)
                    .frame(minWidth: 120)
                Button {
                    shiftMonth(1, months: months, current: current)
                } label: {
                    Image(systemName: "chevron.right")
                        .frame(width: 36, height: 36)
                }
                .buttonStyle(.plain)
                .disabled(months.last.map { current >= $0 } ?? true)
            }
            .foregroundStyle(palette.secondary)

            weekdayHeader(palette)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 4) {
                ForEach(days) { day in
                    dayCell(day, palette: palette, copy: copy)
                }
            }
            legend(palette, copy)
        }
        .padding(modern ? 0 : 16)
        .background(modern ? Color.clear : palette.card)
        .clipShape(RoundedRectangle(cornerRadius: modern ? 0 : 16, style: .continuous))
        .overlay {
            if !modern {
                RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(palette.line, lineWidth: 1)
            }
        }
        .sheet(item: Binding(
            get: { selected.map(DayPick.init) },
            set: { selected = $0?.date }
        )) { pick in
            daySheet(pick.date, palette: palette, copy: copy)
                .presentationDetents([.medium])
        }
        .onAppear {
            if month == nil { month = TrayCalendar.monthStart(now, calendar: calendar) }
        }
    }

    private func weekdayHeader(_ palette: Palette) -> some View {
        let symbols = calendar.veryShortWeekdaySymbols
        let start = calendar.firstWeekday - 1
        let ordered = Array(symbols[start...] + symbols[..<start])
        return HStack(spacing: 4) {
            ForEach(Array(ordered.enumerated()), id: \.offset) { _, symbol in
                Text(symbol.uppercased())
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(palette.muted)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private func dayCell(_ day: TrayDay, palette: Palette, copy: Copy) -> some View {
        let fill = cellFill(day, palette: palette)
        return Button {
            selected = day.date
        } label: {
            VStack(spacing: 3) {
                Text("\(calendar.component(.day, from: day.date))")
                    .font(.system(size: 14, weight: day.isToday ? .bold : .medium))
                    .foregroundStyle(day.inMonth ? palette.text : palette.secondary)
                if let tray = day.tray {
                    Text("\(tray.number)")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(trayNumberColor(day, palette: palette))
                } else {
                    Text(" ")
                        .font(.system(size: 11, weight: .bold))
                }
            }
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(fill)
            .overlay(alignment: .topTrailing) {
                if day.isSwitch {
                    Circle()
                        .fill(palette.text.opacity(0.85))
                        .frame(width: 6, height: 6)
                        .padding(4)
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .stroke(day.isToday ? Palette.green : Color.clear, lineWidth: 2)
            }
            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            .opacity(day.inMonth ? (day.isPast && !day.isToday ? 0.88 : 1) : 0.55)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibility(day, copy: copy))
    }

    private func trayNumberColor(_ day: TrayDay, palette: Palette) -> Color {
        if day.isProjected { return palette.secondary }
        return palette.dark ? Color.white.opacity(0.92) : Color.white
    }

    private func cellFill(_ day: TrayDay, palette: Palette) -> Color {
        guard let tray = day.tray else { return palette.track.opacity(day.inMonth ? 0.55 : 0.25) }
        let color = trayColor(tray.number)
        if day.isProjected { return color.opacity(0.32) }
        if day.isActive { return color.opacity(0.78) }
        return color.opacity(0.62)
    }

    private func legend(_ palette: Palette, _ copy: Copy) -> some View {
        HStack(spacing: 12) {
            HStack(spacing: 4) {
                RoundedRectangle(cornerRadius: 3)
                    .stroke(Palette.green, lineWidth: 2)
                    .frame(width: 10, height: 10)
                Text(copy.text(.today))
            }
            HStack(spacing: 4) {
                Circle().fill(palette.text.opacity(0.85)).frame(width: 6, height: 6)
                Text(copy.text(.switchDay))
            }
            HStack(spacing: 4) {
                RoundedRectangle(cornerRadius: 3)
                    .fill(trayColor(1).opacity(palette.dark ? 0.55 : 0.7))
                    .frame(width: 10, height: 10)
                Text(copy.text(.projected))
            }
        }
        .font(.system(size: 11))
        .foregroundStyle(palette.muted)
    }

    private func legendDot(_ color: Color, _ title: String, _ palette: Palette) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(title)
        }
    }

    private func daySheet(_ date: Date, palette: Palette, copy: Copy) -> some View {
        let covering = TrayCalendar.coveringTrays(on: date, in: model.document.trays, calendar: calendar)
        let owner = covering.last
        let worn = WearMath.worn(sessions: model.document.sessions, day: date, now: now, calendar: calendar)
        return NavigationStack {
            List {
                Section {
                    Text(AlignDates.longDay(date, language: model.document.settings.language, calendar: calendar))
                    if let owner {
                        Text("\(copy.text(.trayNumber)) \(owner.number)")
                        if covering.count > 1 {
                            Text(copy.text(.switchDay))
                        }
                    } else {
                        Text(copy.text(.gap))
                    }
                    Text("\(copy.text(.wearLogged)): \(duration(worn))")
                }
                if let owner {
                    Button(copy.text(.editTray)) {
                        selected = nil
                        onEditTray(owner)
                    }
                }
                Button(copy.text(.viewSessions)) {
                    selected = nil
                    onViewDay(date)
                }
            }
            .navigationTitle(copy.text(.calendar))
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func duration(_ ms: Int64) -> String {
        modern ? WearMath.compactDuration(ms) : WearMath.cardDuration(ms)
    }

    private func monthTitle(_ date: Date) -> String {
        AlignDates.formatter(language: model.document.settings.language, format: "MMMM yyyy", calendar: calendar).string(from: date)
    }

    private func shiftMonth(_ delta: Int, months: [Date], current: Date) {
        guard let next = calendar.date(byAdding: .month, value: delta, to: current) else { return }
        if let first = months.first, next < first { return }
        if let last = months.last, next > last { return }
        month = TrayCalendar.monthStart(next, calendar: calendar)
    }

    private func accessibility(_ day: TrayDay, copy: Copy) -> String {
        var parts = [AlignDates.longDay(day.date, language: model.document.settings.language, calendar: calendar)]
        if let tray = day.tray {
            parts.append("\(copy.text(.trayNumber)) \(tray.number)")
        } else {
            parts.append(copy.text(.noTray))
        }
        if day.isToday { parts.append(copy.text(.today)) }
        if day.isSwitch { parts.append(copy.text(.switchDay)) }
        if day.isProjected { parts.append(copy.text(.projected)) }
        return parts.joined(separator: ", ")
    }
}

func trayColor(_ number: Int) -> Color {
    let colors: [Color] = [
        Color(red: 72 / 255, green: 112 / 255, blue: 98 / 255),
        Color(red: 78 / 255, green: 98 / 255, blue: 118 / 255),
        Color(red: 118 / 255, green: 104 / 255, blue: 82 / 255),
        Color(red: 96 / 255, green: 90 / 255, blue: 112 / 255),
        Color(red: 74 / 255, green: 108 / 255, blue: 112 / 255),
        Color(red: 112 / 255, green: 90 / 255, blue: 92 / 255),
        Color(red: 90 / 255, green: 100 / 255, blue: 78 / 255),
        Color(red: 100 / 255, green: 92 / 255, blue: 108 / 255)
    ]
    let index = max(0, number - 1) % colors.count
    return colors[index]
}

private struct DayPick: Identifiable {
    var date: Date
    var id: TimeInterval { date.timeIntervalSince1970 }
}
