import Foundation
import SwiftData

/// 习惯提醒：每周固定几天、固定时间提醒开始专注。
@Model
final class Habit {
    var id: UUID = UUID()
    var task: FocusTask?
    var hour: Int = 9
    var minute: Int = 0
    /// 1 = 周日 ... 7 = 周六，与 Calendar 的 weekday 一致
    var weekdays: [Int] = [2, 3, 4, 5, 6]
    var isEnabled: Bool = true

    init(task: FocusTask?, hour: Int, minute: Int, weekdays: [Int]) {
        self.task = task
        self.hour = hour
        self.minute = minute
        self.weekdays = weekdays
    }
}
