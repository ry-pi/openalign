import SwiftUI
import UIKit
import UserNotifications

struct DebugView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss
    @State private var report = ""
    @State private var copied = false

    var body: some View {
        let palette = Palette(scheme: colorScheme)
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(palette.secondary)
                        .frame(width: 36, height: 36)
                }
                .buttonStyle(.plain)
                Text(model.copy.text(.debug))
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(palette.text)
                Spacer()
            }
            ScrollView {
                Text(report)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(palette.text)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
            }
            Button {
                UIPasteboard.general.string = report
                copied = true
            } label: {
                Text(copied ? model.copy.text(.copied) : model.copy.text(.copyReport))
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(palette.takeOutText)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(palette.takeOutFill)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .background(palette.background.ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .task {
            report = model.copy.text(.runningChecks)
            await run()
        }
    }

    private func run() async {
        var lines: [String] = []
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        lines.append("OpenAlign \(version) (\(build))")
        lines.append("Bundle: \(Bundle.main.bundleIdentifier ?? "?")")
        lines.append("Extension process: \(WearStore.isExtension ? "yes" : "no")")
        lines.append("")
        lines.append("— Storage —")
        lines.append(WearStore.storageReport())
        lines.append("")
        lines.append("— Intents and control —")
        lines.append("App shortcuts: \(OpenAlignShortcuts.appShortcuts.count)")
        lines.append("ToggleAlignersIntent openAppWhenRun: \(ToggleAlignersIntent.openAppWhenRun)")
        lines.append("TakeOutAlignersIntent openAppWhenRun: \(TakeOutAlignersIntent.openAppWhenRun)")
        lines.append("PutInAlignersIntent openAppWhenRun: \(PutInAlignersIntent.openAppWhenRun)")
        lines.append("SetAlignerWearingIntent openAppWhenRun: \(SetAlignerWearingIntent.openAppWhenRun)")
        lines.append("Control kind: \(AlignerControlKind.kind)")
        let appex = Bundle.main.bundleURL.appendingPathComponent("PlugIns/OpenAlignWidgets.appex")
        let embedded = FileManager.default.fileExists(atPath: appex.path)
        lines.append("Widget extension embedded: \(embedded ? "yes" : "no")")
        if embedded, let ext = Bundle(url: appex) {
            let extInfo = ext.infoDictionary
            lines.append("Widget version: \(extInfo?["CFBundleShortVersionString"] as? String ?? "?") (\(extInfo?["CFBundleVersion"] as? String ?? "?"))")
            lines.append("Widget bundle: \(ext.bundleIdentifier ?? "?")")
        }
        lines.append("Assign the Toggle Aligners control in Settings > Action Button > Controls.")
        lines.append("")
        lines.append("— Notifications —")
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        lines.append("Authorization: \(auth(settings.authorizationStatus))")
        lines.append("Alert setting: \(setting(settings.alertSetting))")
        lines.append("Reminder minutes: \(model.document.settings.reminderMinutes)")
        lines.append("")
        lines.append("— Data —")
        let open = model.document.sessions.filter { $0.end == nil }.count
        lines.append("State: \(model.document.currentState)")
        lines.append("Last transition: \(model.document.lastTransition)")
        lines.append("Sessions: \(model.document.sessions.count)")
        lines.append("Open sessions: \(open)")
        lines.append("Trays: \(model.document.trays.count)")
        lines.append("Onboarding completed: \(model.document.onboardingCompleted)")
        lines.append("Daily goal minutes: \(model.document.settings.dailyGoalMinutes)")
        lines.append("24-hour clock: \(model.document.settings.use24HourClock)")
        lines.append("Appearance: \(model.document.settings.darkMode)")
        lines.append("Language: \(model.document.settings.language)")
        lines.append("Interface: \(model.uiStyle.rawValue)")
        lines.append("Appearance: \(model.appearance.rawValue)")
        report = lines.joined(separator: "\n")
    }

    private func auth(_ status: UNAuthorizationStatus) -> String {
        switch status {
        case .notDetermined: return "notDetermined"
        case .denied: return "denied"
        case .authorized: return "authorized"
        case .provisional: return "provisional"
        case .ephemeral: return "ephemeral"
        @unknown default: return "unknown"
        }
    }

    private func setting(_ value: UNNotificationSetting) -> String {
        switch value {
        case .notSupported: return "notSupported"
        case .disabled: return "disabled"
        case .enabled: return "enabled"
        @unknown default: return "unknown"
        }
    }
}
