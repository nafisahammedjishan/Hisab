import Foundation

public enum HishabStringKey {
    case appName
    case appTagline
    case safeToSpendTitle
    case safeToSpendSubtitle
    case safeToSpendExceeded(amount: String)
    case safeToSpendAvailable(amount: String)
    case survivalModeTitle
    case survivalModeSubtitle
    case daysRemaining(days: Int)
    case allowanceCountdownTitle
    case monthlyBudget
    case remainingBalance
    case totalSpent
    case quickAddExpense
    case messManagerTitle
    case walletCash
    case walletBKash
    case walletNagad
    case walletBank
    case tabHome
    case tabTransactions
    case tabMess
    case tabAnalytics
    case tabProfile

    public func localized(language: AppLanguage) -> String {
        switch language {
        case .en:
            return englishText
        case .bn:
            return banglaText
        }
    }

    private var englishText: String {
        switch self {
        case .appName:
            return "Hishab"
        case .appTagline:
            return "Your Money, Your Control."
        case .safeToSpendTitle:
            return "Daily Safe-to-Spend"
        case .safeToSpendSubtitle:
            return "Safe allowance for today"
        case .safeToSpendExceeded(let amount):
            return "Exceeded today's target by \(amount). Daily budget adjusted."
        case .safeToSpendAvailable(let amount):
            return "You have \(amount) available for today's spending."
        case .survivalModeTitle:
            return "Financial Survival Mode"
        case .survivalModeSubtitle:
            return "Low balance! Prioritizing meals, rent & essentials."
        case .daysRemaining(let days):
            return "\(days) days left"
        case .allowanceCountdownTitle:
            return "Allowance Countdown"
        case .monthlyBudget:
            return "Monthly Budget"
        case .remainingBalance:
            return "Remaining Balance"
        case .totalSpent:
            return "Total Spent"
        case .quickAddExpense:
            return "Quick Add Expense"
        case .messManagerTitle:
            return "Hostel & Mess Manager"
        case .walletCash:
            return "Cash"
        case .walletBKash:
            return "bKash"
        case .walletNagad:
            return "Nagad"
        case .walletBank:
            return "Bank"
        case .tabHome:
            return "Home"
        case .tabTransactions:
            return "Transactions"
        case .tabMess:
            return "Mess & Split"
        case .tabAnalytics:
            return "Analytics"
        case .tabProfile:
            return "Profile"
        }
    }

    private var banglaText: String {
        switch self {
        case .appName:
            return "হিসাব"
        case .appTagline:
            return "তোমার টাকা, তোমার নিয়ন্ত্রণ।"
        case .safeToSpendTitle:
            return "আজকের নিরাপদ খরচ"
        case .safeToSpendSubtitle:
            return "আজকের জন্য নির্ধারিত সীমা"
        case .safeToSpendExceeded(let amount):
            return "আজকের সীমা \(amount) ছাড়িয়ে গেছে। বাকি দিনের হিসাব সমন্বয় করা হয়েছে।"
        case .safeToSpendAvailable(let amount):
            return "আজকের খরচের জন্য তোমার কাছে \(amount) রয়েছে।"
        case .survivalModeTitle:
            return "সারভাইভাল মোড (সংকটকালীন)"
        case .survivalModeSubtitle:
            return "টাকা প্রায় শেষ! শুধু মেসের খাবার ও জরুরি খরচ চালু রাখা হয়েছে।"
        case .daysRemaining(let days):
            return "\(days) দিন বাকি".convertingToBanglaDigits()
        case .allowanceCountdownTitle:
            return "পরবর্তী খরচের কাউন্টডাউন"
        case .monthlyBudget:
            return "মাসিক বাজেট"
        case .remainingBalance:
            return "অবশিষ্ট টাকা"
        case .totalSpent:
            return "মোট খরচ"
        case .quickAddExpense:
            return "দ্রুত খরচ লিখুন"
        case .messManagerTitle:
            return "হল ও মেস হিসাব"
        case .walletCash:
            return "ক্যাশ"
        case .walletBKash:
            return "বিকাশ"
        case .walletNagad:
            return "নগদ"
        case .walletBank:
            return "ব্যাংক"
        case .tabHome:
            return "হোম"
        case .tabTransactions:
            return "লেনদেন"
        case .tabMess:
            return "মেস ও ভাগাভাগি"
        case .tabAnalytics:
            return "বিশ্লেষণ"
        case .tabProfile:
            return "প্রোফাইল"
        }
    }
}

