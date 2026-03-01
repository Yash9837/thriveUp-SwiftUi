import SwiftUI

enum ChatTheme {
    enum Color {
        static let backgroundGradient = SwiftUI.LinearGradient(
            colors: [
                SwiftUI.Color(red: 0.98, green: 0.98, blue: 1.0),
                SwiftUI.Color(uiColor: .systemGroupedBackground)
            ],
            startPoint: .top,
            endPoint: .bottom
        )

        static let background = SwiftUI.Color(uiColor: .systemGroupedBackground)
        static let listBackground = SwiftUI.Color(uiColor: .systemGroupedBackground)
        static let surface = SwiftUI.Color(uiColor: .systemBackground)
        static let elevatedSurface = SwiftUI.Color(uiColor: .secondarySystemGroupedBackground)
        static let separator = SwiftUI.Color(uiColor: .separator).opacity(0.18)
        static let textPrimary = SwiftUI.Color.primary
        static let textSecondary = SwiftUI.Color(uiColor: .secondaryLabel)
        static let textTertiary = SwiftUI.Color(uiColor: .tertiaryLabel)

        static let accent = SwiftUI.Color.thriveOrange
        static let destructive = SwiftUI.Color.red
        static let success = SwiftUI.Color.green
        static let warning = SwiftUI.Color.orange
        static let stateSuccess = SwiftUI.Color.green
        static let stateWarning = SwiftUI.Color.orange
        static let stateError = SwiftUI.Color.red
        static let badgeNeutral = SwiftUI.Color(uiColor: .systemGray4)

        static let unreadBadge = SwiftUI.Color.thriveOrange
        static let unreadBadgeMuted = SwiftUI.Color(uiColor: .tertiaryLabel)
        static let pinned = SwiftUI.Color.thriveOrange
        static let locked = SwiftUI.Color(uiColor: .secondaryLabel)
        static let muted = SwiftUI.Color(uiColor: .tertiaryLabel)

        static let directRowBackground = SwiftUI.Color(uiColor: .systemBackground)
        static let directRowSeparator = SwiftUI.Color(uiColor: .separator).opacity(0.2)
        static let directStoryRingUnseen = SwiftUI.Color.thriveOrange
        static let directStoryRingSeen = SwiftUI.Color(uiColor: .systemGray3)
        static let directLastSeen = SwiftUI.Color(uiColor: .secondaryLabel)

        static let readTick = SwiftUI.Color.thriveOrange
        static let dateChipBackground = SwiftUI.Color(uiColor: .systemBackground).opacity(0.88)
        static let fabBackground = SwiftUI.Color.thriveOrange
        static let rowPressed = SwiftUI.Color(uiColor: .tertiarySystemFill)
        static let headerMaterial = SwiftUI.Color(uiColor: .systemBackground).opacity(0.9)
        static let overlayDim = SwiftUI.Color.black.opacity(0.2)

        static let incomingBubbleLight = SwiftUI.Color.white
        static let incomingBubbleDark = SwiftUI.Color(red: 38.0 / 255.0, green: 45.0 / 255.0, blue: 49.0 / 255.0)
        static let outgoingBubbleLight = SwiftUI.Color(red: 1.0, green: 0.91, blue: 0.86)
        static let outgoingBubbleDark = SwiftUI.Color(red: 0.46, green: 0.29, blue: 0.22)

        static var incomingBubble: SwiftUI.Color {
            SwiftUI.Color(UIColor { trait in
                trait.userInterfaceStyle == .dark ? UIColor(incomingBubbleDark) : UIColor(incomingBubbleLight)
            })
        }

        static var outgoingBubble: SwiftUI.Color {
            SwiftUI.Color(UIColor { trait in
                trait.userInterfaceStyle == .dark ? UIColor(outgoingBubbleDark) : UIColor(outgoingBubbleLight)
            })
        }
    }

    enum Typography {
        static let titleLarge = Font.system(size: 34, weight: .bold, design: .rounded)
        static let titleMedium = Font.system(size: 24, weight: .bold, design: .rounded)
        static let title = Font.system(size: 30, weight: .bold, design: .rounded)
        static let navTitle = Font.system(size: 32, weight: .bold, design: .rounded)
        static let sectionTitle = Font.system(size: 20, weight: .semibold, design: .rounded)
        static let rowTitle = Font.system(size: 16, weight: .semibold, design: .rounded)
        static let rowSubtitle = Font.system(size: 14, weight: .regular, design: .rounded)
        static let metadata = Font.system(size: 12, weight: .regular, design: .rounded)
        static let chip = Font.system(size: 12, weight: .bold, design: .rounded)

        static let groupRowName = Font.system(size: 16, weight: .semibold, design: .rounded)
        static let groupRowPreview = Font.system(size: 14, weight: .regular, design: .rounded)
        static let directRowName = Font.system(size: 16, weight: .semibold, design: .rounded)
        static let directRowPreview = Font.system(size: 14, weight: .regular, design: .rounded)
        static let directTimestamp = Font.system(size: 12, weight: .regular, design: .rounded)
        static let directHeaderName = Font.system(size: 17, weight: .semibold, design: .rounded)
        static let directHeaderStatus = Font.system(size: 12, weight: .regular, design: .rounded)

        static let body = Font.system(size: 16, weight: .regular, design: .rounded)
        static let bodyCompact = Font.system(size: 15, weight: .regular, design: .rounded)
        static let bodyStrong = Font.system(size: 16, weight: .semibold, design: .rounded)
        static let caption = Font.system(size: 13, weight: .regular, design: .rounded)
        static let captionStrong = Font.system(size: 13, weight: .semibold, design: .rounded)
        static let metaCompact = Font.system(size: 11, weight: .regular, design: .rounded)
        static let button = Font.system(size: 15, weight: .bold, design: .rounded)
        static let replyRef = Font.system(size: 13, weight: .regular, design: .rounded)
    }

    enum Space {
        static let xxSmall: CGFloat = 4
        static let xSmall: CGFloat = 8
        static let small: CGFloat = 12
        static let medium: CGFloat = 16
        static let large: CGFloat = 20
        static let xLarge: CGFloat = 24
        static let xxLarge: CGFloat = 32
        static let rowVerticalPaddingCompact: CGFloat = 10
        static let rowVerticalPaddingComfortable: CGFloat = 14
    }

    enum Radius {
        static let field: CGFloat = 14
        static let card: CGFloat = 18
        static let largeCard: CGFloat = 24
        static let menu: CGFloat = 24
        static let bubble: CGFloat = 17
        static let pill: CGFloat = 999
    }

    enum Motion {
        static let standard: Double = 0.24
        static let fast: Double = 0.15
        static let reduced: Double = 0.01
        static let ringReveal: Double = 0.33
        static let sendButtonSwap: Double = 0.12
        static let fabFade: Double = 0.15
        static let quoteHighlight: Double = 0.65
    }

    enum Metrics {
        static let directRowHeight: CGFloat = 86
        static let groupRowHeight: CGFloat = 86
        static let directAvatarSize: CGFloat = 48
        static let groupAvatarSize: CGFloat = 48
        static let directAvatarRingWidth: CGFloat = 2.5
        static let unreadBadgeMinSize: CGFloat = 20
    }
}
