import Foundation
import EventKit

/// 把专注记录同步为系统日历事件。
/// 需要 Info.plist 的 NSCalendarsUsageDescription（iOS 17 起为
/// NSCalendarsFullAccessUsageDescription）。
final class CalendarService {
    static let shared = CalendarService()
    private init() {}

    private let store = EKEventStore()

    func requestAccess() async {
        _ = try? await store.requestFullAccessToEvents()
    }

    func sync(session: FocusSession) {
        guard EKEventStore.authorizationStatus(for: .event) == .fullAccess else { return }
        let event = EKEvent(eventStore: store)
        event.title = "专注 · \(session.task?.name ?? "自由专注")"
        event.startDate = session.startedAt
        event.endDate = session.endedAt ?? session.startedAt.addingTimeInterval(TimeInterval(session.actualSeconds))
        event.notes = session.reviewNote.isEmpty ? nil : session.reviewNote
        event.calendar = store.defaultCalendarForNewEvents
        do {
            try store.save(event, span: .thisEvent)
            session.calendarEventID = event.eventIdentifier
        } catch {
            // 同步失败不打扰用户，记录保留在 App 内
        }
    }
}
