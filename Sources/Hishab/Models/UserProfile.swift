import Foundation
import SwiftData

@Model
public final class UserProfile {
    @Attribute(.unique) public var id: UUID
    public var name: String
    public var university: String?
    public var accommodationTypeRaw: String
    public var messName: String?
    
    // Financial settings
    public var monthlyAllowance: Decimal
    public var nextAllowanceDate: Date
    public var budgetCycleStartDay: Int // e.g. 1st or 10th
    public var emergencyReserve: Decimal
    public var isLowBudgetModeEnabled: Bool
    
    // Preferences
    public var preferredLanguageRaw: String
    public var biometricsEnabled: Bool
    public var hasCompletedOnboarding: Bool
    
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        name: String = "Student",
        university: String? = nil,
        accommodationType: AccommodationType = .mess,
        messName: String? = nil,
        monthlyAllowance: Decimal = 8000,
        nextAllowanceDate: Date = Calendar.current.date(byAdding: .day, value: 30, to: Date()) ?? Date(),
        budgetCycleStartDay: Int = 1,
        emergencyReserve: Decimal = 1000,
        isLowBudgetModeEnabled: Bool = false,
        preferredLanguage: AppLanguage = .en,
        biometricsEnabled: Bool = false,
        hasCompletedOnboarding: Bool = false,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.university = university
        self.accommodationTypeRaw = accommodationType.rawValue
        self.messName = messName
        self.monthlyAllowance = monthlyAllowance
        self.nextAllowanceDate = nextAllowanceDate
        self.budgetCycleStartDay = budgetCycleStartDay
        self.emergencyReserve = emergencyReserve
        self.isLowBudgetModeEnabled = isLowBudgetModeEnabled
        self.preferredLanguageRaw = preferredLanguage.rawValue
        self.biometricsEnabled = biometricsEnabled
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    public var accommodationType: AccommodationType {
        get { AccommodationType(rawValue: accommodationTypeRaw) ?? .mess }
        set { accommodationTypeRaw = newValue.rawValue }
    }

    public var preferredLanguage: AppLanguage {
        get { AppLanguage(rawValue: preferredLanguageRaw) ?? .en }
        set { preferredLanguageRaw = newValue.rawValue }
    }
}

