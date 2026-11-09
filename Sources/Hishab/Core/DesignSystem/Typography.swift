import SwiftUI

public enum HishabFont {
    /// Hero Currency Display (e.g. Safe-to-Spend ৳350)
    public static let heroAmount = Font.system(size: 38, weight: .bold, design: .rounded)
    
    /// Large title (e.g. Page titles, monthly allowance)
    public static let largeTitle = Font.system(size: 28, weight: .bold, design: .default)
    
    /// Card Title / Section Headline
    public static let title2 = Font.system(size: 22, weight: .semibold, design: .default)
    
    /// Subsection header
    public static let title3 = Font.system(size: 18, weight: .semibold, design: .default)
    
    /// Emphasized regular text / transaction titles
    public static let headline = Font.system(size: 16, weight: .semibold, design: .default)
    
    /// Standard body text
    public static let body = Font.system(size: 15, weight: .regular, design: .default)
    
    /// Secondary descriptions / dates
    public static let subheadline = Font.system(size: 14, weight: .regular, design: .default)
    
    /// Footnote / small labels
    public static let footnote = Font.system(size: 12, weight: .regular, design: .default)
    
    /// Smallest captions, badge texts
    public static let caption = Font.system(size: 11, weight: .medium, design: .default)
    
    /// Financial number font with monospaced digits to prevent jitter
    public static func monospacedCurrency(size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        Font.system(size: size, weight: weight, design: .rounded).monospacedDigit()
    }
}

