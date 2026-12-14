import AppIntents

struct OpenAlignShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: ToggleAlignersIntent(),
            phrases: [
                "Toggle aligners in \(.applicationName)",
                "Toggle my aligners with \(.applicationName)"
            ],
            shortTitle: "Toggle Aligners",
            systemImageName: "mouth"
        )
        AppShortcut(
            intent: TakeOutAlignersIntent(),
            phrases: [
                "Take out aligners in \(.applicationName)",
                "Take my aligners out with \(.applicationName)"
            ],
            shortTitle: "Take Out Aligners",
            systemImageName: "square"
        )
        AppShortcut(
            intent: PutInAlignersIntent(),
            phrases: [
                "Put in aligners in \(.applicationName)",
                "Put my aligners in with \(.applicationName)"
            ],
            shortTitle: "Put In Aligners",
            systemImageName: "play.fill"
        )
    }
}
