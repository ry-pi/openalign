import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.alignContext) private var alignContext
    @State private var trayNumber = 1
    @State private var startedOverride: Date?
    @State private var wearing = true
    @State private var outHours = 2
    @State private var outMinutes = 0

    var body: some View {
        let palette = Palette(scheme: colorScheme)
        let copy = model.copy
        ScrollView {
            Card(palette: palette) {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(spacing: 6) {
                        Image(systemName: "square.stack.3d.up.fill")
                            .font(.system(size: 26))
                            .foregroundStyle(Palette.green)
                            .frame(width: 52, height: 52)
                            .background(Palette.green.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        Text(copy.text(.welcome))
                            .font(.system(size: 26, weight: .bold))
                            .foregroundStyle(palette.text)
                            .multilineTextAlignment(.center)
                        Text(copy.text(.initialConfiguration))
                            .font(.system(size: 12, weight: .medium))
                            .tracking(0.8)
                            .textCase(.uppercase)
                            .foregroundStyle(palette.muted)
                    }
                    .frame(maxWidth: .infinity)

                    field(copy.text(.trayQuestion), palette) {
                        TextField("1", value: $trayNumber, format: .number)
                            .keyboardType(.numberPad)
                            .font(.system(size: 16, weight: .bold))
                    }
                    field(copy.text(.dateQuestion), palette) {
                        DatePicker("", selection: startedBinding, displayedComponents: .date)
                            .labelsHidden()
                            .environment(\.locale, Locale(identifier: model.document.settings.language == "es" ? "es_ES" : "en_US"))
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        Text(copy.text(.wearingQuestion))
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(palette.secondary)
                        HStack(spacing: 4) {
                            choice(copy.text(.wearingYes), selected: wearing, tint: Palette.green, palette: palette) { wearing = true }
                            choice(copy.text(.wearingNo), selected: !wearing, tint: Palette.orange, palette: palette) { wearing = false }
                        }
                        .padding(4)
                        .background(palette.segment)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        Text(copy.text(.outTimeQuestion))
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(palette.secondary)
                        HStack(spacing: 8) {
                            stepper($outHours, 0...23, copy.text(.hrs), palette)
                            stepper($outMinutes, 0...59, copy.text(.mins), palette)
                        }
                    }
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "info.circle")
                            .foregroundStyle(Palette.blue)
                        Text(copy.text(.backfillInfo))
                            .font(.system(size: 13))
                            .foregroundStyle(Palette.blue)
                    }
                    .padding(12)
                    .background(Palette.blue.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    Button {
                        submit()
                    } label: {
                        Text(copy.text(.startTracking))
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                            .background(Palette.green)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(20)
        }
    }

    private func field<Content: View>(_ title: String, _ palette: Palette, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(palette.secondary)
            content()
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .background(palette.field)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(palette.line, lineWidth: 1))
        }
    }

    private func choice(_ title: String, selected: Bool, tint: Color, palette: Palette, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .foregroundStyle(selected ? tint : palette.muted)
                .background(selected ? palette.card : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func stepper(_ value: Binding<Int>, _ range: ClosedRange<Int>, _ suffix: String, _ palette: Palette) -> some View {
        HStack {
            TextField("0", value: value, format: .number)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.center)
                .font(.system(size: 16, weight: .bold))
                .onChange(of: value.wrappedValue) { _, newValue in
                    value.wrappedValue = min(range.upperBound, max(range.lowerBound, newValue))
                }
            Text(suffix)
                .font(.system(size: 12, weight: .semibold))
                .textCase(.uppercase)
                .foregroundStyle(palette.muted)
        }
        .padding(.horizontal, 10)
        .frame(height: 44)
        .background(palette.field)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(palette.line, lineWidth: 1))
    }

    private var startedBinding: Binding<Date> {
        Binding(
            get: { startedOverride ?? alignContext.date() },
            set: { startedOverride = $0 }
        )
    }

    private func submit() {
        let calendar = alignContext.resolvedCalendar()
        let startedMS = WearMath.milliseconds(calendar.startOfDay(for: startedBinding.wrappedValue))
        let out = outHours * 60 + outMinutes
        model.mutate { document in
            AlignMutations.completeOnboarding(
                &document,
                trayNumber: max(1, trayNumber),
                startedAt: startedMS,
                wearing: wearing,
                outMinutesToday: out,
                now: alignContext.date(),
                calendar: calendar
            )
        }
        ReminderSync.requestPermission()
    }
}
