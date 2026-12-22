import SwiftUI
import WidgetKit

struct StatusEntry: TimelineEntry {
    var date: Date
    var wearing: Bool
    var worn: Int64
    var goalMinutes: Int
    var available: Bool
}

struct StatusProvider: TimelineProvider {
    func placeholder(in context: Context) -> StatusEntry {
        StatusEntry(date: Date(), wearing: true, worn: 20 * WearMath.hour + 21 * WearMath.minute, goalMinutes: 1320, available: true)
    }

    func getSnapshot(in context: Context, completion: @escaping (StatusEntry) -> Void) {
        completion(entry(at: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StatusEntry>) -> Void) {
        AppGroup.writeWidgetPulse()
        let now = Date()
        let entries = (0..<60).map { minute in
            entry(at: now.addingTimeInterval(Double(minute) * 60))
        }
        completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(3600))))
    }

    private func entry(at date: Date) -> StatusEntry {
        let shared = WearStore.loadShared()
        guard let document = shared.document, shared.groupAvailable else {
            return StatusEntry(date: date, wearing: false, worn: 0, goalMinutes: 1320, available: false)
        }
        let stats = WearMath.today(document, now: date)
        return StatusEntry(date: date, wearing: document.isWearing, worn: stats.worn, goalMinutes: document.settings.dailyGoalMinutes, available: true)
    }
}

struct StatusWidgetView: View {
    @Environment(\.widgetFamily) private var family
    var entry: StatusEntry

    private var progress: Double {
        let goal = Int64(entry.goalMinutes) * WearMath.minute
        guard goal > 0 else { return 0 }
        return min(1, Double(entry.worn) / Double(goal))
    }

    var body: some View {
        if !entry.available {
            unavailable
        } else {
            switch family {
            case .accessoryCircular:
                Gauge(value: progress) {
                    Text(entry.wearing ? "In" : "Out")
                }
                .gaugeStyle(.accessoryCircular)
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.wearing ? "Wearing" : "Out")
                        .font(.headline)
                    Text("\(WearMath.compactDuration(entry.worn)) worn")
                        .font(.caption)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            case .accessoryInline:
                Text("\(entry.wearing ? "Wearing" : "Out") · \(WearMath.compactDuration(entry.worn))")
            default:
                home
            }
        }
    }

    private var home: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Circle()
                    .fill(entry.wearing ? WidgetPalette.green : WidgetPalette.orange)
                    .frame(width: 8, height: 8)
                Text(entry.wearing ? "WEARING" : "OUT")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(entry.wearing ? WidgetPalette.green : WidgetPalette.orange)
            }
            Text(WearMath.compactDuration(entry.worn))
                .font(.system(size: 28, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
            Text("worn today")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Color(white: 0.68))
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.12))
                    Capsule().fill(WidgetPalette.green).frame(width: geo.size.width * progress)
                }
            }
            .frame(height: 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private var unavailable: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("App Group unavailable")
                .font(.caption.weight(.semibold))
            Text("Open OpenAlign once")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

enum WidgetPalette {
    static let green = Color(red: 16 / 255, green: 185 / 255, blue: 129 / 255)
    static let orange = Color(red: 249 / 255, green: 115 / 255, blue: 22 / 255)
}

struct StatusWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "com.local.openalign.status", provider: StatusProvider()) { entry in
            StatusWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    Color.black
                }
        }
        .configurationDisplayName("Aligner Status")
        .description("Wearing status and time worn today.")
        .supportedFamilies([
            .systemSmall,
            .systemMedium,
            .accessoryCircular,
            .accessoryRectangular,
            .accessoryInline
        ])
    }
}
