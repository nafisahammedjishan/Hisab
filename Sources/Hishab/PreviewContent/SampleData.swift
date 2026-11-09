import Foundation
import SwiftData

@MainActor
public struct SampleData {
    public static func previewContainer() -> ModelContainer {
        let schema = Schema([
            UserProfile.self,
            PaymentAccount.self,
            AccountTransfer.self,
            ExpenseCategory.self,
            Transaction.self,
            Budget.self,
            CategoryBudget.self,
            Income.self,
            Roommate.self,
            SharedExpense.self,
            SharedExpenseParticipant.self,
            SavingsGoal.self,
            RecurringPayment.self,
            AllowanceSchedule.self,
            NotificationPreference.self,
            StudentLoan.self,
            LoanRepayment.self,
            MessMealRecord.self
        ])
        
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try! ModelContainer(for: schema, configurations: [config])
        let context = container.mainContext
        
        // 1. Seed categories
        CategorySeed.seedCategoriesIfNeeded(in: context)
        
        // 2. Sample UserProfile
        let profile = UserProfile(
            name: "Nafis",
            university: "Dhaka University",
            accommodationType: .mess,
            messName: "Green View Mess, Farmgate",
            monthlyAllowance: 8000,
            nextAllowanceDate: Calendar.current.date(byAdding: .day, value: 10, to: Date()) ?? Date(),
            budgetCycleStartDay: 1,
            emergencyReserve: 1000,
            isLowBudgetModeEnabled: false,
            preferredLanguage: .en,
            hasCompletedOnboarding: true
        )
        context.insert(profile)
        
        // 3. Sample Accounts
        let cash = PaymentAccount(name: "Cash in Wallet", type: .cash, openingBalance: 800, currentBalance: 800)
        let bkash = PaymentAccount(name: "Personal bKash", type: .bKash, openingBalance: 1500, currentBalance: 1500, accountNumberMasked: "017***123")
        let nagad = PaymentAccount(name: "Nagad", type: .nagad, openingBalance: 500, currentBalance: 500, accountNumberMasked: "018***456")
        let bank = PaymentAccount(name: "DBBL Student Account", type: .bankAccount, openingBalance: 2000, currentBalance: 2000, accountNumberMasked: "****7890")
        
        context.insert(cash)
        context.insert(bkash)
        context.insert(nagad)
        context.insert(bank)
        
        // 4. Sample Roommates
        let me = Roommate(name: "Nafis (Me)", phone: "01700000000", isCurrentUser: true)
        let tanvir = Roommate(name: "Tanvir", phone: "01711111111", roomNumber: "Room 3B")
        let sakib = Roommate(name: "Sakib", phone: "01722222222", roomNumber: "Room 3B")
        let rahim = Roommate(name: "Rahim", phone: "01733333333", roomNumber: "Room 3A")
        
        context.insert(me)
        context.insert(tanvir)
        context.insert(sakib)
        context.insert(rahim)
        
        // 5. Sample Shared Expense: Groceries ৳1,200 split equally (৳300 each)
        let messGrocery = SharedExpense(
            title: "Mess Weekly Bazaar (সদাই)",
            totalAmount: 1200,
            payer: me,
            splitType: .equal,
            notes: "Rice, dal, oil, and vegetables for the mess."
        )
        context.insert(messGrocery)
        
        let p1 = SharedExpenseParticipant(shareAmount: 300, sharedExpense: messGrocery, roommate: me)
        let p2 = SharedExpenseParticipant(shareAmount: 300, sharedExpense: messGrocery, roommate: tanvir)
        let p3 = SharedExpenseParticipant(shareAmount: 300, sharedExpense: messGrocery, roommate: sakib)
        let p4 = SharedExpenseParticipant(shareAmount: 300, sharedExpense: messGrocery, roommate: rahim)
        
        context.insert(p1)
        context.insert(p2)
        context.insert(p3)
        context.insert(p4)
        
        // 6. Sample Savings Goal
        let laptopGoal = SavingsGoal(
            title: "Study Laptop Fund",
            targetAmount: 50000,
            currentAmount: 12500,
            targetDate: Calendar.current.date(byAdding: .month, value: 6, to: Date()),
            iconName: "laptopcomputer",
            colorHex: "#3B82F6"
        )
        context.insert(laptopGoal)

        try? context.save()
        return container
    }
}

