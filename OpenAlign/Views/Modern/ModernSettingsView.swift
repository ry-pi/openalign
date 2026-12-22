import SwiftUI
import UniformTypeIdentifiers

struct ModernSettingsView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.openAlignAppearance) private var appearance
    @State private var importing = false
    @State private var shareItem: ExportFile?
    @State private var banner: String?
    @State private var confirmingReset = false
    @State private var showDebug = false

    private let goals = [1200, 1260, 1320, 1380]
    private let reminders = [0, 15, 30, 45, 60, 90, 120]

    var body: some View {
        let palette = Palette(scheme: colorScheme, appearance: appearance, modern: true)
        let copy = model.copy
        VStack(spacing: 0) {
            ModernHeader(title: copy.text(.settings))
            Form {
                Section {
                    Picker(copy.text(.dailyGoal), selection: goalBinding) {
                        ForEach(goalOptions, id: \.self) { minutes in
                            Text(goalMenuLabel(minutes, copy)).tag(minutes)
                        }
                    }
                    .tint(.primary)
                    Picker(copy.text(.reminder), selection: reminderBinding) {
                        ForEach(reminderOptions, id: \.self) { minutes in
                            Text(reminderLabel(minutes, copy)).tag(minutes)
                        }
                    }
                    .tint(.primary)
                    Toggle(copy.text(.clock), isOn: clockBinding)
                    Picker(copy.text(.language), selection: languageBinding) {
                        Text("English").tag("en")
                        Text("Español").tag("es")
                    }
                    .tint(.primary)
                    Picker(copy.text(.appearance), selection: appearanceBinding) {
                        Text(copy.text(.light)).tag(AppearanceMode.light)
                        Text(copy.text(.dark)).tag(AppearanceMode.dark)
                        Text(copy.text(.oled)).tag(AppearanceMode.oled)
                        Text(copy.text(.system)).tag(AppearanceMode.system)
                    }
                    .tint(.primary)
                    Picker(copy.text(.uiStyle), selection: styleBinding) {
                        Text(copy.text(.uiOpenAlign)).tag(UIStyle.openalign)
                        Text(copy.text(.uiModern)).tag(UIStyle.modern)
                    }
                    .tint(.primary)
                    settingsAction(copy.text(.exportData), icon: "square.and.arrow.up") {
                        shareItem = ExportFile(url: exportFile())
                    }
                    settingsAction(copy.text(.importData), icon: "square.and.arrow.down") {
                        importing = true
                    }
                    settingsAction(copy.text(.debug), icon: "ladybug", chevron: true) {
                        showDebug = true
                    }
                    if let banner {
                        Text(banner)
                            .foregroundStyle(Palette.green)
                    }
                }
                Section {
                    Button(copy.text(.reset), role: .destructive) {
                        confirmingReset = true
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .tint(.primary)
        }
        .background(palette.background)
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            importFile(result)
        }
        .sheet(item: $shareItem) { item in
            ShareSheet(url: item.url)
        }
        .sheet(isPresented: $showDebug) {
            DebugView()
        }
        .confirmationDialog(copy.text(.resetConfirm), isPresented: $confirmingReset, titleVisibility: .visible) {
            Button(copy.text(.resetBtn), role: .destructive) {
                model.replaceAll(.fresh())
            }
            Button(copy.text(.cancel), role: .cancel) {}
        }
    }

    private var goalBinding: Binding<Int> {
        Binding(
            get: { model.document.settings.dailyGoalMinutes },
            set: { value in model.mutate { $0.settings.dailyGoalMinutes = value } }
        )
    }

    private var reminderBinding: Binding<Int> {
        Binding(
            get: { model.document.settings.reminderMinutes },
            set: { value in
                model.mutate { $0.settings.reminderMinutes = value }
                if value > 0 { ReminderSync.requestPermission() }
            }
        )
    }

    private var clockBinding: Binding<Bool> {
        Binding(
            get: { model.document.settings.use24HourClock },
            set: { value in model.mutate { $0.settings.use24HourClock = value } }
        )
    }

    private var languageBinding: Binding<String> {
        Binding(
            get: { model.document.settings.language },
            set: { value in model.mutate { $0.settings.language = value } }
        )
    }

    private var appearanceBinding: Binding<AppearanceMode> {
        Binding(get: { model.appearance }, set: { model.setAppearance($0) })
    }

    private var styleBinding: Binding<UIStyle> {
        Binding(get: { model.uiStyle }, set: { model.setUIStyle($0) })
    }

    private var goalOptions: [Int] {
        var values = goals
        let current = model.document.settings.dailyGoalMinutes
        if !values.contains(current) { values.append(current) }
        return values.sorted()
    }

    private var reminderOptions: [Int] {
        var values = reminders
        let current = model.document.settings.reminderMinutes
        if !values.contains(current) { values.append(current) }
        return values.sorted()
    }

    private func goalLabel(_ minutes: Int, _ copy: Copy) -> String {
        switch minutes {
        case 1200: return copy.text(.hours20)
        case 1260: return copy.text(.hours21)
        case 1320: return copy.text(.hours22Short)
        case 1380: return copy.text(.hours23)
        default:
            if minutes % 60 == 0 { return "\(minutes / 60) \(copy.text(.hrs))" }
            return "\(minutes) \(copy.text(.mins))"
        }
    }

    private func goalMenuLabel(_ minutes: Int, _ copy: Copy) -> String {
        if minutes == 1320 { return copy.text(.hours22) }
        return goalLabel(minutes, copy)
    }

    private func settingsAction(_ title: String, icon: String, chevron: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Label(title, systemImage: icon)
                    .foregroundStyle(.primary)
                Spacer()
                if chevron {
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func reminderLabel(_ minutes: Int, _ copy: Copy) -> String {
        if minutes <= 0 { return copy.text(.reminderOff) }
        return "\(minutes) \(copy.text(.minutes))"
    }

    private func exportFile() -> URL {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("aligntrack-backup-\(formatter.string(from: Date())).json")
        try? model.document.exportData().write(to: url, options: .atomic)
        return url
    }

    private func importFile(_ result: Result<URL, Error>) {
        do {
            let url = try result.get()
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            let data = try Data(contentsOf: url)
            model.replaceAll(try AlignDocument.parse(data))
            banner = model.copy.text(.importSuccess)
        } catch {
            banner = model.copy.text(.importError)
        }
    }
}
