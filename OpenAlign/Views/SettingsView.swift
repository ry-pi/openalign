import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.snapshotExpanded) private var snapshotExpanded
    @State private var importing = false
    @State private var shareItem: ExportFile?
    @State private var banner: String?
    @State private var bannerOK = false
    @State private var confirmingReset = false

    private let goals = [1200, 1260, 1320, 1380]
    private let reminders = [0, 15, 30, 45, 60, 90, 120]

    var body: some View {
        let palette = Palette(scheme: colorScheme)
        let copy = model.copy
        if snapshotExpanded {
            settingsStack(palette, copy)
        } else {
        NavigationStack {
            ScrollView { settingsStack(palette, copy) }
            .navigationDestination(for: String.self) { route in
                if route == "debug" { DebugView() }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            importFile(result)
        }
        .sheet(item: $shareItem) { item in
            ShareSheet(url: item.url)
        }
        }
    }

    private func settingsStack(_ palette: Palette, _ copy: Copy) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            PageTitle(title: copy.text(.settingsTitle), subtitle: copy.text(.settingsSubtitle), palette: palette)
            goalCard(palette, copy)
            preferencesCard(palette, copy)
            dataCard(palette, copy)
            reminderCard(palette, copy)
            dangerCard(palette, copy)
            debugCard(palette, copy)
        }
        .padding(.horizontal, 24)
        .padding(.top, 16)
        .padding(.bottom, 16)
    }

    private func goalCard(_ palette: Palette, _ copy: Copy) -> some View {
        Card(palette: palette) {
            VStack(alignment: .leading, spacing: 16) {
                SectionLabel(text: copy.text(.goalTracking), palette: palette)
                VStack(alignment: .leading, spacing: 8) {
                    Text(copy.text(.dailyGoal))
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(palette.fieldLabel)
                    menu(label: goalLabel(model.document.settings.dailyGoalMinutes, copy), palette: palette) {
                        ForEach(goalOptions, id: \.self) { minutes in
                            Button(goalLabel(minutes, copy)) {
                                model.mutate { $0.settings.dailyGoalMinutes = minutes }
                            }
                        }
                    }
                }
                toggleRow(copy.text(.clock), isOn: model.document.settings.use24HourClock, palette: palette) { value in
                    model.mutate { $0.settings.use24HourClock = value }
                }
            }
        }
    }

    private func reminderCard(_ palette: Palette, _ copy: Copy) -> some View {
        Card(palette: palette) {
            VStack(alignment: .leading, spacing: 8) {
                SectionLabel(text: copy.text(.notifications), palette: palette)
                Text(copy.text(.reminder))
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(palette.fieldLabel)
                menu(label: reminderLabel(model.document.settings.reminderMinutes, copy), palette: palette) {
                    ForEach(reminderOptions, id: \.self) { minutes in
                        Button(reminderLabel(minutes, copy)) {
                            model.mutate { $0.settings.reminderMinutes = minutes }
                            if minutes > 0 { ReminderSync.requestPermission() }
                        }
                    }
                }
                if model.document.settings.reminderMinutes > 0 {
                    Text(copy.format(.reminderSuffix, ["m": String(model.document.settings.reminderMinutes)]))
                        .font(.system(size: 12))
                        .foregroundStyle(palette.muted)
                }
            }
        }
    }

    private func preferencesCard(_ palette: Palette, _ copy: Copy) -> some View {
        Card(palette: palette) {
            VStack(alignment: .leading, spacing: 16) {
                SectionLabel(text: copy.text(.preferences), palette: palette)
                VStack(alignment: .leading, spacing: 8) {
                    Text(copy.text(.language))
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(palette.fieldLabel)
                    menu(label: languageLabel(model.document.settings.language), palette: palette) {
                        ForEach(languageOptions, id: \.self) { code in
                            Button(languageLabel(code)) {
                                model.mutate { $0.settings.language = code }
                            }
                        }
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text(copy.text(.uiStyle))
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(palette.fieldLabel)
                    HStack(spacing: 4) {
                        styleButton(.openalign, copy.text(.uiOpenAlign), palette)
                        styleButton(.modern, copy.text(.uiModern), palette)
                    }
                    .padding(4)
                    .background(palette.segment)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text(copy.text(.appearance))
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(palette.fieldLabel)
                    HStack(spacing: 4) {
                        appearanceButton(.light, copy.text(.light), palette)
                        appearanceButton(.dark, copy.text(.dark), palette)
                        appearanceButton(.oled, copy.text(.oled), palette)
                        appearanceButton(.system, copy.text(.system), palette)
                    }
                    .padding(4)
                    .background(palette.segment)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
    }

    private func dataCard(_ palette: Palette, _ copy: Copy) -> some View {
        Card(palette: palette) {
            VStack(alignment: .leading, spacing: 12) {
                SectionLabel(text: copy.text(.data), palette: palette)
                outlineButton(copy.text(.exportData), systemImage: "arrow.down.to.line", palette: palette) {
                    shareItem = ExportFile(url: exportFile())
                }
                outlineButton(copy.text(.importData), systemImage: "arrow.up.to.line", palette: palette) {
                    importing = true
                }
                if let banner {
                    Text(banner)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(bannerOK ? Palette.green : .red)
                }
            }
        }
    }

    private func dangerCard(_ palette: Palette, _ copy: Copy) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel(text: copy.text(.danger), palette: palette)
                .foregroundStyle(.red)
            Button {
                confirmingReset = true
            } label: {
                Label(copy.text(.reset), systemImage: "arrow.counterclockwise")
                    .font(.system(size: 15, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .background(Color.red)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
            .confirmationDialog(copy.text(.resetConfirm), isPresented: $confirmingReset, titleVisibility: .visible) {
                Button(copy.text(.resetBtn), role: .destructive) {
                    model.replaceAll(.fresh())
                }
                Button(copy.text(.cancel), role: .cancel) {}
            } message: {
                Text(copy.text(.resetSub))
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.red.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.red.opacity(0.25), lineWidth: 1))
    }

    private func debugCard(_ palette: Palette, _ copy: Copy) -> some View {
        Card(palette: palette) {
            NavigationLink(value: "debug") {
                HStack {
                    Text(copy.text(.debug))
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(palette.text)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(palette.muted)
                }
            }
            .buttonStyle(.plain)
        }
    }

    private func styleButton(_ style: UIStyle, _ title: String, _ palette: Palette) -> some View {
        let selected = model.uiStyle == style
        return Button(title) {
            model.setUIStyle(style)
        }
        .font(.system(size: 13, weight: .semibold))
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .foregroundStyle(selected ? palette.text : palette.muted)
        .background(selected ? palette.card : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .shadow(color: selected ? .black.opacity(0.25) : .clear, radius: 1, y: 1)
        .buttonStyle(.plain)
    }

    private func appearanceButton(_ mode: AppearanceMode, _ title: String, _ palette: Palette) -> some View {
        let selected = model.appearance == mode
        return Button(title) {
            model.setAppearance(mode)
        }
        .font(.system(size: 13, weight: .semibold))
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .foregroundStyle(selected ? palette.text : palette.muted)
        .background(selected ? palette.card : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .shadow(color: selected ? .black.opacity(0.25) : .clear, radius: 1, y: 1)
        .buttonStyle(.plain)
    }

    private func toggleRow(_ title: String, isOn: Bool, palette: Palette, set: @escaping (Bool) -> Void) -> some View {
        Toggle(isOn: Binding(get: { isOn }, set: set)) {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(palette.fieldLabel)
        }
        .tint(Palette.green)
    }

    private func outlineButton(_ title: String, systemImage: String, palette: Palette, action: @escaping () -> Void) -> some View {
        Button(action: action) {
                Label(title, systemImage: systemImage)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(palette.fieldLabel)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(palette.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func menu<Content: View>(label: String, palette: Palette, @ViewBuilder content: () -> Content) -> some View {
        Menu {
            content()
        } label: {
            HStack {
                Text(label)
                    .foregroundStyle(palette.text)
                Spacer()
                Image(systemName: "chevron.down")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(palette.muted)
            }
            .font(.system(size: 15, weight: .medium))
            .padding(.horizontal, 12)
            .frame(height: 44)
            .background(palette.field)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(palette.line, lineWidth: 1))
        }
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

    private var languageOptions: [String] {
        var values = ["en", "es"]
        let current = model.document.settings.language
        if !values.contains(current) { values.append(current) }
        return values
    }

    private func goalLabel(_ minutes: Int, _ copy: Copy) -> String {
        switch minutes {
        case 1200: return copy.text(.hours20)
        case 1260: return copy.text(.hours21)
        case 1320: return copy.text(.hours22)
        case 1380: return copy.text(.hours23)
        default:
            if minutes % 60 == 0 { return "\(minutes / 60) \(copy.text(.hrs))" }
            return "\(minutes) \(copy.text(.mins))"
        }
    }

    private func reminderLabel(_ minutes: Int, _ copy: Copy) -> String {
        if minutes <= 0 { return copy.text(.reminderOff) }
        return "\(minutes) \(copy.text(.minutes))"
    }

    private func languageLabel(_ code: String) -> String {
        switch code {
        case "en": return "English"
        case "es": return "Español"
        default: return code
        }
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
            let imported = try AlignDocument.parse(data)
            model.replaceAll(imported)
            banner = model.copy.text(.importSuccess)
            bannerOK = true
        } catch {
            banner = model.copy.text(.importError)
            bannerOK = false
        }
    }
}

struct ExportFile: Identifiable {
    let id = UUID()
    let url: URL
}

struct ShareSheet: UIViewControllerRepresentable {
    var url: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
