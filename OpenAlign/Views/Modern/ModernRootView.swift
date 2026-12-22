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
        tabContent
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 8) {
                    if model.undoDocument != nil {
                        modernUndo
                            .padding(.horizontal, 16)
                    }
                    modernTabBar(palette)
                }
                .background(palette.background)
            }
            .background(palette.background.ignoresSafeArea())
    }

    @ViewBuilder
    private var tabContent: some View {
        switch tab {
        case .home: ModernHomeView()
        case .history: ModernHistoryView(initialDay: historyDay)
        case .tray: ModernTrayView()
        case .settings: ModernSettingsView()
        }
    }

    private func modernTabBar(_ palette: Palette) -> some View {
        HStack {
            ForEach(AppTab.allCases, id: \.self) { item in
                let selected = tab == item
                Button {
                    tab = item
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: selected ? item.filledSymbol : item.symbol)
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
        .frame(height: 56)
        .background(palette.background)
        .overlay(alignment: .top) { Rectangle().fill(palette.line).frame(height: 1) }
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

extension ModernHeader where Trailing == EmptyView {
    init(title: String) {
        self.init(title: title) { EmptyView() }
    }
}
