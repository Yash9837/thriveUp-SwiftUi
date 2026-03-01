import SwiftUI

enum ChatTokens {
    enum Colors {
        static let screenBackground = ChatTheme.Color.listBackground
        static let surface = ChatTheme.Color.surface
        static let elevated = ChatTheme.Color.elevatedSurface
        static let separator = ChatTheme.Color.separator
        static let primaryText = ChatTheme.Color.textPrimary
        static let secondaryText = ChatTheme.Color.textSecondary
        static let accent = ChatTheme.Color.accent
        static let unread = ChatTheme.Color.unreadBadge
        static let unreadMuted = ChatTheme.Color.unreadBadgeMuted
        static let incomingBubble = ChatTheme.Color.incomingBubble
        static let outgoingBubble = ChatTheme.Color.outgoingBubble
    }

    enum Fonts {
        static let listName = ChatTheme.Typography.rowTitle
        static let listPreview = ChatTheme.Typography.rowSubtitle
        static let listMeta = ChatTheme.Typography.metadata
        static let headerTitle = ChatTheme.Typography.directHeaderName
        static let headerSubline = ChatTheme.Typography.directHeaderStatus
        static let message = ChatTheme.Typography.body
        static let messageMeta = ChatTheme.Typography.metadata
    }

    enum Metrics {
        static let rowHeight = ChatTheme.Metrics.directRowHeight
        static let directAvatar = ChatTheme.Metrics.directAvatarSize
        static let groupAvatar = ChatTheme.Metrics.groupAvatarSize
        static let unreadMin = ChatTheme.Metrics.unreadBadgeMinSize
        static let inputCorner = ChatTheme.Radius.field
    }

    enum Motion {
        static let fast = ChatTheme.Motion.fast
        static let standard = ChatTheme.Motion.standard
    }
}
