import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.alignContext) private var alignContext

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
        let palette = Palette(scheme: colorScheme)
        let copy = model.copy
        let calendar = alignContext.resolvedCalendar()
        let stats = WearMath.today(model.document, now: now, calendar: calendar)
        let wearing = model.document.isWearing
        let accent = wearing ? Palette.green : Palette.orange
        return VStack(spacing: 0) {
            VStack(spacing: 4) {
                Text("OpenAlign")
                    .font(.system(size: 24, weight: .bold))
                    .tracking(-0.4)
                    .foregroundStyle(palette.text)
                Text(AlignDates.home(now, language: model.document.settings.language, calendar: calendar))
                    .font(.system(size: 12, weight: .medium))
                    .tracking(1.4)
                    .foregroundStyle(palette.muted)
            }
            .padding(.top, 16)

            Spacer(minLength: 8)

            ZStack {
                Circle()
                    .fill(accent.opacity(wearing ? 0.22 : 0.16))
                    .blur(radius: 36)
                    .padding(8)
                Circle()
                    .stroke(palette.track, lineWidth: 8)
                    .padding(54)
                Circle()
                    .trim(from: 0, to: min(1, stats.progress))
                    .stroke(accent, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .padding(54)
                VStack(spacing: 4) {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(accent)
                            .frame(width: 8, height: 8)
                        Text(copy.text(wearing ? .wearing : .out))
                            .font(.system(size: 12, weight: .bold))
                            .tracking(1.6)
                            .textCase(.uppercase)
                    }
                    .foregroundStyle(accent)
                    Text(WearMath.clock(stats.session))
                        .font(.system(size: 36, weight: .bold))
                        .tracking(-0.5)
                        .monospacedDigit()
                        .foregroundStyle(palette.text)
                    Text(copy.text(wearing ? .currentSession : .timeOut))
                        .font(.system(size: 11, weight: .medium))
                        .tracking(0.6)
                        .textCase(.uppercase)
                        .foregroundStyle(palette.muted)
                        .padding(.top, 2)
                }
            }
            .frame(width: 288, height: 288)

            Spacer(minLength: 8)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                stat(copy.text(.wornToday), WearMath.cardDuration(stats.worn), palette.text, palette)
                stat(
                    copy.text(.goalRemaining),
                    stats.remaining == 0 ? copy.text(.done) : WearMath.cardDuration(stats.remaining),
                    stats.remaining == 0 ? Palette.green : palette.text,
                    palette
                )
                stat(copy.text(.outToday), WearMath.cardDuration(stats.out), palette.text, palette)
                stat(
                    copy.text(.outBudgetLeft),
                    stats.over
                        ? "\(WearMath.cardDuration(abs(stats.budgetLeft))) \(copy.text(.over))"
                        : "\(WearMath.cardDuration(stats.budgetLeft)) \(copy.text(.left))",
                    stats.over ? Palette.orange : Palette.green,
                    palette
                )
            }

            Spacer(minLength: 16)

            Button {
                model.mutate { AlignMutations.toggle(&$0, now: alignContext.date()) }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: wearing ? "square.fill" : "play.fill")
                        .font(.system(size: 13, weight: .bold))
                    Text(copy.text(wearing ? .takeOut : .putIn))
                        .font(.system(size: 16, weight: .semibold))
                }
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .foregroundStyle(wearing ? palette.takeOutText : .white)
                .background(wearing ? palette.takeOutFill : Palette.green)
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .sensoryFeedback(.impact(weight: .medium), trigger: model.document.lastTransition)
            .padding(.bottom, 12)
        }
        .padding(.horizontal, 24)
    }

    private func stat(_ title: String, _ value: String, _ color: Color, _ palette: Palette) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 9, weight: .bold))
                .tracking(0.7)
                .textCase(.uppercase)
                .foregroundStyle(palette.muted)
            Text(value)
                .font(.system(size: 16, weight: .heavy))
                .foregroundStyle(color)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(palette.card)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(palette.line, lineWidth: 1))
    }
}
