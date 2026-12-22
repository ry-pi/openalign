import SwiftUI

struct ModernHomeView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.alignContext) private var alignContext
    @Environment(\.openAlignAppearance) private var appearance

    var body: some View {
        if let frozen = alignContext.now {
            face(now: frozen)
        } else {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                face(now: context.date)
            }
        }
    }

    private func face(now: Date) -> some View {
        let palette = Palette(scheme: colorScheme, appearance: appearance, modern: true)
        let copy = model.copy
        let calendar = alignContext.resolvedCalendar()
        let stats = WearMath.today(model.document, now: now, calendar: calendar)
        let wearing = model.document.isWearing
        let accent = wearing ? Palette.green : Palette.orange
        return VStack(spacing: 0) {
            ModernHeader(title: copy.text(.home)) {
                Text(copy.text(wearing ? .wearing : .out))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(accent)
            }
            Text(AlignDates.homeTitle(now, language: model.document.settings.language, calendar: calendar))
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)

            Spacer(minLength: 8)

            ZStack {
                Circle()
                    .stroke(palette.track, lineWidth: 10)
                Circle()
                    .trim(from: 0, to: min(1, stats.progress))
                    .stroke(accent, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 4) {
                    Text(WearMath.clock(stats.session))
                        .font(.system(size: 40, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                    Text(copy.text(wearing ? .currentSession : .timeOut))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 220, height: 220)
            .padding(.vertical, 8)

            VStack(spacing: 0) {
                modernStat(copy.text(.wornToday), WearMath.compactDuration(stats.worn), palette.text)
                Divider()
                modernStat(
                    copy.text(.goalRemaining),
                    stats.remaining == 0 ? copy.text(.done) : WearMath.compactDuration(stats.remaining),
                    stats.remaining == 0 ? Palette.green : palette.text
                )
                Divider()
                modernStat(copy.text(.outToday), WearMath.compactDuration(stats.out), palette.text)
                Divider()
                modernStat(
                    copy.text(.outBudgetLeft),
                    stats.over
                        ? "\(WearMath.compactDuration(abs(stats.budgetLeft))) \(copy.text(.over))"
                        : "\(WearMath.compactDuration(stats.budgetLeft)) \(copy.text(.left))",
                    stats.over ? Palette.orange : Palette.green
                )
            }
            .padding(.horizontal, 20)
            .background(palette.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .padding(.horizontal, 20)

            Spacer(minLength: 12)

            Button {
                model.mutate { AlignMutations.toggle(&$0, now: alignContext.date()) }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: wearing ? "square.fill" : "play.fill")
                        .font(.system(size: 13, weight: .bold))
                    Text(copy.text(wearing ? .takeOut : .putIn))
                        .font(.headline)
                }
                .foregroundStyle(wearing ? Color.black : Color.white)
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(wearing ? Color.white : Palette.green, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay {
                    if wearing && colorScheme == .light {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(Color.black.opacity(0.12), lineWidth: 1)
                    }
                }
            }
            .buttonStyle(.plain)
            .sensoryFeedback(.impact(weight: .medium), trigger: model.document.lastTransition)
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
        .background(palette.background)
    }

    private func modernStat(_ title: String, _ value: String, _ color: Color) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .fontWeight(.semibold)
                .foregroundStyle(color)
                .monospacedDigit()
        }
        .font(.body)
        .padding(.vertical, 12)
    }
}
