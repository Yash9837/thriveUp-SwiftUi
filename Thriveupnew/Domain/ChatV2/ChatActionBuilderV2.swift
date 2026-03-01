import Foundation

struct ChatActionBuilderV2 {
    static func directListActions(state: UserChatListState, isBlocked: Bool) -> [ChatActionItem] {
        [
            ChatActionItem(kind: state.isMuted ? .unmute : .mute),
            ChatActionItem(kind: state.isMarkedUnread ? .markRead : .markUnread),
            ChatActionItem(kind: state.isLocked ? .unlock : .lock),
            ChatActionItem(kind: state.isPinned ? .unpin : .pin),
            ChatActionItem(kind: state.isArchived ? .unarchive : .archive),
            ChatActionItem(kind: isBlocked ? .unblock : .block),
            ChatActionItem(kind: .deleteChat, title: "Delete")
        ]
    }

    static func messageActions(
        message: ChatMessage,
        isCurrentUser: Bool,
        canDelete: Bool,
        canDeleteForEveryone: Bool,
        supportsReply: Bool = true,
        supportsReact: Bool = true,
        supportsEdit: Bool = true
    ) -> [ChatActionItem] {
        var actions: [ChatActionItem] = []
        if supportsReply { actions.append(ChatActionItem(kind: .reply)) }
        if supportsReact { actions.append(ChatActionItem(kind: .react)) }
        if message.type == .text, !message.content.isEmpty, !message.deletedForEveryone {
            actions.append(ChatActionItem(kind: .copy))
        }
        if supportsEdit, isCurrentUser, message.type == .text, !message.deletedForEveryone {
            actions.append(ChatActionItem(kind: .edit))
        }
        actions.append(ChatActionItem(kind: .deleteForMe))
        if canDeleteForEveryone {
            actions.append(ChatActionItem(kind: .deleteForEveryone))
        } else if canDelete {
            actions.append(ChatActionItem(kind: .deleteChat, title: "Delete"))
        }
        return actions
    }
}
