import SwiftUI

struct ModernTrayView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.alignContext) private var alignContext
    @Environment(\.openAlignAppearance) private var appearance
    @State private var editing: AlignerTray?
    @State private var number = ""
    @State private var start = Date()
    @State private var end = Date()
    @State private var viewingDay: Date?

    var body: some View {
        if let viewingDay {
            ModernDayDetailView(day: viewingDay) { self.viewingDay = nil }
        } else if let frozen = alignContext.now {
            tray(now: frozen)
        } else {
            TimelineView(.periodic(from: .now, by: 60)) { context in
                tray(now: context.date)
            }
        }
    }

    private func tray(now: Date) -> some View {
        let palette = Palette(scheme: colorScheme, appearance: appearance, modern: true)
        let copy = model.copy
        let calendar = alignContext.resolvedCalendar()
        let trays = model.document.trays
        let active = TrayCalendar.activeTray(in: trays)
        let previous = trays.filter { $0.id != active?.id }.reversed()
        return VStack(spacing: 0) {
            ModernHeader(title: copy.text(.tray)) {
                Button {
                    model.mutate { AlignMutations.nextTray(&$0, now: alignContext.date(), calendar: calendar) }
                } label: {
                    Image(systemName: "plus")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Palette.green)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(copy.text(.addNextTray))
            }
            List {
                if let active {
                    Section {
                        Button {
                            beginEdit(active)
                        } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text("\(copy.text(.trayNumber)) \(active.number)")
                                        .font(.title3.weight(.semibold))
                                        .foregroundStyle(labelColor)
                                    Spacer()
                                    let days = WearMath.daysLeft(tray: active, now: now, calendar: calendar)
                                    Text("\(days) \(days == 1 ? copy.text(.dayLeft) : copy.text(.daysLeft))")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(Palette.green)
                                }
                                ProgressView(value: WearMath.trayProgress(tray: active, now: now))
                                    .tint(Palette.green)
                                HStack {
                                    Text(AlignDates.trayDate(active.startedAt, language: model.document.settings.language, calendar: calendar))
                                    Spacer()
                                    Text(AlignDates.trayDate(active.expectedEnd, language: model.document.settings.language, calendar: calendar))
                                }
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            }
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            Button(copy.text(.edit)) { beginEdit(active) }
                            Button(copy.text(.delete), role: .destructive) {
                                model.mutate { AlignMutations.deleteTray(&$0, id: active.id) }
                            }
                        }
                    }
                }
                Section {
                    TrayCalendarView(now: now, onEditTray: { beginEdit($0) }, onViewDay: { viewingDay = $0 })
                        .listRowInsets(EdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12))
                }
                if !previous.isEmpty {
                    Section {
                        ForEach(Array(previous)) { tray in
                            Button {
                                beginEdit(tray)
                            } label: {
                                HStack {
                                    Text("\(copy.text(.trayNumber)) \(tray.number)")
                                        .foregroundStyle(labelColor)
                                    Spacer()
                                    Text("\(AlignDates.shortDay(tray.startedAt, language: model.document.settings.language, calendar: calendar)) – \(AlignDates.shortDay(tray.expectedEnd, language: model.document.settings.language, calendar: calendar))")
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button(copy.text(.edit)) { beginEdit(tray) }
                                Button(copy.text(.delete), role: .destructive) {
                                    model.mutate { AlignMutations.deleteTray(&$0, id: tray.id) }
                                }
                            }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .safeAreaPadding(.bottom, 16)
            .contentMargins(.bottom, 24, for: .scrollContent)
        }
        .background(palette.background)
        .sheet(item: $editing) { tray in
            editor(tray, copy: copy)
        }
    }

    private var labelColor: Color {
        colorScheme == .dark ? Color.white : Color.primary
    }

    private func editor(_ tray: AlignerTray, copy: Copy) -> some View {
        NavigationStack {
            Form {
                TextField(copy.text(.trayNumber), text: $number)
                    .keyboardType(.numberPad)
                DatePicker(copy.text(.started), selection: $start, displayedComponents: .date)
                DatePicker(copy.text(.ends), selection: $end, displayedComponents: .date)
            }
            .navigationTitle(copy.text(.editTray))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(copy.text(.cancel)) { editing = nil }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(copy.text(.save)) { save(tray.id) }
                }
            }
        }
        .presentationDetents([.medium])
    }

    private func beginEdit(_ tray: AlignerTray) {
        number = String(tray.number)
        start = WearMath.date(tray.startedAt)
        end = WearMath.date(tray.expectedEnd)
        editing = tray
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
