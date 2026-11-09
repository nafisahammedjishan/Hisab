import SwiftUI

public enum StatusBadgeStyle {
    case safe
    case warning
    case danger
    case info
    case neutral

    var backgroundColor: Color {
        switch self {
        case .safe: return HishabColor.successGreenSubtle
        case .warning: return HishabColor.warningOrangeSubtle
        case .danger: return HishabColor.dangerRedSubtle
        case .info: return HishabColor.softBlueSubtle
        case .neutral: return HishabColor.surfaceElevated
        }
    }

    var foregroundColor: Color {
        switch self {
        case .safe: return HishabColor.successGreen
        case .warning: return HishabColor.warningOrange
        case .danger: return HishabColor.dangerRed
        case .info: return HishabColor.softBlue
        case .neutral: return HishabColor.textSecondary
        }
    }
}

public struct StatusBadge: View {
    public let text: String
    public var icon: String?
    public var style: StatusBadgeStyle

    public init(
        _ text: String,
        icon: String? = nil,
        style: StatusBadgeStyle = .neutral
    ) {
        self.text = text
        self.icon = icon
        self.style = style
    }

    public var body: some View {
        HStack(spacing: HishabSpacing.xs) {
            if let icon = icon {
                Image(systemName: icon)
                    .font(.system(size: 11, weight: .semibold))
            }
            Text(text)
                .font(HishabFont.caption)
                .fontWeight(.semibold)
        }
        .padding(.horizontal, HishabSpacing.sm)
        .padding(.vertical, HishabSpacing.xs)
        .background(style.backgroundColor)
        .foregroundColor(style.foregroundColor)
        .clipShape(Capsule())
    }
}

