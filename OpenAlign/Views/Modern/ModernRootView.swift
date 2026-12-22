import SwiftUI

struct ModernRootView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.openAlignAppearance) private var appearance
    @Environment(\.colorScheme) private var colorScheme
    @State private var tab: AppTab
    var historyDay: Date?

    init(tab: AppTab = .home, historyDay: Date? = nil) {
        _tab = State(initialValue: historyDay == nil ? tab : .history)
        self.historyDay = historyDay
    }

    var body: some View {
        let palette = Palette(scheme: colorScheme, appearance: appearance, modern: true)
        TabView(selection: $tab) {
            ModernHomeView()
                .tabItem { Label(model.copy.text(.home), systemImage: "house") }
                .tag(AppTab.home)
            ModernHistoryView(initialDay: historyDay)
                .tabItem { Label(model.copy.text(.history), systemImage: "clock.arrow.circlepath") }
                .tag(AppTab.history)
            ModernTrayView()
                .tabItem { Label(model.copy.text(.tray), systemImage: "square.stack.3d.up") }
                .tag(AppTab.tray)
            ModernSettingsView()
                .tabItem { Label(model.copy.text(.settings), systemImage: "gearshape") }
                .tag(AppTab.settings)
        }
        .tint(Palette.green)
        .background(palette.background.ignoresSafeArea())
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if model.undoDocument != nil {
                modernUndo
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
            }
        }
    }

    private var modernUndo: some View {
        HStack {
            Text(model.copy.text(.actionRecorded))
                .font(.subheadline)
            Spacer()
            Button(model.copy.text(.undo)) { model.undo() }
                .font(.subheadline.weight(.semibold))
        }
        .padding(12)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

struct ModernHeader<Trailing: View>: View {
    var title: String
    var trailing: Trailing

    init(title: String, @ViewBuilder trailing: () -> Trailing) {
        self.title = title
        self.trailing = trailing()
    }

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Text(title)
                .font(.title2.weight(.semibold))
            Spacer(minLength: 8)
            trailing
                .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
        }
        .padding(.horizontal, 20)
        .padding(.top, 4)
        .padding(.bottom, 8)
    }
}

extension ModernHeader where Trailing == Color {
    init(title: String) {
        self.init(title: title) { Color.clear.frame(width: 44, height: 44) }
    }
}
