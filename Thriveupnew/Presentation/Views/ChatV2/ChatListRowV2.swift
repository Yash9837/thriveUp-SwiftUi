import SwiftUI
import FirebaseFirestore

struct ChatListRowV2: View {
    let chat: ChatModel
    let currentUserId: String
    let state: UserChatListState
    let storyRingState: DirectStoryRingState
    let onAvatarTap: () -> Void

    @State private var resolvedName: String?
    @State private var resolvedAvatar: String?

    private var isDirect: Bool { chat.type == "direct" }
    private var hasUnread: Bool { chat.unreadCount > 0 || state.isMarkedUnread }

    var body: some View {
        HStack(spacing: 12) {
            avatar
                .contentShape(Circle())
                .onTapGesture { if isDirect { onAvatarTap() } }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(title)
                        .font(ChatTokens.Fonts.listName)
                        .lineLimit(1)
                    Spacer()
                    if let time = chat.lastMessageTime {
                        Text(timeAgo(from: time))
                            .font(ChatTokens.Fonts.listMeta)
                            .foregroundStyle(hasUnread ? ChatTokens.Colors.accent : ChatTokens.Colors.secondaryText)
                    }
                }

                HStack(alignment: .center, spacing: 8) {
                    Text(preview)
                        .font(ChatTokens.Fonts.listPreview)
                        .foregroundStyle(ChatTokens.Colors.secondaryText)
                        .lineLimit(2)

                    Spacer(minLength: 0)

                    HStack(spacing: 6) {
                        if state.isPinned { icon("pin.fill") }
                        if state.isLocked { icon("lock.fill") }
                        if state.isMuted { icon("speaker.slash.fill") }
                        if hasUnread {
                            Text("\(max(chat.unreadCount, 1))")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 7)
                                .frame(minWidth: ChatTokens.Metrics.unreadMin, minHeight: ChatTokens.Metrics.unreadMin)
                                .background(state.isMuted ? ChatTokens.Colors.unreadMuted : ChatTokens.Colors.unread)
                                .clipShape(Capsule())
                        }
                    }
                }
            }
        }
        .frame(minHeight: ChatTokens.Metrics.rowHeight)
        .padding(.horizontal, 16)
        .background(ChatTokens.Colors.surface)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(ChatTokens.Colors.separator)
                .frame(height: 0.5)
                .padding(.leading, 78)
        }
        .task {
            guard isDirect else {
                resolvedName = chat.groupName
                resolvedAvatar = chat.groupImageURL
                return
            }
            await loadDirectParticipant()
        }
    }

    private var avatar: some View {
        ZStack {
            if let url = URL(string: resolvedAvatar ?? "") {
                CachedAsyncImage(url: url) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    Circle().fill(ChatTokens.Colors.elevated)
                }
            } else {
                Circle()
                    .fill(isDirect ? Color.thriveOrange.opacity(0.85) : ChatTokens.Colors.elevated)
                    .overlay(
                        Text(String(title.prefix(1)).uppercased())
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                    )
            }

            if isDirect, storyRingState != .none {
                Circle()
                    .stroke(storyRingState == .unseen ? ChatTokens.Colors.accent : Color(uiColor: .systemGray3), lineWidth: 2.5)
                    .padding(-1)
            }
        }
        .frame(width: isDirect ? ChatTokens.Metrics.directAvatar : ChatTokens.Metrics.groupAvatar,
               height: isDirect ? ChatTokens.Metrics.directAvatar : ChatTokens.Metrics.groupAvatar)
        .clipShape(Circle())
    }

    private var title: String {
        if isDirect { return resolvedName ?? chat.otherParticipantName(currentUserId: currentUserId) }
        return chat.groupName ?? "Group"
    }

    private var preview: String {
        let message = chat.lastMessage ?? "Start a conversation"
        guard chat.type == "group" else { return message }
        if let senderId = chat.lastMessageSenderId, senderId == currentUserId { return "You: \(message)" }
        if let sender = chat.lastMessageSenderName, !sender.isEmpty { return "\(sender): \(message)" }
        return message
    }

    private func icon(_ system: String) -> some View {
        Image(systemName: system)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(ChatTokens.Colors.secondaryText)
    }

    private func loadDirectParticipant() async {
        let otherId = chat.participantIds.first(where: { $0 != currentUserId }) ?? ""
        guard !otherId.isEmpty else { return }
        if let doc = try? await Firestore.firestore().collection("users").document(otherId).getDocument() {
            let data = doc.data() ?? [:]
            let name = data["name"] as? String
            let image = data["profileImageURL"] as? String
            await MainActor.run {
                resolvedName = name
                resolvedAvatar = image
            }
        }
    }

    private func timeAgo(from date: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(date) { return date.formatted(date: .omitted, time: .shortened) }
        if cal.isDateInYesterday(date) { return "Yesterday" }
        if let week = cal.date(byAdding: .day, value: -6, to: Date()), date > week {
            return date.formatted(.dateTime.weekday(.abbreviated))
        }
        return date.formatted(.dateTime.month().day())
    }
}
