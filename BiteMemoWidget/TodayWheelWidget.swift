import SwiftUI
import WidgetKit

struct TodayWheelEntry: TimelineEntry {
    let date: Date
    let wheelID: UUID?
    let wheelName: String
    let foodName: String
    let note: String

    var spinURL: URL {
        if let wheelID {
            return URL(string: "bitememo://spin?wheelID=\(wheelID.uuidString)")!
        }
        return URL(string: "bitememo://spin/normal")!
    }
}

struct TodayWheelProvider: TimelineProvider {
    func placeholder(in context: Context) -> TodayWheelEntry {
        TodayWheelEntry(date: .now, wheelID: nil, wheelName: "正常", foodName: "盖饭", note: "今天先转一转")
    }

    func getSnapshot(in context: Context, completion: @escaping (TodayWheelEntry) -> Void) {
        completion(Self.entry(for: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TodayWheelEntry>) -> Void) {
        let now = Date()
        let entry = Self.entry(for: now)
        let nextRefresh = Calendar.current.nextDate(
            after: now,
            matching: DateComponents(hour: 5, minute: 0),
            matchingPolicy: .nextTime
        ) ?? now.addingTimeInterval(60 * 60 * 6)
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }

    private static func entry(for date: Date) -> TodayWheelEntry {
        if let snapshot = WidgetSnapshotStore.load(),
           let wheel = preferredWheel(from: snapshot),
           let option = preferredOption(from: wheel, date: date) {
            return TodayWheelEntry(
                date: date,
                wheelID: wheel.id,
                wheelName: wheel.title,
                foodName: option.title,
                note: note(for: option, wheel: wheel)
            )
        }

        let suggestions: [(String, String)] = [
            ("盖饭", "稳稳吃饱"),
            ("面条", "热乎一点"),
            ("饺子", "今天轻松点"),
            ("麻辣烫", "加点喜欢的菜"),
            ("轻食碗", "清爽一餐"),
            ("双堡", "奖励一下")
        ]
        let day = Calendar.current.ordinality(of: .day, in: .year, for: date) ?? 0
        let suggestion = suggestions[day % suggestions.count]
        return TodayWheelEntry(date: date, wheelID: nil, wheelName: "正常", foodName: suggestion.0, note: suggestion.1)
    }

    private static func preferredWheel(from snapshot: WidgetDataSnapshot) -> WidgetWheelSnapshot? {
        let available = snapshot.wheels.filter { !$0.options.isEmpty }
        return available.first { $0.kindRaw == "normal" } ?? available.first
    }

    private static func preferredOption(from wheel: WidgetWheelSnapshot, date: Date) -> WidgetOptionSnapshot? {
        guard !wheel.options.isEmpty else { return nil }
        let day = Calendar.current.ordinality(of: .day, in: .year, for: date) ?? 0
        let stableWheelSeed = wheel.id.uuidString.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        return wheel.options[(day + stableWheelSeed) % wheel.options.count]
    }

    private static func note(for option: WidgetOptionSnapshot, wheel: WidgetWheelSnapshot) -> String {
        if !option.detail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return option.detail
        }
        if let tag = option.tags.first {
            return "#\(tag) / \(wheel.title)"
        }
        return "来自\(wheel.title)"
    }
}

struct TodayWheelWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: TodayWheelEntry

    var body: some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(
                colors: [
                    Color(red: 0.98, green: 0.91, blue: 0.84),
                    Color(red: 0.93, green: 0.98, blue: 0.94)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 7) {
                    Image(systemName: "circle.grid.cross.fill")
                        .foregroundStyle(Color(red: 0.27, green: 0.63, blue: 0.56))
                    Text("今日转盘")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Spacer(minLength: 4)
                    Text(entry.wheelName)
                        .font(.caption2.weight(.semibold))
                        .lineLimit(1)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .background(.white.opacity(0.62), in: Capsule())
                        .foregroundStyle(Color(red: 0.27, green: 0.63, blue: 0.56))
                }

                Spacer(minLength: 4)

                Text(entry.foodName)
                    .font(family == .systemSmall ? .title2.weight(.bold) : .largeTitle.weight(.bold))
                    .foregroundStyle(Color(red: 0.18, green: 0.16, blue: 0.13))
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)

                Text(entry.note)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                Spacer(minLength: 2)

                Label("打开开转", systemImage: "play.circle.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color(red: 0.88, green: 0.26, blue: 0.20))
            }
            .padding(16)
        }
        .containerBackground(.clear, for: .widget)
        .widgetURL(entry.spinURL)
    }
}

struct TodayWheelWidget: Widget {
    let kind = "TodayWheelWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: TodayWheelProvider()) { entry in
            TodayWheelWidgetView(entry: entry)
        }
        .configurationDisplayName("今日转盘")
        .description("每天给你一个吃饭灵感，点一下打开食光记开转。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct BiteMemoWidgetBundle: WidgetBundle {
    var body: some Widget {
        TodayWheelWidget()
    }
}
