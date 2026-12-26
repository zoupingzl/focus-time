import SwiftUI
import SwiftData

/// 专注页：选任务 → 拖表盘设时长 → 开始 → 结束写回顾。
struct TimerView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \FocusTask.createdAt) private var tasks: [FocusTask]
    @AppStorage("themeID") private var themeID = "coral"

    @State private var engine = TimerEngine()
    @State private var selectedTask: FocusTask?
    @State private var showReview = false
    @State private var lastSession: FocusSession?

    private var theme: FocusTheme {
        FocusTheme.all.first { $0.id == themeID } ?? FocusTheme.all[0]
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                modePicker
                taskPicker
                dial
                quickPresets
                controls
            }
            .padding()
            .background(theme.background)
            .navigationTitle("专注")
            .sheet(isPresented: $showReview) {
                if let lastSession {
                    ReviewView(session: lastSession)
                }
            }
        }
    }

    // MARK: - 子视图

    private var modePicker: some View {
        Picker("模式", selection: Binding(get: { engine.mode }, set: { engine.mode = $0 })) {
            Text("自由计时").tag(SessionMode.free)
            Text("番茄钟").tag(SessionMode.pomodoro)
        }
        .pickerStyle(.segmented)
        .disabled(engine.phase == .running)
    }

    private var taskPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack {
                ForEach(tasks.filter { !$0.isArchived }) { task in
                    Button {
                        selectedTask = task
                        if engine.phase == .idle {
                            engine.plannedSeconds = task.defaultMinutes * 60
                        }
                    } label: {
                        Label(task.name, systemImage: task.iconName)
                            .padding(.horizontal, 12).padding(.vertical, 8)
                            .background(
                                Capsule().fill(
                                    selectedTask?.id == task.id
                                        ? Color(hex: task.colorHex).opacity(0.25)
                                        : Color.secondary.opacity(0.12)
                                )
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var dial: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let remaining = engine.remainingSeconds(now: context.date)
            ZStack {
                DialView(
                    minutes: Double(remaining) / 60,
                    color: engine.stage == .focus ? theme.dial : .green,
                    isInteractive: engine.phase == .idle
                ) { picked in
                    engine.plannedSeconds = picked * 60
                }
                VStack(spacing: 4) {
                    Text(timeText(remaining))
                        .font(.system(size: 56, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                    Text(stageText)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .onChange(of: remaining) { _, newValue in
                if engine.phase == .running && newValue == 0 {
                    handleStageEnd()
                }
            }
        }
        .frame(maxWidth: 340)
    }

    private var quickPresets: some View {
        HStack(spacing: 12) {
            ForEach([15, 25, 45, 60, 90], id: \.self) { minutes in
                Button("\(minutes)分") {
                    engine.plannedSeconds = minutes * 60
                }
                .buttonStyle(.bordered)
                .disabled(engine.phase != .idle)
            }
        }
    }

    private var controls: some View {
        HStack(spacing: 20) {
            switch engine.phase {
            case .idle, .finished:
                Button("开始专注") { start() }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
            case .running:
                Button("暂停") { engine.pause() }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                Button("结束") { finish(completed: false) }
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                    .controlSize(.large)
            case .paused:
                Button("继续") { engine.resume() }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                Button("结束") { finish(completed: false) }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
            }
        }
    }

    // MARK: - 逻辑

    private var stageText: String {
        guard engine.mode == .pomodoro else { return selectedTask?.name ?? "自由专注" }
        switch engine.stage {
        case .focus:      return "番茄钟 · 第 \(engine.round) 轮专注"
        case .shortBreak: return "短休一下"
        case .longBreak:  return "长休，放松眼睛"
        }
    }

    private func timeText(_ seconds: Int) -> String {
        String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }

    private func start() {
        Task { await NotificationService.shared.requestAuthorization() }
        engine.start()
        ScreenTimeService.shared.beginShieldingIfEnabled()
    }

    private func handleStageEnd() {
        if engine.mode == .pomodoro, engine.advancePomodoro() {
            return  // 自动进入休息/下一轮
        }
        finish(completed: true)
    }

    private func finish(completed: Bool) {
        let actual = engine.finish()
        ScreenTimeService.shared.endShielding()
        let session = FocusSession(
            task: selectedTask,
            mode: engine.mode,
            plannedSeconds: engine.plannedSeconds,
            startedAt: engine.startedAt ?? Date()
        )
        session.actualSeconds = actual
        session.endedAt = Date()
        session.isCompleted = completed
        modelContext.insert(session)
        lastSession = session
        engine.reset()
        showReview = true
    }
}

/// 结束回顾：评分 + 一句话记录，可同步日历。
struct ReviewView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var session: FocusSession
    @AppStorage("calendarSyncEnabled") private var calendarSyncEnabled = false

    var body: some View {
        NavigationStack {
            Form {
                Section("本次专注") {
                    LabeledContent("任务", value: session.task?.name ?? "自由专注")
                    LabeledContent("实际时长", value: "\(session.actualSeconds / 60) 分钟")
                    LabeledContent("状态", value: session.isCompleted ? "已完成" : "提前结束")
                }
                Section("专注评分") {
                    HStack {
                        ForEach(1...5, id: \.self) { star in
                            Image(systemName: star <= session.rating ? "star.fill" : "star")
                                .foregroundStyle(.orange)
                                .onTapGesture { session.rating = star }
                        }
                    }
                }
                Section("一句话回顾") {
                    TextField("这次专注怎么样？", text: $session.reviewNote, axis: .vertical)
                }
            }
            .navigationTitle("回顾")
            .toolbar {
                Button("保存") {
                    if calendarSyncEnabled {
                        CalendarService.shared.sync(session: session)
                    }
                    dismiss()
                }
            }
        }
    }
}
