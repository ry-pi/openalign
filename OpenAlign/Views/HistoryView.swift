import SwiftUI

struct HistoryView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.colorScheme) private var colorScheme
    @State private var selected: Date?

    var body: some View {
        if let selected {
            DayDetailView(day: selected) { self.selected = nil }
        } else {
            history
        }
    }

    private var history: some View {
        let palette = Palette(scheme: colorScheme)
        let copy = model.copy
        return TimelineView(.periodic(from: .now, by: 30)) { context in
            let now = context.date
            let days = WearMath.chartDays(now: now)
            let wears = days.map { WearMath.worn(sessions: model.document.sessions, day: $0, now: now) }
            let average = wears.reduce(0, +) / 7
            let safe = WearMath.isSafe(worn: average)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    PageTitle(title: copy.text(.historyTitle), subtitle: copy.text(.historySubtitle), palette: palette)
                    averageCard(average: average, safe: safe, days: days, wears: wears, now: now, palette: palette, copy: copy)
                    SectionLabel(text: copy.text(.logs), palette: palette)
                    ForEach(WearMath.logDays(now: now), id: \.timeIntervalSince1970) { day in
                        logRow(day: day, now: now, palette: palette, copy: copy)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 16)
            }
        }
    }

    private func averageCard(average: Int64, safe: Bool, days: [Date], wears: [Int64], now: Date, palette: Palette, copy: Copy) -> some View {
        Card(palette: palette) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 6) {
                            Image(systemName: "chart.bar.fill")
                                .font(.system(size: 12))
                            Text(copy.text(.average))
                                .font(.system(size: 11, weight: .bold))
                                .tracking(0.6)
                        }
                        .foregroundStyle(palette.muted)
                        .textCase(.uppercase)
                        Text(WearMath.shortDuration(average))
                            .font(.system(size: 32, weight: .heavy))
                            .foregroundStyle(palette.text)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 6) {
                        Text(copy.text(.status))
                            .font(.system(size: 11, weight: .bold))
                            .tracking(0.6)
                            .textCase(.uppercase)
                            .foregroundStyle(palette.muted)
                        HStack(spacing: 4) {
                            Image(systemName: safe ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                            Text(copy.text(safe ? .safe : .lowWear))
                        }
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(safe ? Palette.green : Palette.orange)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background((safe ? Palette.green : Palette.orange).opacity(0.15))
                        .clipShape(Capsule())
                    }
                }
                Text(copy.text(safe ? .reportSafe : .reportLow))
                    .font(.system(size: 13))
                    .foregroundStyle(palette.muted)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 4)
                    .overlay(alignment: .top) { Rectangle().fill(palette.line).frame(height: 1) }
                chart(days: days, wears: wears, palette: palette, copy: copy)
            }
        }
    }

    private func chart(days: [Date], wears: [Int64], palette: Palette, copy: Copy) -> some View {
        let goal = Double(model.document.settings.dailyGoalMinutes) / 1440
        return VStack(spacing: 6) {
            GeometryReader { geo in
                let plot = geo.size.height
                ZStack(alignment: .bottom) {
                    HStack(alignment: .bottom, spacing: 0) {
                        ForEach(Array(days.enumerated()), id: \.offset) { index, day in
                            let worn = wears[index]
                            Button {
                                selected = day
                            } label: {
                                VStack {
                                    Spacer(minLength: 0)
                                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                                        .fill(barColor(worn))
                                        .frame(width: 18, height: max(4, plot * WearMath.barHeight(worn: worn) / 100))
                                }
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    dashedLine(at: 1 - (20.0 / 24.0), plot: plot, color: Color.red.opacity(0.7), label: copy.text(.minSafe).uppercased(), leading: false, palette: palette)
                    dashedLine(at: 1 - goal, plot: plot, color: palette.muted, label: copy.text(.goal).uppercased(), leading: true, palette: palette)
                }
            }
            .frame(height: 128)
            HStack(spacing: 0) {
                ForEach(days, id: \.timeIntervalSince1970) { day in
                    Text(AlignDates.narrowWeekday(day, language: model.document.settings.language))
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(palette.muted)
                        .frame(maxWidth: .infinity)
                }
            }
        }
    }

    private func dashedLine(at fractionFromTop: Double, plot: CGFloat, color: Color, label: String, leading: Bool, palette: Palette) -> some View {
        GeometryReader { geo in
            let y = min(max(0, fractionFromTop), 1) * geo.size.height
            ZStack(alignment: .topLeading) {
                Path { path in
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: geo.size.width, y: y))
                }
                .stroke(color, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                Text(label)
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(color)
                    .padding(.horizontal, 3)
                    .background(palette.card)
                    .position(x: leading ? 28 : geo.size.width - 52, y: max(8, y))
            }
        }
        .allowsHitTesting(false)
    }

    private func barColor(_ worn: Int64) -> Color {
        if worn <= 0 { return Color(white: 0.25) }
        return WearMath.isSafe(worn: worn) ? Palette.green : Palette.orange
    }

    private func logRow(day: Date, now: Date, palette: Palette, copy: Copy) -> some View {
        let worn = WearMath.worn(sessions: model.document.sessions, day: day, now: now)
        let percent = WearMath.percent(worn: worn, goalMinutes: model.document.settings.dailyGoalMinutes)
        let calendar = Calendar.current
        let title: String = {
            if calendar.isDateInToday(day) { return copy.text(.today) }
            if calendar.isDateInYesterday(day) { return copy.text(.yesterday) }
            return AlignDates.longDay(day, language: model.document.settings.language)
        }()
        let pill = percent >= 100 ? Palette.green : (percent >= 80 ? Palette.blue : Palette.orange)
        return Button {
            selected = day
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(palette.text)
                    Text(worn > 0 ? "\(WearMath.shortDuration(worn)) \(copy.text(.worn))" : copy.text(.noTransitions))
                        .font(.system(size: 13))
                        .foregroundStyle(palette.muted)
                }
                Spacer()
                if worn > 0 {
                    Text("\(percent)%")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(pill)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(pill.opacity(0.15))
                        .clipShape(Capsule())
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(palette.muted)
            }
            .padding(14)
            .background(palette.card)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(palette.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

struct DayDetailView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.colorScheme) private var colorScheme
    var day: Date
    var onBack: () -> Void
    @State private var adding = false
    @State private var addStart = Date()
    @State private var addEnd = Date()
    @State private var addOpen = false
    @State private var editing: String?

    var body: some View {
        let palette = Palette(scheme: colorScheme)
        let copy = model.copy
        let now = Date()
        let worn = WearMath.worn(sessions: model.document.sessions, day: day, now: now)
        let percent = WearMath.percent(worn: worn, goalMinutes: model.document.settings.dailyGoalMinutes)
        let sessions = WearMath.sessions(on: day, in: model.document.sessions)
        let calendar = Calendar.current
        let title: String = {
            if calendar.isDateInToday(day) { return copy.text(.today) }
            if calendar.isDateInYesterday(day) { return copy.text(.yesterday) }
            return AlignDates.longDay(day, language: model.document.settings.language)
        }()
        return ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 12) {
                    Button(action: onBack) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(palette.secondary)
                            .frame(width: 36, height: 36)
                    }
                    .buttonStyle(.plain)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(palette.text)
                        Text(copy.text(.dayDetail))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(palette.muted)
                    }
                }
                Card(palette: palette) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(copy.text(.totalWear))
                                .font(.system(size: 11, weight: .bold))
                                .tracking(0.6)
                                .textCase(.uppercase)
                                .foregroundStyle(palette.muted)
                            Text(WearMath.cardDuration(worn))
                                .font(.system(size: 26, weight: .bold))
                                .foregroundStyle(palette.text)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 4) {
                            Text(copy.text(.status))
                                .font(.system(size: 11, weight: .bold))
                                .tracking(0.6)
                                .textCase(.uppercase)
                                .foregroundStyle(palette.muted)
                            Text("\(percent)%")
                                .font(.system(size: 26, weight: .bold))
                                .foregroundStyle(percent >= 100 ? Palette.green : palette.text)
                        }
                    }
                }
                HStack {
                    HStack(spacing: 6) {
                        Image(systemName: "clock")
                        Text(copy.text(.sessions))
                    }
                    .font(.system(size: 12, weight: .bold))
                    .textCase(.uppercase)
                    .foregroundStyle(palette.muted)
                    Spacer()
                    if !adding {
                        Button {
                            addStart = Date()
                            addEnd = Date().addingTimeInterval(3600)
                            addOpen = false
                            adding = true
                        } label: {
                            Label(copy.text(.addSession), systemImage: "plus")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(Palette.green)
                        }
                        .buttonStyle(.plain)
                    }
                }
                if adding {
                    addForm(palette: palette, copy: copy)
                }
                if sessions.isEmpty && !adding {
                    Text(copy.text(.noTransitions))
                        .font(.system(size: 14))
                        .foregroundStyle(palette.muted)
                        .frame(maxWidth: .infinity)
                        .padding(24)
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(palette.line, style: StrokeStyle(lineWidth: 1, dash: [4, 4])))
                }
                ForEach(sessions) { session in
                    sessionCard(session, palette: palette, copy: copy)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 16)
        }
    }

    private func addForm(palette: Palette, copy: Copy) -> some View {
        Card(palette: palette) {
            VStack(alignment: .leading, spacing: 12) {
                Text(copy.text(.addSession))
                    .font(.system(size: 12, weight: .bold))
                    .textCase(.uppercase)
                    .foregroundStyle(palette.muted)
                timeField(copy.text(.putInTime), selection: $addStart, palette: palette)
                if !addOpen {
                    timeField(copy.text(.tookOutTime), selection: $addEnd, palette: palette)
                }
                Toggle(copy.text(.stillWearing), isOn: $addOpen)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(palette.secondary)
                HStack {
                    Button(copy.text(.cancel)) { adding = false }
                        .foregroundStyle(palette.secondary)
                    Spacer()
                    Button(copy.text(.save)) { saveNew() }
                        .fontWeight(.bold)
                        .foregroundStyle(Palette.green)
                }
            }
        }
    }

    private func sessionCard(_ session: WearSession, palette: Palette, copy: Copy) -> some View {
        let use24 = model.document.settings.use24HourClock
        let duration = (session.end ?? WearMath.milliseconds(Date())) - session.start
        return Card(palette: palette) {
            VStack(alignment: .leading, spacing: 8) {
                if editing == session.id {
                    SessionEditor(session: session, day: day) {
                        editing = nil
                    }
                } else {
                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 6) {
                                Circle().fill(Palette.green).frame(width: 8, height: 8)
                                Text(sessionTime(session.start, use24: use24))
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(palette.text)
                                Text("—")
                                    .foregroundStyle(palette.muted)
                                if let end = session.end {
                                    Text(sessionTime(end, use24: use24))
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(palette.text)
                                } else {
                                    Text(copy.text(.stillWearing))
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundStyle(Palette.green)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(Palette.green.opacity(0.15))
                                        .clipShape(RoundedRectangle(cornerRadius: 6))
                                }
                            }
                            Text("\(copy.text(.wornDuration)): \(WearMath.cardDuration(max(0, duration)))")
                                .font(.system(size: 11, weight: .bold))
                                .textCase(.uppercase)
                                .foregroundStyle(palette.muted)
                        }
                        Spacer()
                        Button { editing = session.id } label: {
                            Image(systemName: "pencil")
                                .foregroundStyle(palette.muted)
                                .frame(width: 32, height: 32)
                        }
                        .buttonStyle(.plain)
                        Button {
                            model.mutate { AlignMutations.deleteSession(&$0, id: session.id, now: Date()) }
                        } label: {
                            Image(systemName: "trash")
                                .foregroundStyle(palette.muted)
                                .frame(width: 32, height: 32)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func sessionTime(_ ms: Int64, use24: Bool) -> String {
        let clock = AlignDates.time(ms, use24: use24)
        if AlignDates.sameDay(ms, as: day) { return clock }
        return "\(AlignDates.shortDay(ms, language: model.document.settings.language)) \(clock)"
    }

    private func timeField(_ title: String, selection: Binding<Date>, palette: Palette) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 11, weight: .bold))
                .textCase(.uppercase)
                .foregroundStyle(palette.muted)
            DatePicker("", selection: selection, displayedComponents: .hourAndMinute)
                .labelsHidden()
                .environment(\.locale, Locale(identifier: model.document.settings.use24HourClock ? "en_GB" : "en_US"))
        }
    }

    private func saveNew() {
        let calendar = Calendar.current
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

struct SessionEditor: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.colorScheme) private var colorScheme
    var session: WearSession
    var day: Date
    var onDone: () -> Void
    @State private var start: Date
    @State private var end: Date
    @State private var open: Bool

    init(session: WearSession, day: Date, onDone: @escaping () -> Void) {
        self.session = session
        self.day = day
        self.onDone = onDone
        _start = State(initialValue: WearMath.date(session.start))
        _end = State(initialValue: WearMath.date(session.end ?? session.start))
        _open = State(initialValue: session.end == nil)
    }

    var body: some View {
        let palette = Palette(scheme: colorScheme)
        let copy = model.copy
        VStack(alignment: .leading, spacing: 12) {
            Text(copy.text(.edit))
                .font(.system(size: 12, weight: .bold))
                .textCase(.uppercase)
                .foregroundStyle(palette.muted)
            DatePicker(copy.text(.putInTime), selection: $start, displayedComponents: .hourAndMinute)
                .environment(\.locale, Locale(identifier: model.document.settings.use24HourClock ? "en_GB" : "en_US"))
            if !open {
                DatePicker(copy.text(.tookOutTime), selection: $end, displayedComponents: .hourAndMinute)
                    .environment(\.locale, Locale(identifier: model.document.settings.use24HourClock ? "en_GB" : "en_US"))
            }
            Toggle(copy.text(.stillWearing), isOn: $open)
            HStack {
                Button(copy.text(.cancel), action: onDone)
                    .foregroundStyle(palette.secondary)
                Spacer()
                Button(copy.text(.save)) { save() }
                    .fontWeight(.bold)
                    .foregroundStyle(Palette.green)
            }
        }
    }

    private func save() {
        let calendar = Calendar.current
        let startMS = apply(start, onto: session.start, calendar: calendar)
        var endMS: Int64? = nil
        if !open {
            endMS = apply(end, onto: session.end ?? session.start, calendar: calendar)
            if let closed = endMS, closed <= startMS {
                endMS = closed + WearMath.day
            }
        }
        model.mutate { AlignMutations.updateSession(&$0, id: session.id, start: startMS, end: endMS) }
        onDone()
    }

    private func apply(_ time: Date, onto original: Int64, calendar: Calendar) -> Int64 {
        let clock = calendar.dateComponents([.hour, .minute], from: time)
        var parts = calendar.dateComponents([.year, .month, .day], from: WearMath.date(original))
        parts.hour = clock.hour
        parts.minute = clock.minute
        parts.second = 0
        return WearMath.milliseconds(calendar.date(from: parts) ?? time)
    }
}
