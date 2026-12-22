import SwiftUI

struct TrayView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.alignContext) private var alignContext
    @State private var editing: String?
    @State private var number = ""
    @State private var start = Date()
    @State private var end = Date()
    @State private var viewingDay: Date?

    var body: some View {
        if let frozen = alignContext.now {
            tray(now: frozen)
        } else {
            TimelineView(.periodic(from: .now, by: 60)) { context in
                tray(now: context.date)
            }
        }
    }

    private func tray(now: Date) -> some View {
        let palette = Palette(scheme: colorScheme)
        let copy = model.copy
        let calendar = alignContext.resolvedCalendar()
        let trays = model.document.trays
        let active = TrayCalendar.activeTray(in: trays)
        let previous = trays.filter { $0.id != active?.id }.reversed()
        if let viewingDay {
            return AnyView(DayDetailView(day: viewingDay) { self.viewingDay = nil })
        }
        return AnyView(VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    PageTitle(title: copy.text(.trayTitle), subtitle: copy.text(.traySubtitle), palette: palette)
                    if let active {
                        activeCard(active, now: now, palette: palette, copy: copy, calendar: calendar)
                    } else {
                        Text(copy.text(.noPrevious))
                            .font(.system(size: 14))
                            .foregroundStyle(palette.muted)
                    }
                    TrayCalendarView(now: now, onEditTray: { beginEdit($0) }, onViewDay: { viewingDay = $0 })
                    if !previous.isEmpty {
                        SectionLabel(text: copy.text(.previousTrays), palette: palette)
                            .padding(.top, 8)
                        ForEach(Array(previous)) { tray in
                            previousRow(tray, palette: palette, copy: copy, calendar: calendar)
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            Button {
                model.mutate { AlignMutations.nextTray(&$0, now: alignContext.date(), calendar: alignContext.resolvedCalendar()) }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "plus")
                        .font(.system(size: 16, weight: .bold))
                    Text(copy.text(.addNextTray))
                        .font(.system(size: 17, weight: .semibold))
                }
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .foregroundStyle(palette.takeOutText)
                .background(palette.takeOutFill)
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 12)
        })
    }

    private func activeCard(_ tray: AlignerTray, now: Date, palette: Palette, copy: Copy, calendar: Calendar) -> some View {
        let days = WearMath.daysLeft(tray: tray, now: now, calendar: calendar)
        let progress = WearMath.trayProgress(tray: tray, now: now)
        let language = model.document.settings.language
        return Card(palette: palette, padding: 24) {
            VStack(alignment: .leading, spacing: 20) {
                if editing == tray.id {
                    editor(title: copy.text(.editingActive), id: tray.id, palette: palette, copy: copy)
                } else {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 6) {
                                Text(copy.text(.activeAligner))
                                    .font(.system(size: 11, weight: .bold))
                                    .tracking(0.6)
                                    .textCase(.uppercase)
                                    .foregroundStyle(palette.muted)
                                Button { beginEdit(tray) } label: {
                                    Image(systemName: "pencil")
                                        .font(.system(size: 13))
                                        .foregroundStyle(palette.muted)
                                }
                                .buttonStyle(.plain)
                            }
                            Text("\(copy.text(.trayNumber)) \(tray.number)")
                                .font(.system(size: 32, weight: .heavy))
                                .foregroundStyle(palette.text)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 6) {
                            Text(copy.text(.timeRemaining))
                                .font(.system(size: 11, weight: .bold))
                                .tracking(0.6)
                                .textCase(.uppercase)
                                .foregroundStyle(palette.muted)
                            Text("\(days) \(days == 1 ? copy.text(.dayLeft) : copy.text(.daysLeft))")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(Palette.green)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Palette.green.opacity(0.15))
                                .clipShape(Capsule())
                        }
                    }
                    HStack(alignment: .top, spacing: 12) {
                        dateColumn(copy.text(.started), AlignDates.trayDate(tray.startedAt, language: language, calendar: calendar), palette)
                        dateColumn(copy.text(.expectedEnd), AlignDates.trayDate(tray.expectedEnd, language: language, calendar: calendar), palette)
                    }
                    .padding(.top, 4)
                    .overlay(alignment: .top) { Rectangle().fill(palette.line).frame(height: 1) }
                    VStack(spacing: 8) {
                        HStack {
                            Text(copy.text(.progress))
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(palette.secondary)
                            Spacer()
                            Text("\(Int((progress * 100).rounded()))%")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(palette.text)
                        }
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(palette.track)
                                Capsule().fill(Palette.green).frame(width: geo.size.width * progress)
                            }
                        }
                        .frame(height: 12)
                    }
                }
            }
        }
    }

    private func dateColumn(_ title: String, _ value: String, _ palette: Palette) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "calendar")
                .font(.system(size: 14))
                .foregroundStyle(palette.muted)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 9, weight: .bold))
                    .tracking(0.2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .textCase(.uppercase)
                    .foregroundStyle(palette.muted)
                Text(value)
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .foregroundStyle(palette.secondary)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func previousRow(_ tray: AlignerTray, palette: Palette, copy: Copy, calendar: Calendar) -> some View {
        let language = model.document.settings.language
        return Card(palette: palette, padding: 14, radius: 12) {
            VStack(alignment: .leading, spacing: 8) {
                if editing == tray.id {
                    editor(title: copy.text(.edit), id: tray.id, palette: palette, copy: copy)
                } else {
                    HStack {
                        Text("\(copy.text(.trayNumber)) \(tray.number)")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(palette.text)
                        Spacer()
                        Text("\(AlignDates.shortDay(tray.startedAt, language: language, calendar: calendar)) – \(AlignDates.shortDay(tray.expectedEnd, language: language, calendar: calendar))")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(palette.muted)
                        Button { beginEdit(tray) } label: {
                            Image(systemName: "pencil")
                                .foregroundStyle(palette.muted)
                                .frame(width: 28, height: 28)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func editor(title: String, id: String, palette: Palette, copy: Copy) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 11, weight: .bold))
                .textCase(.uppercase)
                .foregroundStyle(palette.muted)
            TextField(copy.text(.trayNumber), text: $number)
                .keyboardType(.numberPad)
                .padding(10)
                .background(palette.field)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            DatePicker(copy.text(.started), selection: $start, displayedComponents: .date)
            DatePicker(copy.text(.ends), selection: $end, displayedComponents: .date)
            HStack {
                Button(copy.text(.cancel)) { editing = nil }
                    .foregroundStyle(palette.secondary)
                Spacer()
                Button(copy.text(.save)) { save(id) }
                    .fontWeight(.bold)
                    .foregroundStyle(Palette.green)
            }
        }
    }

    private func beginEdit(_ tray: AlignerTray) {
        number = String(tray.number)
        start = WearMath.date(tray.startedAt)
        end = WearMath.date(tray.expectedEnd)
        editing = tray.id
    }

    private func save(_ id: String) {
        let calendar = alignContext.resolvedCalendar()
        let value = Int(number) ?? 1
        let started = WearMath.milliseconds(calendar.startOfDay(for: start))
        let expected = WearMath.milliseconds(calendar.startOfDay(for: end))
        model.mutate { AlignMutations.updateTray(&$0, id: id, number: max(1, value), startedAt: started, expectedEnd: expected) }
        editing = nil
    }
}
