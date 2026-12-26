import SwiftUI
import SwiftData
import Charts

/// 统计页：今日/本周时长、近 7 天柱状图、任务分布、历史回顾。
struct StatsView: View {
    @Query(sort: \FocusSession.startedAt, order: .reverse) private var sessions: [FocusSession]

    private var calendar: Calendar { .current }

    private var todaySeconds: Int {
        sessions
            .filter { calendar.isDateInToday($0.startedAt) }
            .reduce(0) { $0 + $1.actualSeconds }
    }

    private var weekSeconds: Int {
        let start = calendar.dateInterval(of: .weekOfYear, for: Date())?.start ?? Date()
        return sessions
            .filter { $0.startedAt >= start }
            .reduce(0) { $0 + $1.actualSeconds }
    }

    /// 近 7 天每天的专注分钟数。
    private var last7Days: [(day: Date, minutes: Int)] {
        (0..<7).reversed().map { offset in
            let day = calendar.startOfDay(for: calendar.date(byAdding: .day, value: -offset, to: Date())!)
            let minutes = sessions
                .filter { calendar.isDate($0.startedAt, inSameDayAs: day) }
                .reduce(0) { $0 + $1.actualSeconds } / 60
            return (day, minutes)
        }
    }

    /// 按任务汇总分钟数，降序。
    private var byTask: [(name: String, minutes: Int, colorHex: String)] {
        var totals: [String: (Int, String)] = [:]
        for session in sessions {
            let name = session.task?.name ?? "自由专注"
            let hex = session.task?.colorHex ?? "#9CA3AF"
            totals[name] = ((totals[name]?.0 ?? 0) + session.actualSeconds / 60, hex)
        }
        return totals
            .map { (name: $0.key, minutes: $0.value.0, colorHex: $0.value.1) }
            .sorted { $0.minutes > $1.minutes }
    }

    /// 连续专注天数（从今天或昨天往回数）。
    private var streakDays: Int {
        let days = Set(sessions.map { calendar.startOfDay(for: $0.startedAt) })
        var streak = 0
        var cursor = calendar.startOfDay(for: Date())
        if !days.contains(cursor) {
            cursor = calendar.date(byAdding: .day, value: -1, to: cursor)!
        }
        while days.contains(cursor) {
            streak += 1
            cursor = calendar.date(byAdding: .day, value: -1, to: cursor)!
        }
        return streak
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        summaryCard(title: "今日", value: "\(todaySeconds / 60) 分钟")
                        summaryCard(title: "本周", value: "\(weekSeconds / 3600) 小时 \((weekSeconds % 3600) / 60) 分")
                        summaryCard(title: "连续", value: "\(streakDays) 天")
                    }
                }

                Section("近 7 天") {
                    Chart(last7Days, id: \.day) { item in
                        BarMark(
                            x: .value("日期", item.day, unit: .day),
                            y: .value("分钟", item.minutes)
                        )
                        .foregroundStyle(Color.accentColor)
                        .cornerRadius(4)
                    }
                    .frame(height: 160)
                }

                Section("任务分布") {
                    ForEach(byTask, id: \.name) { item in
                        HStack {
                            Circle().fill(Color(hex: item.colorHex)).frame(width: 10, height: 10)
                            Text(item.name)
                            Spacer()
                            Text("\(item.minutes) 分钟").foregroundStyle(.secondary)
                        }
                    }
                }

                Section("历史记录") {
                    ForEach(sessions.prefix(30)) { session in
                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Text(session.task?.name ?? "自由专注")
                                Spacer()
                                Text("\(session.actualSeconds / 60) 分钟")
                                    .foregroundStyle(.secondary)
                            }
                            Text(session.startedAt, format: .dateTime.month().day().hour().minute())
                                .font(.caption).foregroundStyle(.secondary)
                            if !session.reviewNote.isEmpty {
                                Text(session.reviewNote)
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("统计")
        }
    }

    private func summaryCard(title: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.headline)
            Text(title).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}
