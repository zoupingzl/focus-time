import AppIntents
import Foundation

/// 快捷指令 / Siri：「用「专注时间」专注 25 分钟」。
/// 实际计时状态通过 App Group 的 UserDefaults 与主 App 共享，
/// 主 App 启动/回前台时读取 pendingFocusMinutes 并自动开始。
struct StartFocusIntent: AppIntent {
    static var title: LocalizedStringResource = "开始专注"
    static var description = IntentDescription("打开专注时间并开始一段专注计时。")
    static var openAppWhenRun: Bool = true

    @Parameter(title: "专注分钟数", default: 25)
    var minutes: Int

    func perform() async throws -> some IntentResult {
        let defaults = UserDefaults(suiteName: "group.com.example.focusring")
        defaults?.set(minutes, forKey: "pendingFocusMinutes")
        return .result()
    }
}

struct FocusRingShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StartFocusIntent(),
            phrases: [
                "用 \(.applicationName) 开始专注",
                "在 \(.applicationName) 专注"
            ],
            shortTitle: "开始专注",
            systemImageName: "timer"
        )
    }
}
