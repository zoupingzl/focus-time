import SwiftUI

struct RootView: View {
    var body: some View {
        TabView {
            TimerView()
                .tabItem { Label("专注", systemImage: "timer") }
            TasksView()
                .tabItem { Label("任务", systemImage: "checklist") }
            StatsView()
                .tabItem { Label("统计", systemImage: "chart.bar.fill") }
            SettingsView()
                .tabItem { Label("设置", systemImage: "gearshape.fill") }
        }
    }
}
