import SwiftUI

@MainActor
final class AppModel: ObservableObject {
    @Published var document: AlignDocument
    @Published var undoDocument: AlignDocument?
    @Published var undoStarted: Date?
    @Published var uiStyle: UIStyle
    @Published var appearance: AppearanceMode
    var snapshotNow: Date?
    var snapshotCalendar: Calendar?
    private var undoTask: Task<Void, Never>?
    private var changeToken: NSObjectProtocol?
    private var lastStoreStamp: Date?
    private let persistsPreferences: Bool

    /// In-memory model for screen snapshots. Does not read or write storage.
    init(previewDocument: AlignDocument, now: Date, calendar: Calendar, uiStyle: UIStyle = .openalign, appearance: AppearanceMode? = nil) {
        document = previewDocument
        snapshotNow = now
        snapshotCalendar = calendar
        self.uiStyle = uiStyle
        self.appearance = appearance ?? AppearanceMode.fromAlignTrack(previewDocument.settings.darkMode)
        persistsPreferences = false
    }

    init() {
        let loaded = WearStore.load()
        document = loaded
        uiStyle = UIPreferences.style
        appearance = UIPreferences.resolvedAppearance(documentMode: loaded.settings.darkMode)
        persistsPreferences = true
        lastStoreStamp = WearStore.modificationStamp()
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        CFNotificationCenterAddObserver(center, nil, { _, _, _, _, _ in
            DispatchQueue.main.async {
                NotificationCenter.default.post(name: .openAlignStoreChanged, object: nil)
            }
        }, StorePing.darwinName, nil, .deliverImmediately)
        changeToken = NotificationCenter.default.addObserver(
            forName: .openAlignStoreChanged,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.reloadFromDisk()
            }
        }
    }

    var copy: Copy { Copy(language: document.settings.language) }

    var preferredScheme: ColorScheme? { appearance.colorScheme }

    var isModern: Bool { uiStyle == .modern }

    func setUIStyle(_ style: UIStyle) {
        uiStyle = style
        if persistsPreferences { UIPreferences.style = style }
    }

    func setAppearance(_ mode: AppearanceMode) {
        appearance = mode
        if persistsPreferences { UIPreferences.appearance = mode }
        mutate { $0.settings.darkMode = mode.alignTrackValue }
    }

    func reloadFromDisk() {
        guard snapshotNow == nil else { return }
        let stamp = WearStore.modificationStamp()
        let loaded = WearStore.load()
        if loaded != document || (stamp != nil && stamp != lastStoreStamp) {
            document = loaded
            lastStoreStamp = stamp
        }
        if persistsPreferences {
            uiStyle = UIPreferences.style
            appearance = UIPreferences.resolvedAppearance(documentMode: document.settings.darkMode)
        }
    }

    func mutate(_ body: (inout AlignDocument) -> Void) {
        var next = document
        let previous = document
        body(&next)
        guard next != previous else { return }
        undoDocument = previous
        undoStarted = Date()
        document = next
        if snapshotNow == nil { WearStore.save(next) }
        scheduleUndoClear()
    }

    /// Import and reset replace the file and clear undo, matching AlignTrack.
    func replaceAll(_ document: AlignDocument) {
        undoTask?.cancel()
        undoDocument = nil
        undoStarted = nil
        self.document = document.repaired()
        if persistsPreferences {
            // Keep the local UI style. Appearance follows the backup unless OLED is already chosen and the backup is dark.
            if !(appearance == .oled && document.settings.darkMode == "dark") {
                appearance = AppearanceMode.fromAlignTrack(document.settings.darkMode)
                UIPreferences.appearance = appearance
            }
        }
        if snapshotNow == nil { WearStore.save(self.document) }
    }

    func undo() {
        guard let previous = undoDocument else { return }
        undoDocument = nil
        undoStarted = nil
        undoTask?.cancel()
        document = previous
        if snapshotNow == nil { WearStore.save(previous) }
    }

    private func scheduleUndoClear() {
        undoTask?.cancel()
        undoTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 10_000_000_000)
            guard !Task.isCancelled else { return }
            self?.undoDocument = nil
            self?.undoStarted = nil
        }
    }

    deinit {
        if let changeToken {
            NotificationCenter.default.removeObserver(changeToken)
        }
    }
}
