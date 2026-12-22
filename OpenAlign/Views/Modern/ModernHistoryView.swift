import SwiftUI

struct ModernHistoryView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.alignContext) private var alignContext
    @Environment(\.openAlignAppearance) private var appearance
    @State private var selected: Date?

    init(initialDay: Date? = nil) {
        _selected = State(initialValue: initialDay)
    }

    private var calendar: Calendar { alignContext.resolvedCalendar() }

    var body: some View {
        if let selected {
            ModernDayDetailView(day: selected) { self.selected = nil }
        } else if let frozen = alignContext.now {
            list(now: frozen)
        } else {
            TimelineView(.periodic(from: .now, by: 30)) { context in
                list(now: context.date)
            }
        }
    }

    private func list(now: Date) -> some View {
        let palette = Palette(scheme: colorScheme, appearance: appearance, modern: true)
        let copy = model.copy
        let days = WearMath.chartDays(now: now, calendar: calendar)
        let wears = days.map { WearMath.worn(sessions: model.document.sessions, day: $0, now: now, calendar: calendar) }
        let average = wears.reduce(0, +) / 7
        let goal = Int64(model.document.settings.dailyGoalMinutes) * WearMath.minute
        return VStack(spacing: 0) {
            ModernHeader(title: copy.text(.history))
            List {
                Section {
                    HStack {
                        Text(copy.text(.average))
                        Spacer()
                        Text(WearMath.compactDuration(average))
                            .fontWeight(.semibold)
                            .foregroundStyle(compliance(average, goal: goal))
                    }
                    chart(days: days, wears: wears, goal: goal, palette: palette, copy: copy)
                        .frame(height: 132)
                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 12, trailing: 16))
                }
                Section {
                    ForEach(WearMath.logDays(now: now, calendar: calendar), id: \.timeIntervalSince1970) { day in
                        logRow(day: day, now: now, goal: goal, copy: copy)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .safeAreaPadding(.bottom, 16)
            .contentMargins(.bottom, 24, for: .scrollContent)
        }
        .background(palette.background)
    }

    private func chart(days: [Date], wears: [Int64], goal: Int64, palette: Palette, copy: Copy) -> some View {
        let goalFraction = min(1, CGFloat(model.document.settings.dailyGoalMinutes) / 1440)
        return VStack(spacing: 8) {
            GeometryReader { geo in
                let height = geo.size.height
                let width = geo.size.width
                let safeY = height * (1 - 20 / 24)
                let goalY = height * (1 - goalFraction)
                ZStack(alignment: .bottom) {
                    HStack(alignment: .bottom, spacing: 8) {
                        ForEach(Array(days.enumerated()), id: \.offset) { index, day in
                            let worn = wears[index]
                            Button {
                                selected = day
                            } label: {
                                Capsule()
                                    .fill(barColor(worn, goal: goal, palette: palette))
                                    .frame(width: 14, height: max(6, height * CGFloat(min(1, Double(worn) / Double(WearMath.day)))))
                                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    Path { path in
                        path.move(to: CGPoint(x: 0, y: safeY))
                        path.addLine(to: CGPoint(x: width, y: safeY))
                    }
                    .stroke(Palette.danger.opacity(0.7), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                    Path { path in
                        path.move(to: CGPoint(x: 0, y: goalY))
                        path.addLine(to: CGPoint(x: width, y: goalY))
                    }
                    .stroke(palette.muted.opacity(0.85), style: StrokeStyle(lineWidth: 1, dash: [2, 3]))
                    Text(copy.text(.minSafe))
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(Palette.danger.opacity(0.85))
                        .position(x: width - 52, y: max(8, safeY - 8))
                    Text(copy.text(.goal))
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(palette.muted)
                        .position(x: 22, y: max(8, goalY - 8))
                }
            }
            HStack(spacing: 8) {
                ForEach(days, id: \.timeIntervalSince1970) { day in
                    Text(AlignDates.narrowWeekday(day, language: model.document.settings.language, calendar: calendar))
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }
        }
    }

    private func logRow(day: Date, now: Date, goal: Int64, copy: Copy) -> some View {
        let worn = WearMath.worn(sessions: model.document.sessions, day: day, now: now, calendar: calendar)
        return Button {
            selected = day
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(dayTitle(day, now: now, copy: copy))
                        .foregroundStyle(paletteLabel)
                    if worn > 0 {
                        Text(WearMath.compactDuration(worn))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                if worn > 0 {
                    Text("\(WearMath.percent(worn: worn, goalMinutes: model.document.settings.dailyGoalMinutes))%")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(compliance(worn, goal: goal))
                }
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
        }
        .buttonStyle(.plain)
    }

    private var paletteLabel: Color {
        colorScheme == .dark ? Color.white : Color.primary
    }

    private func dayTitle(_ day: Date, now: Date, copy: Copy) -> String {
        let start = calendar.startOfDay(for: now)
        if calendar.isDate(day, inSameDayAs: start) { return copy.text(.today) }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: start), calendar.isDate(day, inSameDayAs: yesterday) {
            return copy.text(.yesterday)
        }
        return AlignDates.longDay(day, language: model.document.settings.language, calendar: calendar)
    }

    private func compliance(_ worn: Int64, goal: Int64) -> Color {
        if worn >= goal { return Palette.green }
        if worn >= WearMath.minSafe { return Palette.amber }
        if worn <= 0 { return .secondary }
        return Palette.danger
    }

    private func barColor(_ worn: Int64, goal: Int64, palette: Palette) -> Color {
        if worn <= 0 { return palette.track }
        return compliance(worn, goal: goal)
    }
}
