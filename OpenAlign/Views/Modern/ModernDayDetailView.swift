import SwiftUI

struct ModernDayDetailView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.alignContext) private var alignContext
    @Environment(\.openAlignAppearance) private var appearance
    var day: Date
    var onBack: () -> Void
    @State private var adding = false
    @State private var addStart = Date()
    @State private var addEnd = Date()
    @State private var addOpen = false
    @State private var editing: String?

    var body: some View {
        let palette = Palette(scheme: colorScheme, appearance: appearance, modern: true)
        let copy = model.copy
        let now = alignContext.date()
        let calendar = alignContext.resolvedCalendar()
        let worn = WearMath.worn(sessions: model.document.sessions, day: day, now: now, calendar: calendar)
        let sessions = WearMath.sessions(on: day, in: model.document.sessions, calendar: calendar)
        let goal = Int64(model.document.settings.dailyGoalMinutes) * WearMath.minute
        return VStack(spacing: 0) {
            ZStack {
                Text(title(copy: copy, calendar: calendar, now: now))
                    .font(.title2.weight(.semibold))
                    .frame(maxWidth: .infinity)
                HStack {
                    Button(action: onBack) {
                        HStack(spacing: 4) {
                            Image(systemName: "chevron.left")
                            Text(copy.text(.back))
                        }
                        .font(.body.weight(.semibold))
                    }
                    .buttonStyle(.plain)
                    Spacer()
                    Button {
                        addStart = alignContext.date()
                        addEnd = alignContext.date().addingTimeInterval(3600)
                        addOpen = false
                        adding = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Palette.green)
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 8)
            List {
                Section {
                    HStack {
                        Text(copy.text(.totalWear))
                        Spacer()
                        Text(WearMath.compactDuration(worn))
                            .fontWeight(.semibold)
                            .foregroundStyle(worn >= goal ? Palette.green : (worn >= WearMath.minSafe ? Palette.green : Palette.orange))
                    }
                }
                if adding {
                    Section {
                        DatePicker(copy.text(.putInTime), selection: $addStart, displayedComponents: .hourAndMinute)
                        if !addOpen {
                            DatePicker(copy.text(.tookOutTime), selection: $addEnd, displayedComponents: .hourAndMinute)
                        }
                        Toggle(copy.text(.stillWearing), isOn: $addOpen)
                        HStack {
                            Button(copy.text(.cancel)) { adding = false }
                            Spacer()
                            Button(copy.text(.save)) { saveNew() }
                        }
                    }
                }
                Section {
                    if sessions.isEmpty && !adding {
                        Text(copy.text(.noTransitions))
                            .foregroundStyle(.secondary)
                    }
                    ForEach(sessions) { session in
                        sessionRow(session, copy: copy)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .safeAreaPadding(.bottom, 16)
        }
        .background(palette.background)
    }

    private func sessionRow(_ session: WearSession, copy: Copy) -> some View {
        let use24 = model.document.settings.use24HourClock
        let duration = max(0, (session.end ?? WearMath.milliseconds(alignContext.date())) - session.start)
        return Group {
            if editing == session.id {
                SessionEditor(session: session, day: day) { editing = nil }
            } else {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Text(sessionTime(session.start, use24: use24))
                            Text("–")
                                .foregroundStyle(.secondary)
                            if let end = session.end {
                                Text(sessionTime(end, use24: use24))
                            } else {
                                Text(copy.text(.stillWearing))
                                    .foregroundStyle(Palette.green)
                            }
                        }
                        Text(WearMath.compactDuration(duration))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .contentShape(Rectangle())
                .onTapGesture { editing = session.id }
                .contextMenu {
                    Button(copy.text(.edit)) { editing = session.id }
                    Button(copy.text(.delete), role: .destructive) {
                        model.mutate { AlignMutations.deleteSession(&$0, id: session.id, now: alignContext.date()) }
                    }
                }
            }
        }
    }

    private func title(copy: Copy, calendar: Calendar, now: Date) -> String {
        let start = calendar.startOfDay(for: now)
        if calendar.isDate(day, inSameDayAs: start) { return copy.text(.today) }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: start), calendar.isDate(day, inSameDayAs: yesterday) {
            return copy.text(.yesterday)
        }
        return AlignDates.longDay(day, language: model.document.settings.language, calendar: calendar)
    }

    private func sessionTime(_ ms: Int64, use24: Bool) -> String {
        let calendar = alignContext.resolvedCalendar()
        let clock = AlignDates.time(ms, use24: use24, calendar: calendar)
        if AlignDates.sameDay(ms, as: day, calendar: calendar) { return clock }
        return "\(AlignDates.shortDay(ms, language: model.document.settings.language, calendar: calendar)) \(clock)"
    }

    private func saveNew() {
        let calendar = alignContext.resolvedCalendar()
        let start = apply(time: addStart, on: day, calendar: calendar)
        var end: Int64? = addOpen ? nil : apply(time: addEnd, on: day, calendar: calendar)
        if let closed = end, closed <= start {
            end = closed + WearMath.day
        }
        model.mutate { AlignMutations.addSession(&$0, start: start, end: end) }
        adding = false
    }

    private func apply(time: Date, on day: Date, calendar: Calendar) -> Int64 {
        let clock = calendar.dateComponents([.hour, .minute], from: time)
        var parts = calendar.dateComponents([.year, .month, .day], from: day)
        parts.hour = clock.hour
        parts.minute = clock.minute
        parts.second = 0
        return WearMath.milliseconds(calendar.date(from: parts) ?? day)
    }
}
