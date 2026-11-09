import SwiftUI

public enum HishabButtonStyle {
    case primary
    case secondary
    case destructive
    case ghost

    var backgroundColor: Color {
        switch self {
        case .primary: return HishabColor.primaryIndigo
        case .secondary: return HishabColor.surfaceElevated
        case .destructive: return HishabColor.dangerRed
        case .ghost: return .clear
        }
    }

    var foregroundColor: Color {
        switch self {
        case .primary: return .white
        case .secondary: return HishabColor.textPrimary
        case .destructive: return .white
        case .ghost: return HishabColor.primaryIndigo
        }
    }
}

public struct HishabButton: View {
    public let title: String
    public var icon: String?
    public var style: HishabButtonStyle
    public var isLoading: Bool
    public var action: () -> Void

    public init(
        _ title: String,
        icon: String? = nil,
        style: HishabButtonStyle = .primary,
        isLoading: Bool = false,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.icon = icon
        self.style = style
        self.isLoading = isLoading
        self.action = action
    }

    public var body: some View {
        Button(action: {
            #if os(iOS)
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            #endif
            action()
        }) {
            HStack(spacing: HishabSpacing.sm) {
                if isLoading {
                    ProgressView()
                        .tint(style.foregroundColor)
                } else {
                    if let icon = icon {
                        Image(systemName: icon)
                            .font(.system(size: 16, weight: .semibold))
                    }
                    Text(title)
                        .font(HishabFont.headline)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, HishabSpacing.md)
            .background(style.backgroundColor)
            .foregroundColor(style.foregroundColor)
            .clipShape(RoundedRectangle(cornerRadius: HishabRadius.md, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: HishabRadius.md, style: .continuous)
                    .stroke(
                        style == .secondary ? HishabColor.border : Color.clear,
                        lineWidth: 1
                    )
            )
        }
        .disabled(isLoading)
        .buttonStyle(.plain)
    }
}

