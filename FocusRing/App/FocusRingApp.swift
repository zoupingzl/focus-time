import SwiftUI
import SwiftData

@main
struct FocusRingApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(for: [FocusTask.self, FocusSession.self, Habit.self])
        // 会员开启 iCloud 同步时，改用带 CloudKit 的 ModelConfiguration：
        // let config = ModelConfiguration(cloudKitDatabase: .automatic)
    }
}
