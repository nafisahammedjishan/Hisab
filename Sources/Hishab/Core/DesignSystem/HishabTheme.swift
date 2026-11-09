import SwiftUI

public struct HishabCardModifier: ViewModifier {
    public var cornerRadius: CGFloat
    public var backgroundColor: Color
    public var borderColor: Color
    public var showShadow: Bool
    
    public init(
        cornerRadius: CGFloat = HishabRadius.card,
        backgroundColor: Color = HishabColor.surface,
        borderColor: Color = HishabColor.border,
        showShadow: Bool = true
    ) {
        self.cornerRadius = cornerRadius
        self.backgroundColor = backgroundColor
        self.borderColor = borderColor
        self.showShadow = showShadow
    }
    
    public func body(content: Content) -> some View {
        content
            .background(backgroundColor)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(borderColor, lineWidth: 1)
            )
            .shadow(
                color: showShadow ? HishabShadow.card.color : .clear,
                radius: HishabShadow.card.radius,
                x: HishabShadow.card.x,
                y: HishabShadow.card.y
            )
    }
}

public extension View {
    /// Applies the standard Hishab card styling
    func hishabCard(
        cornerRadius: CGFloat = HishabRadius.card,
        backgroundColor: Color = HishabColor.surface,
        borderColor: Color = HishabColor.border,
        showShadow: Bool = true
    ) -> some View {
        self.modifier(
            HishabCardModifier(
                cornerRadius: cornerRadius,
                backgroundColor: backgroundColor,
                borderColor: borderColor,
                showShadow: showShadow
            )
        )
    }
}

