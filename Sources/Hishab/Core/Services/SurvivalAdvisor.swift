import Foundation

public struct SurvivalTip: Identifiable, Sendable {
    public let id = UUID()
    public let title: String
    public let titleBn: String
    public let detail: String
    public let detailBn: String
    public let iconName: String
}

public struct SurvivalAdvisor {
    public static let studentTips: [SurvivalTip] = [
        SurvivalTip(
            title: "Eat at Mess / Canteen",
            titleBn: "মেস বা হলের ক্যান্টিনে খাবার খান",
            detail: "Mess meals typically cost ৳40-৳60 compared to ৳180-৳300 in restaurants. Switching saves up to ৳2,000 this month.",
            detailBn: "বাইরের রেস্তোরাঁর চেয়ে মেস বা হলের খাবারের মিল খরচ অনেক কম। এতে মাসে প্রায় ২,০০০ টাকা বেঁচে যাবে।",
            iconName: "fork.knife"
        ),
        SurvivalTip(
            title: "Use Campus Bus / Leguna",
            titleBn: "ক্যাম্পাস বাস বা পাবলিক বাস ব্যবহার করুন",
            detail: "Taking rickshaws daily quickly adds up. Use the free university shuttle or local bus to save ৳30-৳50 per trip.",
            detailBn: "প্রতিদিন রিকশা না নিয়ে ক্যাম্পাসের বাস বা লোকাল বাস ব্যবহার করলে দৈনিক ৩০-৫০ টাকা বাঁচবে।",
            iconName: "bus.fill"
        ),
        SurvivalTip(
            title: "Collect Roommate Dues",
            titleBn: "মেসের বকেয়া টাকা তুলে নিন",
            detail: "Check the Mess & Split tab. If roommates owe you money for previous bazaar runs, ask them to settle up now.",
            detailBn: "মেস ট্যাবে গিয়ে দেখুন কোনো রুমমেটের কাছে টাকা পাওনা আছে কিনা। বকেয়া টাকা তুলে ওয়ালেট রিচার্জ করুন।",
            iconName: "person.2.fill"
        ),
        SurvivalTip(
            title: "Borrow Books from Library",
            titleBn: "লাইব্রেরি বা সিনিয়রদের বই ব্যবহার করুন",
            detail: "Avoid buying new academic textbooks right now. Borrow from the seminar library or batch seniors.",
            detailBn: "নতুন পাঠ্যবই না কিনে সেমিনার লাইব্রেরি অথবা সিনিয়র ভাই-আপুদের কাছ থেকে বই ধার নিন।",
            iconName: "book.fill"
        )
    ]

    /// Determines if low budget mode should be recommended.
    public static func shouldRecommendSurvivalMode(
        availableBalance: Decimal,
        emergencyReserve: Decimal,
        unpaidBills: Decimal
    ) -> Bool {
        return availableBalance <= (emergencyReserve + unpaidBills + 500) || availableBalance <= 1500
    }
}

