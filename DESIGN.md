# 专注时间 — SwiftUI 原生 iOS App 完整设计与代码结构

一款以钟面表盘为核心的可视化专注计时器，功能逻辑对标 Ultimate Focus（拖表盘设时长、按任务专注、番茄钟、统计回顾、应用屏蔽、日历同步、习惯提醒、小组件、快捷指令、多主题），但名称、视觉与代码均为原创设计。

- 平台：iPhone / iPad，iOS 17.0+（SwiftData + Observation）
- 技术：SwiftUI、SwiftData、WidgetKit、App Intents、UserNotifications、EventKit、FamilyControls / ManagedSettings（屏幕使用时间屏蔽）、StoreKit 2、CloudKit（SwiftData 同步）
- 架构：MVVM + Service 层，单向数据流，计时引擎与 UI 解耦

---

## 1. 产品设计

### 1.1 定位
给考研、考公、学习与深度工作人群的「一眼看懂还剩多久」的专注工具。核心差异不是功能多，而是**设时间零思考**：在表盘上拖一下，松手即开始。

### 1.2 信息架构（4 个 Tab）
| Tab | 内容 |
|---|---|
| 专注 | 表盘计时器、任务选择、模式切换（自由 / 番茄钟）、开始/暂停/结束 |
| 任务 | 任务列表（颜色、图标、默认时长、累计专注）、新建/编辑任务、习惯提醒 |
| 统计 | 今日/本周/本月专注时长、任务分布、连续天数、历史记录与回顾 |
| 设置 | 主题配色、通知音/背景音、应用屏蔽、日历同步、iCloud、会员 |

### 1.3 核心交互：可视化表盘
- 表盘一圈 = 60 分钟，每小格 1 分钟、每大格 5 分钟，刻度与数字沿圆周排布。
- 手指沿表盘拖动，扇形区域实时填充表示所选时长，中心大字显示 `25:00`，拖动时有触感反馈（每跨过 5 分钟一震）。
- 超过 60 分钟时整圈填满并进入第二圈（颜色加深），上限 180 分钟；也可用下方快捷键 15 / 25 / 45 / 60 / 90。
- 计时中扇形随时间消退，剩余时间一眼可见；最后 1 分钟扇形变色提醒。
- 长按表盘可微调 ±1 分钟；双击重置。

### 1.4 番茄钟模式
专注 25 分钟 → 短休 5 分钟，4 轮后长休 15 分钟；时长与轮数可调。阶段切换自动通知 + 震动，休息阶段表盘换成绿色系。

### 1.5 结束回顾
计时结束弹出回顾页：本次任务、实际时长、完成度（完成/提前结束）、一句话记录、专注评分 1–5。保存后进入统计，并可同步到系统日历。

### 1.6 视觉设计
- 风格：大面积留白 + 一块高饱和扇形色块，SF Rounded 数字字体，深浅色自适应。
- 主题：内置 12 套配色（免费 4 套，会员解锁全部 + 自定义图标），每套含表盘色、背景色、强调色。
- 动效：扇形填充用 spring 动画；开始计时时表盘轻微缩放呼吸；完成时扇形收拢成点 + 勾选动画。
- 无障碍：支持 Dynamic Type、VoiceOver 朗读剩余时间、降低动态效果。

### 1.7 商业模式（StoreKit 2）
免费：表盘计时、3 个任务、基础统计、4 套主题。
会员（月/年/终身）：无限任务、全部主题与图标、应用屏蔽、高级统计、背景音、iCloud 同步、日历同步。

---

## 2. 代码结构

```
FocusRing/
├── App/
│   ├── FocusRingApp.swift        # @main、SwiftData 容器、根 TabView
│   └── RootView.swift            # 四 Tab 导航
├── Models/
│   ├── FocusTask.swift           # 任务（SwiftData @Model）
│   ├── FocusSession.swift        # 专注记录（SwiftData @Model）
│   ├── Habit.swift               # 习惯提醒
│   └── Theme.swift               # 主题配色定义
├── Features/
│   ├── Timer/
│   │   ├── TimerEngine.swift     # 计时状态机（核心，纯逻辑可单测）
│   │   ├── DialView.swift        # 表盘绘制 + 拖动手势
│   │   └── TimerView.swift       # 专注页
│   ├── Tasks/TasksView.swift     # 任务列表与编辑
│   ├── Stats/StatsView.swift     # 统计图表（Swift Charts）
│   └── Settings/SettingsView.swift
├── Services/
│   ├── NotificationService.swift # 本地通知（结束/习惯提醒）
│   ├── CalendarService.swift     # EventKit 日历同步
│   └── ScreenTimeService.swift   # FamilyControls 应用屏蔽
├── Intents/
│   └── StartFocusIntent.swift    # 快捷指令 / Siri
└── Widgets/
    └── FocusWidget.swift         # 主屏幕小组件（独立 Target）
```

### 2.1 关键设计决策
1. **计时不靠 Timer 累加**：`TimerEngine` 只记录 `endDate`，剩余时间 = `endDate - now`，UI 用 `TimelineView` 每秒刷新。切后台、锁屏、杀进程后恢复都准确。
2. **状态机**：`idle → running ⇄ paused → finished`，番茄钟在此之上叠加阶段（focus / shortBreak / longBreak）与轮次。
3. **持久化**：SwiftData 存任务/记录/习惯；开启 CloudKit 后自动 iCloud 同步（会员功能用开关控制容器配置）。
4. **应用屏蔽**：FamilyControls 需向 Apple 申请 `com.apple.developer.family-controls` entitlement，审核通过后用 `ManagedSettingsStore` 在专注期间屏蔽用户自选 App/网站，结束自动解除。
5. **小组件与快捷指令**通过 App Group 共享 `UserDefaults` / SwiftData 容器，读取今日专注与当前计时状态。

### 2.2 权限清单（Info.plist / Entitlements）
| 能力 | 用途 | 说明 |
|---|---|---|
| UserNotifications | 计时结束、习惯提醒 | 首次开始计时时请求 |
| EventKit（NSCalendarsUsageDescription） | 专注记录同步日历 | 设置中开启时请求 |
| FamilyControls | 应用屏蔽 | 需 Apple 专项审核 entitlement |
| App Groups | 小组件共享数据 | 主 App 与 Widget 同组 |
| iCloud / CloudKit | 记录同步 | SwiftData + CloudKit 容器 |
| Background Modes | 无需 | 靠 endDate + 本地通知，不需后台运行 |

---

## 3. 在 Xcode 中跑起来

1. Xcode 新建 iOS App 工程，Interface 选 SwiftUI，Storage 选 SwiftData，部署目标 iOS 17。
2. 把本目录 `FocusRing/` 下的源码拖入工程（保持文件夹引用），删除模板自带的 `ContentView.swift` 与默认 Model。
3. 新建 Widget Extension Target，把 `Widgets/FocusWidget.swift` 放进去；主 App 与 Widget 开启同一个 App Group。
4. Signing & Capabilities 按 2.2 表添加能力；应用屏蔽需先在 Apple Developer 后台申请 FamilyControls entitlement，未获批前可先注释 `ScreenTimeService` 的屏蔽调用，其余功能不受影响。
5. 真机运行：拖表盘设时长 → 开始 → 锁屏等通知 → 结束写回顾 → 统计页查看。

> 说明：这套代码是在无 Xcode 环境下编写的完整工程源码结构，未经 Xcode 编译验证；首次导入如有个别 API 细节报错，按 Xcode 提示微调即可，架构与逻辑不变。

## 4. 后续迭代路线
- v1.0：表盘计时、任务、番茄钟、统计、回顾、主题、通知
- v1.1：小组件、快捷指令、习惯提醒、日历同步
- v1.2：应用屏蔽（等 entitlement）、iCloud 同步、会员订阅
- v2.0：Apple Watch 表盘计时、Live Activity / 灵动岛、专注房间（多人同步）
