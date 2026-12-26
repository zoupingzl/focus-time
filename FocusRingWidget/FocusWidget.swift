import WidgetKit
import SwiftUI

// ⚠️ 本文件放在 Widget Extension Target 中，不是主 App Target。
// 数据通过 App Group（group.com.example.focusring）的 UserDefaults 共享：
// 主 App 每次专注结束时写入 todayMinutes，小组件只读展示。

struct FocusEntry: TimelineEntry {
    let date: Date
    let todayMinutes: Int
}

struct FocusProvider: TimelineProvider {
    func placeholder(in context: Context) -> FocusEntry {
        FocusEntry(date: Date(), todayMinutes: 50)
    }

    func getSnapshot(in context: Context, completion: @escaping (FocusEntry) -> Void) {
        completion(currentEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<FocusEntry>) -> Void) {
        // 每小时刷新一次；专注结束时主 App 调用 WidgetCenter.reloadAllTimelines() 立即刷新
        let next = Calendar.current.date(byAdding: .hour, value: 1, to: Date())!
        completion(Timeline(entries: [currentEntry()], policy: .after(next)))
    }

    private func currentEntry() -> FocusEntry {
        let defaults = UserDefaults(suiteName: "group.com.example.focusring")
        return FocusEntry(date: Date(), todayMinutes: defaults?.integer(forKey: "todayMinutes") ?? 0)
    }
}

struct FocusWidgetView: View {
    let entry: FocusEntry

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: "timer")
                .font(.title3)
                .foregroundStyle(.orange)
            Text("\(entry.todayMinutes) 分钟")
                .font(.headline)
            Text("今日专注")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .containerBackground(.background, for: .widget)
    }
}

struct FocusWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "FocusWidget", provider: FocusProvider()) { entry in
            FocusWidgetView(entry: entry)
        }
        .configurationDisplayName("今日专注")
        .description("查看今天的专注时长，点按打开专注时间。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
