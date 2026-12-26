import Foundation
import UserNotifications

/// 本地通知：计时结束提醒 + 每日习惯提醒。
/// 计时本身不依赖通知，通知只负责把用户叫回来。
final class NotificationService {
    static let shared = NotificationService()
    private init() {}

    private let center = UNUserNotificationCenter.current()
    private let timerEndID = "focus.timer.end"
    private let habitID = "focus.habit.daily"

    func requestAuthorization() async {
        _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
    }

    func scheduleTimerEnd(at date: Date, stage: PomodoroStage) {
        cancelTimerEnd()
        let content = UNMutableNotificationContent()
        switch stage {
        case .focus:
            content.title = "专注完成"
            content.body = "这一轮结束了，休息一下，写句回顾吧。"
        case .shortBreak, .longBreak:
            content.title = "休息结束"
            content.body = "回到表盘，开始下一轮专注。"
        }
        content.sound = .default
        let interval = max(1, date.timeIntervalSinceNow)
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        center.add(UNNotificationRequest(identifier: timerEndID, content: content, trigger: trigger))
    }

    func cancelTimerEnd() {
        center.removePendingNotificationRequests(withIdentifiers: [timerEndID])
    }

    func scheduleDailyHabit(enabled: Bool, hour: Int, minute: Int) {
        center.removePendingNotificationRequests(withIdentifiers: [habitID])
        guard enabled else { return }
        let content = UNMutableNotificationContent()
        content.title = "该专注了"
        content.body = "拖一下表盘，开始今天的专注。"
        content.sound = .default
        var components = DateComponents()
        components.hour = hour
        components.minute = minute
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        center.add(UNNotificationRequest(identifier: habitID, content: content, trigger: trigger))
    }
}
