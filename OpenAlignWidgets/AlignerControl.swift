import AppIntents
import SwiftUI
import WidgetKit

struct AlignerValueProvider: ControlValueProvider {
    var previewValue: Bool { true }

    func currentValue() async throws -> Bool {
        AppGroup.writeWidgetPulse()
        return WearStore.load().isWearing
    }
}

struct AlignerControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: AlignerControlKind.kind, provider: AlignerValueProvider()) { wearing in
            ControlWidgetToggle(
                "Aligners",
                isOn: wearing,
                action: SetAlignerWearingIntent(),
                valueLabel: { isOn in
                    Label(isOn ? "Wearing" : "Out", systemImage: isOn ? "mouth.fill" : "mouth")
                }
            )
        }
        .displayName("Toggle Aligners")
        .description("Take aligners out or put them in. Assign this control to the Action Button.")
    }
}
