import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            face(now: context.date)
        }
    }

    private func face(now: Date) -> some View {
        let palette = Palette(scheme: colorScheme)
        let copy = model.copy
        let stats = WearMath.today(model.document, now: now)
        let wearing = model.document.isWearing
        let accent = wearing ? Palette.green : Palette.orange
        return VStack(spacing: 0) {
            VStack(spacing: 4) {
                Text("OpenAlign")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(palette.text)
                Text(AlignDates.home(now, language: model.document.settings.language))
                    .font(.system(size: 12, weight: .medium))
                    .tracking(1.2)
                    .foregroundStyle(palette.muted)
            }
            .padding(.top, 8)

            Spacer(minLength: 12)

            ZStack {
                Circle()
                    .fill(accent.opacity(0.16))
                    .blur(radius: 28)
                    .padding(18)
                Circle()
                    .stroke(palette.track, lineWidth: 10)
                Circle()
                    .trim(from: 0, to: min(1, stats.progress))
                    .stroke(accent, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 6) {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(accent)
                            .frame(width: 8, height: 8)
                        Text(copy.text(wearing ? .wearing : .out))
                            .font(.system(size: 12, weight: .bold))
                            .tracking(1.4)
                            .textCase(.uppercase)
                    }
                    .foregroundStyle(accent)
                    Text(WearMath.clock(stats.session))
                        .font(.system(size: 40, weight: .bold))
                        .monospacedDigit()
                        .foregroundStyle(palette.text)
                    Text(copy.text(wearing ? .currentSession : .timeOut))
                        .font(.system(size: 11, weight: .medium))
                        .tracking(0.8)
                        .textCase(.uppercase)
                        .foregroundStyle(palette.muted)
                }
            }
            .frame(width: 280, height: 280)

            Spacer(minLength: 12)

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
                        ? "\(WearMath.cardDuration(absBudget(stats.budgetLeft))) \(copy.text(.over))"
                        : "\(WearMath.cardDuration(stats.budgetLeft)) \(copy.text(.left))",
                    stats.over ? Palette.orange : Palette.green,
                    palette
                )
            }

            Spacer(minLength: 16)

            Button {
                model.mutate { AlignMutations.toggle(&$0, now: Date()) }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: wearing ? "square.fill" : "play.fill")
                        .font(.system(size: 14, weight: .bold))
                    Text(copy.text(wearing ? .takeOut : .putIn))
                        .font(.system(size: 17, weight: .semibold))
                }
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .foregroundStyle(wearing ? palette.takeOutText : .white)
                .background(wearing ? palette.takeOutFill : Palette.green)
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .sensoryFeedback(.impact(weight: .medium), trigger: model.document.lastTransition)
            .padding(.bottom, 8)
        }
        .padding(.horizontal, 20)
    }

    private func absBudget(_ value: Int64) -> Int64 { value < 0 ? -value : value }

    private func stat(_ title: String, _ value: String, _ color: Color, _ palette: Palette) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 10, weight: .bold))
                .tracking(0.6)
                .textCase(.uppercase)
                .foregroundStyle(palette.muted)
            Text(value)
                .font(.system(size: 17, weight: .heavy))
                .foregroundStyle(color)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(palette.card)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(palette.line, lineWidth: 1))
    }
}
