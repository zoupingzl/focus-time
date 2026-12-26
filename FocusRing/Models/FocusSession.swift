import Foundation
import SwiftData

enum SessionMode: String, Codable {
    case free       // 自由计时
    case pomodoro   // 番茄钟
}

/// 一次专注记录，结束后写回顾。
@Model
final class FocusSession {
    var id: UUID = UUID()
    var task: FocusTask?
    var modeRaw: String = SessionMode.free.rawValue
    var plannedSeconds: Int = 1500
    var actualSeconds: Int = 0
    var startedAt: Date = Date()
    var endedAt: Date?
    var isCompleted: Bool = false       // 是否完整走完（非提前结束）
    var reviewNote: String = ""         // 一句话回顾
    var rating: Int = 0                 // 专注评分 1...5，0 = 未评
    var calendarEventID: String?        // 同步到日历后的事件 ID

    var mode: SessionMode {
        get { SessionMode(rawValue: modeRaw) ?? .free }
        set { modeRaw = newValue.rawValue }
    }

    init(task: FocusTask?, mode: SessionMode, plannedSeconds: Int, startedAt: Date = Date()) {
        self.task = task
        self.modeRaw = mode.rawValue
        self.plannedSeconds = plannedSeconds
        self.startedAt = startedAt
    }
}
