import Foundation
import UserNotifications

final class TaskNotifications: NSObject, UNUserNotificationCenterDelegate {
    static let shared = TaskNotifications()

    weak var store: TaskStore?

    private let center = UNUserNotificationCenter.current()
    private let categoryID = "PARADIGM_DEADLINE"
    private let archiveAction = "ARCHIVE"
    private let keepAction = "KEEP"

    func configure(store: TaskStore) {
        self.store = store
        center.delegate = self
        let archive = UNNotificationAction(
            identifier: archiveAction,
            title: "В АРХИВ",
            options: [.destructive]
        )
        let keep = UNNotificationAction(
            identifier: keepAction,
            title: "ОСТАВИТЬ",
            options: []
        )
        let category = UNNotificationCategory(
            identifier: categoryID,
            actions: [archive, keep],
            intentIdentifiers: [],
            options: []
        )
        center.setNotificationCategories([category])
    }

    func schedule(task: ParadigmTask) {
        cancel(taskID: task.id)
        guard !task.archived, !task.keepOnTimeline else { return }
        let today = Cal.startOfDay(Date())
        guard Cal.startOfDay(task.end) >= today else { return }

        let reminderDate = Cal.addDays(-1, to: task.end)
        let reminderAt = Cal.calendar.date(
            bySettingHour: 9,
            minute: 0,
            second: 0,
            of: reminderDate
        ) ?? Cal.addDays(-1, to: task.end)
        let now = Date()
        let isTomorrow = Cal.daysBetween(today, task.end) == 1

        let content = UNMutableNotificationContent()
        content.title = "PARADIGM · завершение"
        content.body = "«\(task.title)» завершается. Отправить в архив?"
        content.sound = .default
        content.categoryIdentifier = categoryID
        content.userInfo = ["taskID": task.id.uuidString]

        let trigger: UNNotificationTrigger?
        if reminderAt > now {
            var components = Cal.calendar.dateComponents([.year, .month, .day, .hour, .minute], from: reminderAt)
            components.second = 0
            trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        } else if isTomorrow {
            trigger = UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)
        } else {
            trigger = nil
        }
        guard let trigger else { return }

        let request = UNNotificationRequest(
            identifier: notificationID(task.id),
            content: content,
            trigger: trigger
        )
        center.requestAuthorization(options: [.alert, .sound]) { [weak self] granted, _ in
            guard granted, self != nil else { return }
            self?.center.add(request, withCompletionHandler: nil)
        }
    }

    func cancel(taskID: UUID) {
        center.removePendingNotificationRequests(withIdentifiers: [notificationID(taskID)])
        center.removeDeliveredNotifications(withIdentifiers: [notificationID(taskID)])
    }

    func cancelAll() {
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()
    }

    private func notificationID(_ id: UUID) -> String {
        "paradigm-deadline-\(id.uuidString)"
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let info = response.notification.request.content.userInfo
        guard let raw = info["taskID"] as? String, let id = UUID(uuidString: raw) else {
            completionHandler()
            return
        }
        let action = response.actionIdentifier
        DispatchQueue.main.async { [weak self] in
            guard let self, let store = self.store else {
                completionHandler()
                return
            }
            switch action {
            case self.archiveAction:
                store.archive(id)
            case self.keepAction:
                store.keepOnTimeline(id, keep: true)
            default:
                break
            }
            completionHandler()
        }
    }
}
