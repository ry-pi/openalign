import Foundation
import WidgetKit
import UserNotifications

extension Notification.Name {
    static let openAlignStoreChanged = Notification.Name("openAlignStoreChanged")
}

enum StorePing {
    static let darwinName = "com.local.openalign.storeChanged" as CFString

    static func post() {
        CFNotificationCenterPostNotification(
            CFNotificationCenterGetDarwinNotifyCenter(),
            CFNotificationName(darwinName),
            nil,
            nil,
            true
        )
    }
}

enum AlignerControlKind {
    static let kind = "com.local.openalign.aligners"
}

enum WearStore {
    static let fileName = "store.json"
    static let defaultsKey = "openalign.store"
    static var sideEffects = true
    private static let lock = NSLock()

    static var isExtension: Bool {
        Bundle.main.bundleURL.pathExtension == "appex"
    }

    static func load() -> AlignDocument {
        lock.lock()
        defer { lock.unlock() }
        return loadUnlocked() ?? .fresh()
    }

    static func loadShared() -> (document: AlignDocument?, groupAvailable: Bool) {
        let report = AppGroup.inspect()
        guard report.containerURL != nil else { return (nil, false) }
        return (load(), true)
    }

    static func save(_ document: AlignDocument) {
        let data = document.exportData()
        lock.lock()
        writeUnlocked(data)
        lock.unlock()
        guard sideEffects else { return }
        ReminderSync.sync(document)
        WidgetCenter.shared.reloadAllTimelines()
        ControlCenter.shared.reloadAllControls()
        StorePing.post()
    }

    static func modificationStamp() -> Date? {
        lock.lock()
        defer { lock.unlock() }
        return locateUnlocked()?.modified
    }

    static func storageReport() -> String {
        lock.lock()
        let located = locateUnlocked()
        lock.unlock()
        var lines: [String] = []
        if let located {
            lines.append("Storage file: \(located.url.path)")
            lines.append("Storage source: \(located.source)")
            lines.append("Storage modified: \(AppGroup.pulseStamp(located.modified))")
        } else {
            lines.append("Storage file: none")
            lines.append("Storage source: empty (a new install uses the app's local file until a group accepts a probe)")
        }
        lines.append(AppGroup.inspect(force: true).summary)
        let local = localURL().path
        lines.append("Local fallback: \(local)")
        return lines.joined(separator: "\n")
    }

    private struct Located {
        var url: URL
        var modified: Date
        var data: Data
        var source: String
    }

    private static func loadUnlocked() -> AlignDocument? {
        guard let located = locateUnlocked() else { return nil }
        return (try? AlignDocument.parse(located.data))?.repaired()
    }

    private static func locateUnlocked() -> Located? {
        var best: Located?
        func consider(_ url: URL, source: String) {
            guard let data = coordinatedRead(url), !data.isEmpty else { return }
            let modified = (try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
            if best == nil || modified >= best!.modified {
                best = Located(url: url, modified: modified, data: data, source: source)
            }
        }
        let report = AppGroup.inspect()
        for identifier in report.workingIDs {
            if let root = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: identifier) {
                consider(root.appendingPathComponent(fileName), source: "app group \(identifier)")
            }
        }
        // Shared group files win over the private fallback so the widget and the app stay on one copy.
        if best == nil, !isExtension {
            consider(localURL(), source: "local application support")
        }
        if best == nil {
            for identifier in report.workingIDs {
                if let data = UserDefaults(suiteName: identifier)?.data(forKey: defaultsKey),
                   !data.isEmpty {
                    return Located(url: URL(fileURLWithPath: "defaults:\(identifier)"), modified: .distantPast, data: data, source: "defaults \(identifier)")
                }
            }
        }
        return best
    }

    private static func writeUnlocked(_ data: Data) {
        let report = AppGroup.inspect(force: true)
        let identifiers = report.workingIDs
        for identifier in identifiers {
            if let root = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: identifier) {
                let url = root.appendingPathComponent(fileName)
                coordinatedWrite(data, to: url)
            }
            UserDefaults(suiteName: identifier)?.set(data, forKey: defaultsKey)
        }
        if !isExtension {
            let url = localURL()
            try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            coordinatedWrite(data, to: url)
        }
    }

    private static func coordinatedRead(_ url: URL) -> Data? {
        var data: Data?
        var error: NSError?
        NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &error) { coordinated in
            data = try? Data(contentsOf: coordinated)
        }
        return data ?? (try? Data(contentsOf: url))
    }

    private static func coordinatedWrite(_ data: Data, to url: URL) {
        var error: NSError?
        NSFileCoordinator().coordinate(writingItemAt: url, options: .forReplacing, error: &error) { coordinated in
            try? data.write(to: coordinated, options: .atomic)
        }
        if error != nil {
            try? data.write(to: url, options: .atomic)
        }
    }

    static func localURL() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        return base.appendingPathComponent("OpenAlign", isDirectory: true).appendingPathComponent(fileName)
    }
}

enum ReminderSync {
    static let identifier = "openalign.out-reminder"
    static var enabled = true

    static func sync(_ document: AlignDocument, now: Date = Date()) {
        guard enabled else { return }
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        guard document.currentState == "out", document.settings.reminderMinutes > 0 else { return }
        let elapsed = now.timeIntervalSince1970 - Double(document.lastTransition) / 1000
        let remaining = Double(document.settings.reminderMinutes) * 60 - elapsed
        let delay = remaining > 1 ? remaining : 1
        let content = UNMutableNotificationContent()
        if document.settings.language == "es" {
            content.title = "Alineadores fuera"
            content.body = "Llevan \(document.settings.reminderMinutes) minutos fuera."
        } else {
            content.title = "Aligners are out"
            content.body = "They have been out for \(document.settings.reminderMinutes) minutes."
        }
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false)
        center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
    }

    static func requestPermission() {
        guard enabled else { return }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }
}
