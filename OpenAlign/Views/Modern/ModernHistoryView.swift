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
                    chart(days: days, wears: wears, goal: goal, palette: palette)
                        .frame(height: 120)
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
        }
        .background(palette.background)
    }

    private func chart(days: [Date], wears: [Int64], goal: Int64, palette: Palette) -> some View {
        HStack(alignment: .bottom, spacing: 8) {
            ForEach(Array(days.enumerated()), id: \.offset) { index, day in
                let worn = wears[index]
                Button {
                    selected = day
                } label: {
                    VStack(spacing: 6) {
                        Capsule()
                            .fill(barColor(worn, goal: goal, palette: palette))
                            .frame(width: 14, height: max(6, 88 * CGFloat(WearMath.barHeight(worn: worn) / 100)))
                        Text(AlignDates.narrowWeekday(day, language: model.document.settings.language, calendar: calendar))
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                }
                .buttonStyle(.plain)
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
                        .foregroundStyle(.primary)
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
        if worn >= WearMath.minSafe { return Palette.green }
        if worn <= 0 { return .secondary }
        return Palette.orange
    }

    private func barColor(_ worn: Int64, goal: Int64, palette: Palette) -> Color {
        if worn <= 0 { return palette.track }
        return compliance(worn, goal: goal)
    }
}
