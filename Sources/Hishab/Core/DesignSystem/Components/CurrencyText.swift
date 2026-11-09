import SwiftUI

public struct CurrencyText: View {
    public let amount: Decimal
    public var size: CGFloat
    public var weight: Font.Weight
    public var color: Color?
    public var useBanglaDigits: Bool
    public var showSign: Bool
    public var isExpense: Bool?
    
    public init(
        _ amount: Decimal,
        size: CGFloat = 17,
        weight: Font.Weight = .semibold,
        color: Color? = nil,
        useBanglaDigits: Bool = false,
        showSign: Bool = false,
        isExpense: Bool? = nil
    ) {
        self.amount = amount
        self.size = size
        self.weight = weight
        self.color = color
        self.useBanglaDigits = useBanglaDigits
        self.showSign = showSign
        self.isExpense = isExpense
    }
    
    private var displayColor: Color {
        if let color = color { return color }
        if let isExpense = isExpense {
            return isExpense ? HishabColor.dangerRed : HishabColor.successGreen
        }
        return HishabColor.textPrimary
    }
    
    private var signPrefix: String {
        guard showSign else { return "" }
        if let isExpense = isExpense {
            return isExpense ? "- " : "+ "
        }
        return amount < .zero ? "- " : ""
    }
    
    public var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 2) {
            if !signPrefix.isEmpty {
                Text(signPrefix)
                    .font(HishabFont.monospacedCurrency(size: size * 0.85, weight: weight))
            }
            Text(amount.toBDTCurrency(includeDecimals: false, useBanglaDigits: useBanglaDigits))
                .font(HishabFont.monospacedCurrency(size: size, weight: weight))
        }
        .foregroundColor(displayColor)
    }
}

