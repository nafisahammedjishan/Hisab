import Foundation
import SwiftData

public struct CategorySeed {
    public struct SeedItem {
        public let name: String
        public let banglaName: String
        public let group: ExpenseCategoryGroup
        public let iconName: String
        public let colorHex: String
        public let isEssential: Bool
    }

    public static let defaultItems: [SeedItem] = [
        // MARK: - Food
        SeedItem(name: "Breakfast", banglaName: "সকালের নাস্তা", group: .food, iconName: "sun.horizon.fill", colorHex: "#F59E0B", isEssential: true),
        SeedItem(name: "Lunch", banglaName: "দুপুরের খাবার", group: .food, iconName: "fork.knife", colorHex: "#F97316", isEssential: true),
        SeedItem(name: "Dinner", banglaName: "রাতের খাবার", group: .food, iconName: "moon.fill", colorHex: "#EA580C", isEssential: true),
        SeedItem(name: "Snacks", banglaName: "বিকালের নাস্তা", group: .food, iconName: "cup.and.saucer.fill", colorHex: "#D97706", isEssential: false),
        SeedItem(name: "Tea & Coffee", banglaName: "চা ও কফি (টংয়ের চা)", group: .food, iconName: "mug.fill", colorHex: "#B45309", isEssential: false),
        SeedItem(name: "Restaurant / Fast Food", banglaName: "বাইরের খাবার / রেস্তোরাঁ", group: .food, iconName: "takeoutbag.and.cup.and.straw.fill", colorHex: "#EF4444", isEssential: false),
        SeedItem(name: "Groceries (মেস বাজার)", banglaName: "বাজার ও সদাই", group: .food, iconName: "cart.fill", colorHex: "#10B981", isEssential: true),

        // MARK: - Accommodation & Mess
        SeedItem(name: "Hostel / Hall Rent", banglaName: "হোস্টেল / হল সিট ভাড়া", group: .accommodation, iconName: "building.2.fill", colorHex: "#4F46E5", isEssential: true),
        SeedItem(name: "Mess Bill", banglaName: "মাসিক মেস বিল", group: .accommodation, iconName: "person.3.sequence.fill", colorHex: "#6366F1", isEssential: true),
        SeedItem(name: "Electricity Bill", banglaName: "বিদ্যুৎ বিল", group: .accommodation, iconName: "bolt.fill", colorHex: "#FBBF24", isEssential: true),
        SeedItem(name: "Gas Bill", banglaName: "গ্যাস বিল", group: .accommodation, iconName: "flame.fill", colorHex: "#FB923C", isEssential: true),
        SeedItem(name: "Water Bill", banglaName: "পানি বিল", group: .accommodation, iconName: "drop.fill", colorHex: "#38BDF8", isEssential: true),
        SeedItem(name: "Internet / Wi-Fi", banglaName: "ওয়াইফাই / ইন্টারনেট বিল", group: .accommodation, iconName: "wifi", colorHex: "#0284C7", isEssential: true),

        // MARK: - Transportation
        SeedItem(name: "Rickshaw", banglaName: "রিকশা ভাড়া", group: .transportation, iconName: "bicycle", colorHex: "#06B6D4", isEssential: true),
        SeedItem(name: "CNG / Auto", banglaName: "সিএনজি / অটো ভাড়া", group: .transportation, iconName: "car.fill", colorHex: "#0891B2", isEssential: true),
        SeedItem(name: "Bus", banglaName: "বাস ভাড়া", group: .transportation, iconName: "bus.fill", colorHex: "#0E7490", isEssential: true),
        SeedItem(name: "Train", banglaName: "ট্রেন ভাড়া (বাড়ি যাতায়াত)", group: .transportation, iconName: "tram.fill", colorHex: "#155E75", isEssential: true),
        SeedItem(name: "Ride Sharing", banglaName: "রাইড শেয়ারিং (উবার/পাঠাও)", group: .transportation, iconName: "location.fill", colorHex: "#0284C7", isEssential: false),

        // MARK: - Education
        SeedItem(name: "Books & Study Materials", banglaName: "পাঠ্যবই ও নোট", group: .education, iconName: "book.fill", colorHex: "#3B82F6", isEssential: true),
        SeedItem(name: "Photocopy & Print", banglaName: "ফটোকপি ও প্রিন্টিং", group: .education, iconName: "printer.fill", colorHex: "#2563EB", isEssential: true),
        SeedItem(name: "Stationery", banglaName: "খাতা, কলম ও স্টেশনারি", group: .education, iconName: "pencil.and.ruler.fill", colorHex: "#1D4ED8", isEssential: true),
        SeedItem(name: "Course / Exam Fees", banglaName: "পরীক্ষা ও কোর্স ফি", group: .education, iconName: "graduationcap.fill", colorHex: "#1E40AF", isEssential: true),
        SeedItem(name: "Lab & Research", banglaName: "ল্যাব ও প্রজেক্ট খরচ", group: .education, iconName: "flask.fill", colorHex: "#172554", isEssential: true),

        // MARK: - Personal
        SeedItem(name: "Medicine & Health", banglaName: "ঔষধ ও চিকিৎসা", group: .personal, iconName: "cross.case.fill", colorHex: "#EF4444", isEssential: true),
        SeedItem(name: "Mobile Recharge & Data", banglaName: "মোবাইল রিচার্জ ও ডাটা", group: .personal, iconName: "antenna.radiowaves.left.and.right", colorHex: "#EC4899", isEssential: true),
        SeedItem(name: "Personal Care", banglaName: "ব্যক্তিগত যত্ন ও টয়লেট্রিজ", group: .personal, iconName: "heart.fill", colorHex: "#DB2777", isEssential: true),
        SeedItem(name: "Clothing", banglaName: "পোশাক-আশাক", group: .personal, iconName: "tshirt.fill", colorHex: "#BE185D", isEssential: false),
        SeedItem(name: "Entertainment", banglaName: "সিনেমা ও বিনোদন", group: .personal, iconName: "popcorn.fill", colorHex: "#9D174D", isEssential: false),
        SeedItem(name: "Shopping", banglaName: "শপিং", group: .personal, iconName: "bag.fill", colorHex: "#831843", isEssential: false),

        // MARK: - Social
        SeedItem(name: "Hangout with Friends", banglaName: "আড্ডা ও বন্ধু-বান্ধব", group: .social, iconName: "person.2.fill", colorHex: "#8B5CF6", isEssential: false),
        SeedItem(name: "Treat Given", banglaName: "ট্রিট দেওয়া", group: .social, iconName: "gift.fill", colorHex: "#7C3AED", isEssential: false),
        SeedItem(name: "Birthday Gifts", banglaName: "উপহার", group: .social, iconName: "party.popper.fill", colorHex: "#6D28D9", isEssential: false),
        SeedItem(name: "Donations & Charity", banglaName: "দান ও সদকা", group: .social, iconName: "hands.sparkles.fill", colorHex: "#5B21B6", isEssential: false),

        // MARK: - Other
        SeedItem(name: "Miscellaneous", banglaName: "বিবিধ খরচ", group: .other, iconName: "ellipsis.circle.fill", colorHex: "#6B7280", isEssential: false)
    ]

    /// Populates default categories into SwiftData ModelContext if not already present
    @MainActor
    public static func seedCategoriesIfNeeded(in context: ModelContext) {
        let descriptor = FetchDescriptor<ExpenseCategory>()
        do {
            let existing = try context.fetch(descriptor)
            if existing.isEmpty {
                for item in defaultItems {
                    let category = ExpenseCategory(
                        name: item.name,
                        banglaName: item.banglaName,
                        group: item.group,
                        iconName: item.iconName,
                        colorHex: item.colorHex,
                        isDefault: true,
                        isEssential: item.isEssential
                    )
                    context.insert(category)
                }
                try context.save()
            }
        } catch {
            print("Failed to seed categories: \(error)")
        }
    }
}

