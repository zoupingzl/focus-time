import SwiftUI
import SwiftData

/// 任务页：按任务管理专注，含累计时长与习惯提醒入口。
struct TasksView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \FocusTask.createdAt) private var tasks: [FocusTask]
    @State private var showEditor = false
    @State private var editingTask: FocusTask?

    var body: some View {
        NavigationStack {
            List {
                ForEach(tasks.filter { !$0.isArchived }) { task in
                    Button { editingTask = task } label: {
                        HStack(spacing: 14) {
                            Image(systemName: task.iconName)
                                .font(.title3)
                                .foregroundStyle(.white)
                                .frame(width: 42, height: 42)
                                .background(Circle().fill(Color(hex: task.colorHex)))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(task.name).foregroundStyle(.primary)
                                Text("默认 \(task.defaultMinutes) 分钟 · 累计 \(task.totalFocusedSeconds / 3600) 小时 \((task.totalFocusedSeconds % 3600) / 60) 分")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .onDelete { offsets in
                    let visible = tasks.filter { !$0.isArchived }
                    offsets.forEach { modelContext.delete(visible[$0]) }
                }
            }
            .navigationTitle("任务")
            .toolbar {
                Button { showEditor = true } label: { Image(systemName: "plus") }
            }
            .sheet(isPresented: $showEditor) { TaskEditorView(task: nil) }
            .sheet(item: $editingTask) { TaskEditorView(task: $0) }
            .overlay {
                if tasks.isEmpty {
                    ContentUnavailableView(
                        "还没有任务",
                        systemImage: "checklist",
                        description: Text("点右上角 +，为考研、阅读、工作各建一个任务。")
                    )
                }
            }
        }
    }
}

struct TaskEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let task: FocusTask?
    @State private var name = ""
    @State private var iconName = "book.fill"
    @State private var colorHex = "#FF6B4A"
    @State private var defaultMinutes = 25

    private let icons = ["book.fill", "pencil.and.scribble", "laptopcomputer",
                         "brain.head.profile", "figure.run", "music.note", "briefcase.fill"]
    private let colors = ["#FF6B4A", "#3B82F6", "#22C55E", "#A855F7", "#EC4899", "#F59E0B"]

    var body: some View {
        NavigationStack {
            Form {
                TextField("任务名称", text: $name)
                Section("图标") {
                    HStack {
                        ForEach(icons, id: \.self) { icon in
                            Image(systemName: icon)
                                .padding(8)
                                .background(Circle().fill(iconName == icon ? Color.accentColor.opacity(0.25) : .clear))
                                .onTapGesture { iconName = icon }
                        }
                    }
                }
                Section("颜色") {
                    HStack {
                        ForEach(colors, id: \.self) { hex in
                            Circle()
                                .fill(Color(hex: hex))
                                .frame(width: 30, height: 30)
                                .overlay(Circle().stroke(.primary, lineWidth: colorHex == hex ? 2 : 0))
                                .onTapGesture { colorHex = hex }
                        }
                    }
                }
                Stepper("默认时长 \(defaultMinutes) 分钟", value: $defaultMinutes, in: 5...180, step: 5)
            }
            .navigationTitle(task == nil ? "新建任务" : "编辑任务")
            .toolbar {
                Button("保存") { save() }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .onAppear {
                if let task {
                    name = task.name
                    iconName = task.iconName
                    colorHex = task.colorHex
                    defaultMinutes = task.defaultMinutes
                }
            }
        }
    }

    private func save() {
        if let task {
            task.name = name
            task.iconName = iconName
            task.colorHex = colorHex
            task.defaultMinutes = defaultMinutes
        } else {
            modelContext.insert(FocusTask(name: name, iconName: iconName,
                                          colorHex: colorHex, defaultMinutes: defaultMinutes))
        }
        dismiss()
    }
}
