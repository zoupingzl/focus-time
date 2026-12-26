import Foundation
import Observation

enum TimerPhase: Equatable {
    case idle
    case running
    case paused
    case finished
}

enum PomodoroStage: Equatable {
    case focus
    case shortBreak
    case longBreak
}

/// 计时状态机。核心原则：只记录 endDate，剩余时间永远用 endDate - now 计算，
/// 因此切后台、锁屏、进程被杀后恢复都准确，不靠 Timer 累加。
@Observable
final class TimerEngine {
    private(set) var phase: TimerPhase = .idle
    private(set) var stage: PomodoroStage = .focus
    private(set) var round: Int = 1

    /// 本次计划总秒数（表盘拖出来的时长）
    var plannedSeconds: Int = 25 * 60
    var mode: SessionMode = .free

    // 番茄钟参数
    var focusMinutes = 25
    var shortBreakMinutes = 5
    var longBreakMinutes = 15
    var roundsBeforeLongBreak = 4

    private var endDate: Date?
    private var remainingWhenPaused: TimeInterval = 0
    private(set) var startedAt: Date?

    /// 当前剩余秒数，UI 用 TimelineView 每秒读一次。
    func remainingSeconds(now: Date = Date()) -> Int {
        switch phase {
        case .idle:     return plannedSeconds
        case .finished: return 0
        case .paused:   return Int(remainingWhenPaused.rounded())
        case .running:
            guard let endDate else { return 0 }
            return max(0, Int(endDate.timeIntervalSince(now).rounded()))
        }
    }

    /// 0...1，表盘扇形填充比例。
    func progress(now: Date = Date()) -> Double {
        guard plannedSeconds > 0 else { return 0 }
        return Double(remainingSeconds(now: now)) / Double(plannedSeconds)
    }

    func start(now: Date = Date()) {
        if mode == .pomodoro, phase == .idle {
            stage = .focus
            round = 1
            plannedSeconds = focusMinutes * 60
        }
        startedAt = now
        endDate = now.addingTimeInterval(TimeInterval(plannedSeconds))
        phase = .running
        NotificationService.shared.scheduleTimerEnd(at: endDate!, stage: stage)
    }

    func pause(now: Date = Date()) {
        guard phase == .running, let endDate else { return }
        remainingWhenPaused = max(0, endDate.timeIntervalSince(now))
        phase = .paused
        NotificationService.shared.cancelTimerEnd()
    }

    func resume(now: Date = Date()) {
        guard phase == .paused else { return }
        endDate = now.addingTimeInterval(remainingWhenPaused)
        phase = .running
        NotificationService.shared.scheduleTimerEnd(at: endDate!, stage: stage)
    }

    /// 提前结束或自然结束，返回实际专注秒数。
    @discardableResult
    func finish(now: Date = Date()) -> Int {
        let actual = plannedSeconds - remainingSeconds(now: now)
        phase = .finished
        NotificationService.shared.cancelTimerEnd()
        return max(0, actual)
    }

    func reset() {
        phase = .idle
        stage = .focus
        round = 1
        endDate = nil
        startedAt = nil
        NotificationService.shared.cancelTimerEnd()
    }

    /// 番茄钟阶段结束时调用，推进到下一阶段并自动开始。
    /// 返回 false 表示一整组番茄钟全部完成。
    func advancePomodoro(now: Date = Date()) -> Bool {
        switch stage {
        case .focus:
            if round >= roundsBeforeLongBreak {
                stage = .longBreak
                plannedSeconds = longBreakMinutes * 60
            } else {
                stage = .shortBreak
                plannedSeconds = shortBreakMinutes * 60
            }
        case .shortBreak:
            round += 1
            stage = .focus
            plannedSeconds = focusMinutes * 60
        case .longBreak:
            phase = .finished
            return false
        }
        startedAt = now
        endDate = now.addingTimeInterval(TimeInterval(plannedSeconds))
        phase = .running
        NotificationService.shared.scheduleTimerEnd(at: endDate!, stage: stage)
        return true
    }
}
