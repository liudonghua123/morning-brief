import WidgetKit
import SwiftUI

/// Shared App Group used by the Flutter app to publish briefing data.
let appGroupId = "group.com.morningbrief.app"

/// Snapshot of the briefing written from Dart via `HomeWidget.saveWidgetData`.
struct BriefingEntry: TimelineEntry {
    let date: Date
    let title: String
    let temp: String
    let kind: String
    let agenda: String
    let checklist: String
}

struct BriefingProvider: TimelineProvider {
    func placeholder(in context: Context) -> BriefingEntry {
        BriefingEntry(
            date: Date(),
            title: "Good morning",
            temp: "12°  5°~18°",
            kind: "Partly cloudy",
            agenda: "09:30 Standup",
            checklist: "Keys"
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (BriefingEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<BriefingEntry>) -> Void) {
        let entry = loadEntry()
        // Refresh hourly; the app also pushes an update whenever data changes.
        let next = Calendar.current.date(byAdding: .hour, value: 1, to: Date()) ?? Date()
        completion(Timeline(entries: [entry], policy: .after(next)))
    }

    private func loadEntry() -> BriefingEntry {
        let defaults = UserDefaults(suiteName: appGroupId)
        return BriefingEntry(
            date: Date(),
            title: defaults?.string(forKey: "title") ?? "Morning Brief",
            temp: defaults?.string(forKey: "temp") ?? "--",
            kind: defaults?.string(forKey: "kind") ?? "",
            agenda: defaults?.string(forKey: "agenda") ?? "",
            checklist: defaults?.string(forKey: "checklist") ?? ""
        )
    }
}

struct MorningBriefWidgetView: View {
    var entry: BriefingEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(entry.title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.primary)
                .lineLimit(1)

            HStack(alignment: .bottom, spacing: 6) {
                Text(entry.temp)
                    .font(.system(size: 22, weight: .bold))
                Text(entry.kind)
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }

            if !entry.agenda.isEmpty {
                Text(entry.agenda)
                    .font(.system(size: 11))
                    .foregroundColor(.primary)
                    .lineLimit(3)
            }

            if !entry.checklist.isEmpty {
                Text(entry.checklist)
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .lineLimit(4)
            }

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .widgetURL(URL(string: "morningbrief://brief"))
    }
}

struct MorningBriefWidget: Widget {
    let kind: String = "MorningBriefWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: BriefingProvider()) { entry in
            if #available(iOS 17.0, *) {
                MorningBriefWidgetView(entry: entry)
                    .containerBackground(.background, for: .widget)
            } else {
                MorningBriefWidgetView(entry: entry)
                    .padding()
                    .background()
            }
        }
        .configurationDisplayName("Morning Brief")
        .description("Weather, agenda and leaving-home checklist at a glance.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct MorningBriefWidgetBundle: WidgetBundle {
    var body: some Widget {
        MorningBriefWidget()
    }
}
