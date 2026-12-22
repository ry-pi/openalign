import SwiftUI
import UIKit

enum AppTab: String, CaseIterable {
    case home, history, tray, settings

    func title(_ copy: Copy) -> String {
        switch self {
        case .home: copy.text(.home)
        case .history: copy.text(.history)
        case .tray: copy.text(.tray)
        case .settings: copy.text(.settings)
        }
    }

    var symbol: String {
        switch self {
        case .home: "house"
        case .history: "clock"
        case .tray: "square.stack.3d.up"
        case .settings: "gearshape"
        }
    }

    var filledSymbol: String {
        switch self {
        case .home: "house.fill"
        case .history: "clock.fill"
        case .tray: "square.stack.3d.up.fill"
        case .settings: "gearshape.fill"
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var colorScheme
    @State private var tab: AppTab
    var historyDay: Date?

    init(tab: AppTab = .home, historyDay: Date? = nil) {
        _tab = State(initialValue: tab)
        self.historyDay = historyDay
    }

    var body: some View {
        let palette = Palette(scheme: colorScheme)
        Group {
            if model.document.onboardingCompleted {
                if model.isModern {
                    ModernRootView(tab: tab, historyDay: historyDay)
                } else {
                    tabContent
                        .safeAreaInset(edge: .bottom, spacing: 0) {
                            VStack(spacing: 8) {
                                if model.undoDocument != nil {
                                    undoBar(palette)
                                        .padding(.horizontal, 16)
                                }
                                tabBar(palette)
                            }
                            .background(palette.background)
                        }
                }
            } else {
                OnboardingView()
            }
        }
        .background(palette.background.ignoresSafeArea())
        .environment(\.alignContext, AlignContext(now: model.snapshotNow, calendar: model.snapshotCalendar))
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                model.reloadFromDisk()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
            model.reloadFromDisk()
        }
    }

    @ViewBuilder
    private var tabContent: some View {
        switch tab {
        case .home: HomeView()
        case .history: HistoryView(initialDay: historyDay)
        case .tray: TrayView()
        case .settings: SettingsView()
        }
    }

    private func tabBar(_ palette: Palette) -> some View {
        HStack {
            ForEach(AppTab.allCases, id: \.self) { item in
                let selected = tab == item
                Button {
                    tab = item
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: item.symbol)
                            .font(.system(size: 20, weight: .regular))
                        Text(item.title(model.copy))
                            .font(.system(size: 10, weight: .medium))
                    }
                    .frame(maxWidth: .infinity)
                    .foregroundStyle(selected ? Palette.green : palette.muted)
                }
                .buttonStyle(.plain)
            }
        }
        .frame(height: 64)
        .background(palette.background)
        .overlay(alignment: .top) { Rectangle().fill(palette.line).frame(height: 1) }
    }

    private func undoBar(_ palette: Palette) -> some View {
        TimelineView(.periodic(from: .now, by: 0.1)) { context in
            let elapsed = context.date.timeIntervalSince(model.undoStarted ?? context.date)
            let fraction = max(0, 1 - elapsed / 10)
            VStack(spacing: 0) {
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(model.copy.text(.actionRecorded))
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(palette.text)
                        Text(model.copy.text(.undo))
                            .font(.system(size: 12))
                            .foregroundStyle(palette.muted)
                    }
                    Spacer(minLength: 8)
                    Button(model.copy.text(.undo)) { model.undo() }
                        .font(.system(size: 12, weight: .semibold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(palette.takeOutFill)
                        .foregroundStyle(palette.takeOutText)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .padding(16)
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Rectangle().fill(palette.line)
                        Rectangle()
                            .fill(Palette.green)
                            .frame(width: geo.size.width * fraction)
                    }
                }
                .frame(height: 4)
            }
            .background(palette.dark ? Palette.zinc950 : palette.card)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(palette.line, lineWidth: 1))
        }
    }
}
