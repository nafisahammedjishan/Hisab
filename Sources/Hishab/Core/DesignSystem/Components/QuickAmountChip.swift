import SwiftUI

public struct QuickAmountChip: View {
    public let amount: Decimal
    public var isSelected: Bool
    public var useBanglaDigits: Bool
    public var onSelect: () -> Void

    public init(
        amount: Decimal,
        isSelected: Bool = false,
        useBanglaDigits: Bool = false,
        onSelect: @escaping () -> Void
    ) {
        self.amount = amount
        self.isSelected = isSelected
        self.useBanglaDigits = useBanglaDigits
        self.onSelect = onSelect
    }

    public var body: some View {
        Button(action: {
            #if os(iOS)
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            #endif
            onSelect()
        }) {
            Text(amount.toBDTCurrency(includeDecimals: false, useBanglaDigits: useBanglaDigits))
                .font(HishabFont.monospacedCurrency(size: 14, weight: .semibold))
                .foregroundColor(isSelected ? .white : HishabColor.textPrimary)
                .padding(.horizontal, HishabSpacing.md)
                .padding(.vertical, HishabSpacing.sm)
                .background(
                    isSelected
                        ? HishabColor.primaryIndigo
                        : HishabColor.surfaceElevated
                )
                .clipShape(Capsule())
                .overlay(
                    Capsule()
                        .stroke(
                            isSelected ? Color.clear : HishabColor.border,
                            lineWidth: 1
                        )
                )
        }
        .buttonStyle(.plain)
    }
}

public struct QuickAmountBar: View {
    public static let defaultAmounts: [Decimal] = [10, 20, 50, 100, 200, 500]
    public var selectedAmount: Decimal?
    public var useBanglaDigits: Bool
    public var onAmountPicked: (Decimal) -> Void

    public init(
        selectedAmount: Decimal? = nil,
        useBanglaDigits: Bool = false,
        onAmountPicked: @escaping (Decimal) -> Void
    ) {
        self.selectedAmount = selectedAmount
        self.useBanglaDigits = useBanglaDigits
        self.onAmountPicked = onAmountPicked
    }

    public var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: HishabSpacing.sm) {
                ForEach(Self.defaultAmounts, id: \.self) { amount in
                    QuickAmountChip(
                        amount: amount,
                        isSelected: selectedAmount == amount,
                        useBanglaDigits: useBanglaDigits
                    ) {
                        onAmountPicked(amount)
                    }
                }
            }
            .padding(.horizontal, HishabSpacing.sm)
            .padding(.vertical, HishabSpacing.xs)
        }
    }
}

