import SwiftUI

@MainActor
final class AppModel: ObservableObject {
    @Published var document: AlignDocument
    @Published var undoDocument: AlignDocument?
    @Published var undoStarted: Date?
    var snapshotNow: Date?
    var snapshotCalendar: Calendar?
    private var undoTask: Task<Void, Never>?
    private var changeToken: NSObjectProtocol?

    /// In-memory model for screen snapshots. Does not read or write storage.
    init(previewDocument: AlignDocument, now: Date, calendar: Calendar) {
        document = previewDocument
        snapshotNow = now
        snapshotCalendar = calendar
    }

    init() {
        document = WearStore.load()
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

    var preferredScheme: ColorScheme? {
        switch document.settings.darkMode {
        case "light": return .light
        case "dark": return .dark
        default: return nil
        }
    }

    func reloadFromDisk() {
        guard snapshotNow == nil else { return }
        let loaded = WearStore.load()
        if loaded != document {
            document = loaded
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
        self.document = document
        if snapshotNow == nil { WearStore.save(document) }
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
