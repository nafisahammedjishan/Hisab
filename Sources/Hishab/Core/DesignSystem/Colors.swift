import SwiftUI

public enum HishabColor {
    // MARK: - Brand & Semantic Palettes
    
    /// Deep Indigo / Navy Brand Primary
    public static let primaryIndigo = Color(red: 0.18, green: 0.20, blue: 0.38)
    public static let primaryIndigoLight = Color(red: 0.26, green: 0.30, blue: 0.55)
    
    /// Soft Blue Secondary
    public static let softBlue = Color(red: 0.23, green: 0.51, blue: 0.96)
    public static let softBlueSubtle = Color(red: 0.91, green: 0.95, blue: 1.00)
    
    /// Success: Emerald / Muted Green
    public static let successGreen = Color(red: 0.06, green: 0.72, blue: 0.51)
    public static let successGreenSubtle = Color(red: 0.92, green: 0.98, blue: 0.95)
    
    /// Warning: Warm Amber / Orange
    public static let warningOrange = Color(red: 0.96, green: 0.62, blue: 0.04)
    public static let warningOrangeSubtle = Color(red: 1.00, green: 0.96, blue: 0.88)
    
    /// Danger / Critical: Soft Coral Red
    public static let dangerRed = Color(red: 0.93, green: 0.27, blue: 0.27)
    public static let dangerRedSubtle = Color(red: 1.00, green: 0.93, blue: 0.93)
    
    // MARK: - Adaptive Backgrounds
    
    /// Off-white for Light Mode, Deep Charcoal / Dark Navy for Dark Mode
    public static var background: Color {
        Color(UIColor { traitCollection in
            traitCollection.userInterfaceStyle == .dark
                ? UIColor(red: 0.07, green: 0.08, blue: 0.12, alpha: 1.0)
                : UIColor(red: 0.97, green: 0.98, blue: 0.99, alpha: 1.0)
        })
    }
    
    /// Surface / Card Background
    public static var surface: Color {
        Color(UIColor { traitCollection in
            traitCollection.userInterfaceStyle == .dark
                ? UIColor(red: 0.12, green: 0.13, blue: 0.18, alpha: 1.0)
                : UIColor(white: 1.0, alpha: 1.0)
        })
    }
    
    /// Elevated Surface for popovers, modals, sheets
    public static var surfaceElevated: Color {
        Color(UIColor { traitCollection in
            traitCollection.userInterfaceStyle == .dark
                ? UIColor(red: 0.16, green: 0.18, blue: 0.24, alpha: 1.0)
                : UIColor(white: 1.0, alpha: 1.0)
        })
    }
    
    /// Subtle Border Color
    public static var border: Color {
        Color(UIColor { traitCollection in
            traitCollection.userInterfaceStyle == .dark
                ? UIColor(white: 0.25, alpha: 0.5)
                : UIColor(red: 0.90, green: 0.92, blue: 0.94, alpha: 0.8)
        })
    }
    
    // MARK: - Text Colors
    
    public static var textPrimary: Color {
        Color(UIColor { traitCollection in
            traitCollection.userInterfaceStyle == .dark
                ? UIColor(white: 0.96, alpha: 1.0)
                : UIColor(red: 0.09, green: 0.11, blue: 0.15, alpha: 1.0)
        })
    }
    
    public static var textSecondary: Color {
        Color(UIColor { traitCollection in
            traitCollection.userInterfaceStyle == .dark
                ? UIColor(white: 0.65, alpha: 1.0)
                : UIColor(red: 0.40, green: 0.45, blue: 0.52, alpha: 1.0)
        })
    }
    
    public static var textMuted: Color {
        Color(UIColor { traitCollection in
            traitCollection.userInterfaceStyle == .dark
                ? UIColor(white: 0.45, alpha: 1.0)
                : UIColor(red: 0.60, green: 0.64, blue: 0.70, alpha: 1.0)
        })
    }
}

public extension Color {
    init(hex: String) {
        let hexClean = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hexClean).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hexClean.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

