import Foundation
import SwiftData

/// 一个专注任务，如「考研数学」「写代码」。
@Model
final class FocusTask {
    var id: UUID = UUID()
    var name: String = ""
    var iconName: String = "book.fill"      // SF Symbol
    var colorHex: String = "#FF6B4A"
    var defaultMinutes: Int = 25
    var createdAt: Date = Date()
    var isArchived: Bool = false

    @Relationship(deleteRule: .cascade, inverse: \FocusSession.task)
    var sessions: [FocusSession] = []

    init(name: String, iconName: String = "book.fill",
         colorHex: String = "#FF6B4A", defaultMinutes: Int = 25) {
        self.name = name
        self.iconName = iconName
        self.colorHex = colorHex
        self.defaultMinutes = defaultMinutes
    }

    var totalFocusedSeconds: Int { sessions.reduce(0) { $0 + $1.actualSeconds } }
}
