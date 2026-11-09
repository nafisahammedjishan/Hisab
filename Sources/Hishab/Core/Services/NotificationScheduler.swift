import Foundation
import UserNotifications

public struct NotificationScheduler {

    /// Requests authorization for local notifications.
    @discardableResult
    public static func requestAuthorization() async -> Bool {
        do {
            let center = UNUserNotificationCenter.current()
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            return granted
        } catch {
            print("Failed to request notification permission: \(error)")
            return false
        }
    }

    /// Schedules daily 9:00 PM reminder for students to record their day's expenses.
    public static func scheduleDailyEveningReminder(
        hour: Int = 21,
        minute: Int = 0,
        useBangla: Bool = false
    ) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["hishab_daily_reminder"])

        let content = UNMutableNotificationContent()
        content.title = useBangla ? "হিসাব (Hishab) হালনাগাদ করুন" : "Hishab Daily Reminder"
        content.body = useBangla
            ? "আজকের রিকশা, চা ও মেসের খরচ লিখেছেন তো? প্রতিদিন হিসাব লিখলে মাস শেষে টাকা কম পড়বে না।"
            : "Have you logged today's rickshaw, tea, and mess expenses? Keep your Daily Safe-to-Spend accurate."
        content.sound = .default

        var dateComponents = DateComponents()
        dateComponents.hour = hour
        dateComponents.minute = minute

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(identifier: "hishab_daily_reminder", content: content, trigger: trigger)

        try? await center.add(request)
    }

    /// Schedules bill due reminder.
    public static func scheduleBillReminder(
        billTitle: String,
        amount: Decimal,
        dueDay: Int,
        daysAhead: Int = 3,
        useBangla: Bool = false
    ) async {
        let center = UNUserNotificationCenter.current()
        let id = "bill_reminder_\(billTitle)"
        center.removePendingNotificationRequests(withIdentifiers: [id])

        let content = UNMutableNotificationContent()
        content.title = useBangla ? "বিলের তাগিদ: \(billTitle)" : "Upcoming Bill: \(billTitle)"
        content.body = useBangla
            ? "\(billTitle) বিল \(amount.toBDTCurrency(useBanglaDigits: true)) আগামী \(dueDay) তারিখে দিতে হবে।"
            : "\(billTitle) of \(amount.toBDTCurrency()) is due on the \(dueDay)th."
        content.sound = .default

        var dateComponents = DateComponents()
        let reminderDay = max(1, dueDay - daysAhead)
        dateComponents.day = reminderDay
        dateComponents.hour = 10 // 10:00 AM reminder

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)

        try? await center.add(request)
    }
}

