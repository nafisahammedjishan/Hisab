import SwiftUI
import SwiftData

public struct CategoryManagementView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState
    @Query private var categories: [ExpenseCategory]

    public init() {}

    private var groupedCategories: [ExpenseCategoryGroup: [ExpenseCategory]] {
        Dictionary(grouping: categories, by: { $0.group })
    }

    public var body: some View {
        NavigationStack {
            List {
                ForEach(ExpenseCategoryGroup.allCases) { group in
                    if let groupCats = groupedCategories[group], !groupCats.isEmpty {
                        Section(header: Text(appState.currentLanguage == .bn ? group.banglaName : group.displayName)) {
                            ForEach(groupCats) { cat in
                                HStack {
                                    Image(systemName: cat.iconName)
                                        .foregroundColor(Color(hex: cat.colorHex))
                                        .frame(width: 24)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(appState.currentLanguage == .bn ? cat.banglaName : cat.name)
                                            .font(HishabFont.headline)
                                        if appState.currentLanguage == .bn {
                                            Text(cat.name)
                                                .font(HishabFont.caption)
                                                .foregroundColor(HishabColor.textSecondary)
                                        }
                                    }

                                    Spacer()

                                    // Essential badge toggle
                                    Button(action: {
                                        cat.isEssential.toggle()
                                        try? modelContext.save()
                                    }) {
                                        Text(cat.isEssential ? "Essential" : "Optional")
                                            .font(HishabFont.caption)
                                            .fontWeight(.semibold)
                                            .padding(.horizontal, HishabSpacing.sm)
                                            .padding(.vertical, 4)
                                            .background(cat.isEssential ? HishabColor.successGreenSubtle : HishabColor.surfaceElevated)
                                            .foregroundColor(cat.isEssential ? HishabColor.successGreen : HishabColor.textSecondary)
                                            .clipShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    }
                }
            }
            .navigationTitle(appState.currentLanguage == .bn ? "ক্যাটাগরি সমূহ" : "Expense Categories")
        }
    }
}

