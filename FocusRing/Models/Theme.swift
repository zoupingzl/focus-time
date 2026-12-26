import SwiftUI

/// 一套配色主题：表盘扇形色、背景色、强调色。
struct FocusTheme: Identifiable, Hashable {
    let id: String
    let name: String
    let dial: Color
    let background: Color
    let accent: Color
    let isPremium: Bool

    static let all: [FocusTheme] = [
        .init(id: "coral",  name: "珊瑚橙", dial: .orange,  background: Color(.systemBackground), accent: .orange,  isPremium: false),
        .init(id: "ocean",  name: "深海蓝", dial: .blue,    background: Color(.systemBackground), accent: .blue,    isPremium: false),
        .init(id: "forest", name: "森林绿", dial: .green,   background: Color(.systemBackground), accent: .green,   isPremium: false),
        .init(id: "grape",  name: "葡萄紫", dial: .purple,  background: Color(.systemBackground), accent: .purple,  isPremium: false),
        .init(id: "ink",    name: "墨夜",   dial: .white,   background: .black,                   accent: .yellow,  isPremium: true),
        .init(id: "sakura", name: "樱粉",   dial: .pink,    background: Color(.systemBackground), accent: .pink,    isPremium: true),
        // 会员主题继续在此追加，目标 12 套以上。
    ]
}

extension Color {
    /// "#RRGGBB" -> Color，任务颜色存储用。
    init(hex: String) {
        var value: UInt64 = 0
        Scanner(string: hex.replacingOccurrences(of: "#", with: "")).scanHexInt64(&value)
        self.init(
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }
}
