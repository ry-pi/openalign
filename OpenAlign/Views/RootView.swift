import SwiftUI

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
        case .home: "house.fill"
        case .history: "clock.arrow.circlepath"
        case .tray: "square.stack.3d.up.fill"
        case .settings: "gearshape.fill"
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var colorScheme
    @State private var tab: AppTab = .home

    var body: some View {
        let palette = Palette(scheme: colorScheme)
        Group {
            if model.document.onboardingCompleted {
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
            } else {
                OnboardingView()
            }
        }
        .background(palette.background.ignoresSafeArea())
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                model.reloadFromDisk()
            }
        }
    }

    @ViewBuilder
    private var tabContent: some View {
        switch tab {
        case .home: HomeView()
        case .history: HistoryView()
        case .tray: TrayView()
        case .settings: SettingsView()
        }
    }

    private func tabBar(_ palette: Palette) -> some View {
        HStack {
            ForEach(AppTab.allCases, id: \.self) { item in
                Button {
                    tab = item
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: item.symbol)
                            .font(.system(size: 18, weight: .regular))
                        Text(item.title(model.copy))
                            .font(.system(size: 10, weight: .medium))
                    }
                    .frame(maxWidth: .infinity)
                    .foregroundStyle(tab == item ? Palette.green : palette.muted)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.top, 8)
        .padding(.bottom, 2)
        .background(palette.background)
        .overlay(alignment: .top) { Rectangle().fill(palette.line).frame(height: 1) }
    }

    private func undoBar(_ palette: Palette) -> some View {
        HStack {
            Text(model.copy.text(.actionRecorded))
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(palette.text)
            Spacer()
            Button(model.copy.text(.undo)) {
                model.undo()
            }
            .font(.system(size: 13, weight: .semibold))
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(palette.takeOutFill)
            .foregroundStyle(palette.takeOutText)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .padding(14)
        .background(palette.card)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(palette.line, lineWidth: 1))
    }
}
