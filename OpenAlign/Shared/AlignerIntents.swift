import AppIntents

struct ToggleAlignersIntent: AppIntent {
    static var title: LocalizedStringResource = "Toggle Aligners"
    static var description = IntentDescription("Switch aligners between wearing and out.")
    static var openAppWhenRun: Bool { false }

    func perform() async throws -> some IntentResult {
        AlignerActions.toggle()
        return .result()
    }
}

struct TakeOutAlignersIntent: AppIntent {
    static var title: LocalizedStringResource = "Take Out Aligners"
    static var description = IntentDescription("Mark aligners as out.")
    static var openAppWhenRun: Bool { false }

    func perform() async throws -> some IntentResult {
        AlignerActions.setWearing(false)
        return .result()
    }
}

struct PutInAlignersIntent: AppIntent {
    static var title: LocalizedStringResource = "Put In Aligners"
    static var description = IntentDescription("Mark aligners as wearing.")
    static var openAppWhenRun: Bool { false }

    func perform() async throws -> some IntentResult {
        AlignerActions.setWearing(true)
        return .result()
    }
}

struct SetAlignerWearingIntent: SetValueIntent {
    static var title: LocalizedStringResource = "Aligners"
    static var description = IntentDescription("Set whether aligners are in.")
    static var openAppWhenRun: Bool { false }

    typealias Value = Bool

    @Parameter(title: "Wearing")
    var value: Bool

    init() {}

    func perform() async throws -> some IntentResult {
        AlignerActions.setWearing(value)
        return .result()
    }
}

enum AlignerActions {
    static func toggle() {
        var document = WearStore.load()
        let before = document
        AlignMutations.toggle(&document, now: Date())
        if document != before {
            WearStore.save(document)
        }
    }

    static func setWearing(_ wearing: Bool) {
        var document = WearStore.load()
        let before = document
        AlignMutations.setWearing(&document, wearing: wearing, now: Date())
        if document != before {
            WearStore.save(document)
        }
    }
}
