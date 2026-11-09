import Foundation
import SwiftData

@Model
public final class NotificationPreference {
    @Attribute(.unique) public var id: UUID
    public var dailyReminderEnabled: Bool
    public var dailyReminderHour: Int
    public var dailyReminderMinute: Int
    public var safeToSpendAlertsEnabled: Bool
    public var lowBalanceAlertThreshold: Decimal
    public var billRemindersEnabled: Bool
    public var weeklySummaryEnabled: Bool
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        dailyReminderEnabled: Bool = true,
        dailyReminderHour: Int = 21, // 9:00 PM default reminder for student evening expense logging
        dailyReminderMinute: Int = 0,
        safeToSpendAlertsEnabled: Bool = true,
        lowBalanceAlertThreshold: Decimal = 1000, // ৳1,000 warning threshold
        billRemindersEnabled: Bool = true,
        weeklySummaryEnabled: Bool = true,
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.dailyReminderEnabled = dailyReminderEnabled
        self.dailyReminderHour = dailyReminderHour
        self.dailyReminderMinute = dailyReminderMinute
        self.safeToSpendAlertsEnabled = safeToSpendAlertsEnabled
        self.lowBalanceAlertThreshold = lowBalanceAlertThreshold
        self.billRemindersEnabled = billRemindersEnabled
        self.weeklySummaryEnabled = weeklySummaryEnabled
        self.updatedAt = updatedAt
    }
}

