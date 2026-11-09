import SwiftUI

public struct HishabCard<Content: View>: View {
    public var cornerRadius: CGFloat
    public var backgroundColor: Color
    public var borderColor: Color
    public var padding: CGFloat
    @ViewBuilder public var content: Content

    public init(
        cornerRadius: CGFloat = HishabRadius.card,
        backgroundColor: Color = HishabColor.surface,
        borderColor: Color = HishabColor.border,
        padding: CGFloat = HishabSpacing.lg,
        @ViewBuilder content: () -> Content
    ) {
        self.cornerRadius = cornerRadius
        self.backgroundColor = backgroundColor
        self.borderColor = borderColor
        self.padding = padding
        self.content = content()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: HishabSpacing.md) {
            content
        }
        .padding(padding)
        .hishabCard(
            cornerRadius: cornerRadius,
            backgroundColor: backgroundColor,
            borderColor: borderColor
        )
    }
}

