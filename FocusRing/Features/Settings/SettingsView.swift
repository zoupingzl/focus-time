import SwiftUI
import FamilyControls

/// 设置页：主题、屏蔽、日历同步、习惯提醒、会员。
struct SettingsView: View {
    @AppStorage("themeID") private var themeID = "coral"
    @AppStorage("shieldingEnabled") private var shieldingEnabled = false
    @AppStorage("calendarSyncEnabled") private var calendarSyncEnabled = false
    @AppStorage("isPremium") private var isPremium = false
    @State private var showPaywall = false
    @Bindable private var screenTime = ScreenTimeService.shared

    var body: some View {
        NavigationStack {
            Form {
                Section("主题配色") {
                    ForEach(FocusTheme.all) { theme in
                        Button {
                            if theme.isPremium && !isPremium {
                                showPaywall = true
                            } else {
                                themeID = theme.id
                            }
                        } label: {
                            HStack {
                                Circle().fill(theme.dial).frame(width: 22, height: 22)
                                Text(theme.name).foregroundStyle(.primary)
                                if theme.isPremium && !isPremium {
                                    Image(systemName: "lock.fill")
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                if themeID == theme.id {
                                    Image(systemName: "checkmark").foregroundStyle(.tint)
                                }
                            }
                        }
                    }
                }

                Section("专注环境") {
                    Toggle("专注时屏蔽分心应用", isOn: $shieldingEnabled)
                        .onChange(of: shieldingEnabled) { _, enabled in
                            if enabled {
                                Task { await ScreenTimeService.shared.requestAuthorization() }
                            }
                        }
                    if shieldingEnabled {
                        Button("选择要屏蔽的应用…") {
                            // 弹出 FamilyActivityPicker，见 ScreenTimeService
                            ScreenTimeService.shared.presentPicker = true
                        }
                    }
                    Toggle("专注记录同步到日历", isOn: $calendarSyncEnabled)
                        .onChange(of: calendarSyncEnabled) { _, enabled in
                            if enabled {
                                Task { await CalendarService.shared.requestAccess() }
                            }
                        }
                }

                Section("习惯提醒") {
                    NavigationLink("设置专注提醒时间") {
                        HabitEditorView()
                    }
                }

                Section {
                    if isPremium {
                        Label("会员已开通", systemImage: "crown.fill")
                    } else {
                        Button("开通会员，解锁全部主题与高级功能") { showPaywall = true }
                    }
                } footer: {
                    Text("免费版包含表盘计时、3 个任务与基础统计。会员解锁无限任务、全部主题、应用屏蔽、背景音与 iCloud 同步。")
                }
            }
            .navigationTitle("设置")
            .sheet(isPresented: $showPaywall) { PaywallView() }
            .familyActivityPicker(isPresented: $screenTime.presentPicker, selection: $screenTime.selection)
        }
    }
}

/// 习惯提醒编辑（简化版：单条每日提醒，可扩展为多条 Habit）。
struct HabitEditorView: View {
    @AppStorage("habitEnabled") private var habitEnabled = false
    @State private var time = Calendar.current.date(
        bySettingHour: 9, minute: 0, second: 0, of: Date()) ?? Date()

    var body: some View {
        Form {
            Toggle("开启每日提醒", isOn: $habitEnabled)
            if habitEnabled {
                DatePicker("提醒时间", selection: $time, displayedComponents: .hourAndMinute)
            }
        }
        .navigationTitle("习惯提醒")
        .onChange(of: habitEnabled) { _, _ in reschedule() }
        .onChange(of: time) { _, _ in reschedule() }
    }

    private func reschedule() {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: time)
        NotificationService.shared.scheduleDailyHabit(
            enabled: habitEnabled, hour: parts.hour ?? 9, minute: parts.minute ?? 0)
    }
}

/// 会员付费墙（StoreKit 2 接入点）。
struct PaywallView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "crown.fill").font(.largeTitle).foregroundStyle(.orange)
            Text("专注时间会员").font(.title2.bold())
            VStack(alignment: .leading, spacing: 10) {
                Label("无限任务与全部主题图标", systemImage: "checkmark.circle.fill")
                Label("专注时屏蔽分心应用", systemImage: "checkmark.circle.fill")
                Label("高级统计、背景音与通知音", systemImage: "checkmark.circle.fill")
                Label("iCloud 多设备同步", systemImage: "checkmark.circle.fill")
            }
            // TODO: 用 StoreKit 2 Product.products(for:) 拉取月/年/终身三档并 purchase()
            Button("查看订阅方案") { }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            Button("恢复购买") { }
                .font(.footnote)
            Button("关闭") { dismiss() }
                .font(.footnote).foregroundStyle(.secondary)
        }
        .padding(32)
    }
}
