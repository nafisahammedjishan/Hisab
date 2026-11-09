import SwiftUI

public enum HishabSpacing {
    public static let xxs: CGFloat = 2
    public static let xs: CGFloat = 4
    public static let sm: CGFloat = 8
    public static let md: CGFloat = 12
    public static let lg: CGFloat = 16
    public static let xl: CGFloat = 20
    public static let xxl: CGFloat = 24
    public static let xxxl: CGFloat = 32
}

public enum HishabRadius {
    public static let sm: CGFloat = 8
    public static let md: CGFloat = 12
    public static let card: CGFloat = 16
    public static let pill: CGFloat = 24
    public static let full: CGFloat = 999
}

public enum HishabShadow {
    public static let subtle = ShadowStyle(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 2)
    public static let card = ShadowStyle(color: Color.black.opacity(0.06), radius: 12, x: 0, y: 4)
    public static let elevated = ShadowStyle(color: Color.black.opacity(0.12), radius: 20, x: 0, y: 8)
}

public struct ShadowStyle {
    public let color: Color
    public let radius: CGFloat
    public let x: CGFloat
    public let y: CGFloat
}

