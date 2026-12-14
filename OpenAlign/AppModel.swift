import SwiftUI

@MainActor
final class AppModel: ObservableObject {
    @Published var document: AlignDocument
    @Published var undoDocument: AlignDocument?
    private var undoTask: Task<Void, Never>?
    private var changeToken: NSObjectProtocol?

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
        document = next
        WearStore.save(next)
        undoTask?.cancel()
        undoTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 10_000_000_000)
            guard !Task.isCancelled else { return }
            self?.undoDocument = nil
        }
    }

    func undo() {
        guard let previous = undoDocument else { return }
        undoDocument = nil
        undoTask?.cancel()
        document = previous
        WearStore.save(previous)
    }

    deinit {
        if let changeToken {
            NotificationCenter.default.removeObserver(changeToken)
        }
    }
}
