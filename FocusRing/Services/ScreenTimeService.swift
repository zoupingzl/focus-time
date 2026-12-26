import Foundation
import FamilyControls
import ManagedSettings
import Observation

/// 专注期间屏蔽分心应用（屏幕使用时间 API）。
///
/// 上架前置条件：向 Apple 申请 FamilyControls entitlement
/// （com.apple.developer.family-controls），审核通过后在
/// Signing & Capabilities 中开启。未获批时本服务的所有调用
/// 都会静默失败，不影响计时等其他功能。
@Observable
final class ScreenTimeService {
    static let shared = ScreenTimeService()
    private init() {}

    /// 设置页点击「选择要屏蔽的应用」时置 true，由 View 弹出 FamilyActivityPicker。
    var presentPicker = false

    /// 用户选中的要屏蔽的应用/类别/网站，应持久化到 App Group 容器。
    var selection = FamilyActivitySelection()

    private let store = ManagedSettingsStore()

    func requestAuthorization() async {
        try? await AuthorizationCenter.shared.requestAuthorization(for: .individual)
    }

    func beginShieldingIfEnabled() {
        guard UserDefaults.standard.bool(forKey: "shieldingEnabled") else { return }
        store.shield.applications = selection.applicationTokens.isEmpty
            ? nil : selection.applicationTokens
        store.shield.applicationCategories = selection.categoryTokens.isEmpty
            ? nil : .specific(selection.categoryTokens)
        store.shield.webDomains = selection.webDomainTokens.isEmpty
            ? nil : selection.webDomainTokens
    }

    func endShielding() {
        store.shield.applications = nil
        store.shield.applicationCategories = nil
        store.shield.webDomains = nil
    }
}

// 设置页中弹出选择器的 SwiftUI 接法（示例）：
//
// .familyActivityPicker(
//     isPresented: $screenTime.presentPicker,
//     selection: $screenTime.selection
// )
