import SwiftUI
import FirebaseFirestore

enum DirectStoryRingState {
    case none
    case unseen
    case seen
}

enum ThreadDensity {
    case compact
    case comfortable

    var verticalPadding: CGFloat {
        switch self {
        case .compact: return ChatTheme.Space.rowVerticalPaddingCompact
        case .comfortable: return ChatTheme.Space.rowVerticalPaddingComfortable
        }
    }
}

enum ThreadStatusPriority: Int, CaseIterable {
    case unread = 0
    case muted = 1
    case locked = 2
    case pinned = 3
}

enum ThreadInboxPhase: Equatable {
    case loading(message: String = "Syncing conversations")
    case content
    case empty(title: String, subtitle: String)
    case error(title: String, subtitle: String)
}

struct ThreadActionDescriptor: Identifiable {
    let id = UUID()
    let kind: ChatActionKind
    let title: String
    let systemImage: String
    let role: ButtonRole?

    init(kind: ChatActionKind, title: String? = nil, systemImage: String? = nil, role: ButtonRole? = nil) {
        self.kind = kind
        self.title = title ?? kind.defaultTitle
        self.systemImage = systemImage ?? kind.defaultIcon
        self.role = role ?? kind.defaultRole
    }
}

struct ThreadPresentationItem: Identifiable {
    let id: String
    let chat: ChatModel
    let state: UserChatListState
    let currentUserId: String
    let storyRingState: DirectStoryRingState
    let hasNewEventUpdate: Bool

    init(
        id: String,
        chat: ChatModel,
        state: UserChatListState,
        currentUserId: String,
        storyRingState: DirectStoryRingState,
        hasNewEventUpdate: Bool = false
    ) {
        self.id = id
        self.chat = chat
        self.state = state
        self.currentUserId = currentUserId
        self.storyRingState = storyRingState
        self.hasNewEventUpdate = hasNewEventUpdate
    }

    var hasUnread: Bool {
        chat.unreadCount > 0 || state.isMarkedUnread
    }

    var title: String {
        if chat.type == "direct" {
            return chat.otherParticipantName(currentUserId: currentUserId)
        }
        return chat.groupName ?? "Group"
    }

    var subtitle: String {
        let message = chat.lastMessage ?? "Start a conversation"
        guard chat.type == "group" else { return message }

        if let senderId = chat.lastMessageSenderId, senderId == currentUserId {
            return "You: \(message)"
        }

        if let sender = chat.lastMessageSenderName, !sender.isEmpty {
            return "\(sender): \(message)"
        }

        if let senderId = chat.lastMessageSenderId,
           let index = chat.participantIds.firstIndex(of: senderId),
           index < chat.participantNames.count {
            let fallbackName = chat.participantNames[index].trimmingCharacters(in: .whitespacesAndNewlines)
            if !fallbackName.isEmpty {
                return "\(fallbackName): \(message)"
            }
        }

        return message
    }

    var otherParticipantId: String {
        chat.participantIds.first(where: { $0 != currentUserId }) ?? ""
    }

    var avatarURL: String? {
        chat.type == "group" ? chat.groupImageURL : nil
    }
}

struct ChatSearchSurface: View {
    @Binding var searchText: String
    var placeholder: String = "Search messages, people, groups"

    var body: some View {
        HStack(spacing: ChatTheme.Space.small) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(ChatTheme.Color.textSecondary)

            TextField(placeholder, text: $searchText)
                .font(ChatTheme.Typography.bodyCompact)
                .textInputAutocapitalization(.never)
                .disableAutocorrection(true)

            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(ChatTheme.Color.textSecondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, ChatTheme.Space.medium)
        .frame(height: 48)
        .background(ChatTheme.Color.elevatedSurface)
        .clipShape(RoundedRectangle(cornerRadius: ChatTheme.Radius.field, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: ChatTheme.Radius.field, style: .continuous)
                .stroke(ChatTheme.Color.separator, lineWidth: 1)
        }
    }
}

struct ThreadQuickActionsBar: View {
    let items: [String]
    let selectedItem: String
    let onSelect: (String) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: ChatTheme.Space.xSmall) {
                ForEach(items, id: \.self) { item in
                    Button {
                        onSelect(item)
                    } label: {
                        Text(item)
                            .font(ChatTheme.Typography.chip)
                            .foregroundStyle(selectedItem == item ? .white : ChatTheme.Color.textPrimary)
                            .padding(.horizontal, 14)
                            .frame(height: 34)
                            .background(selectedItem == item ? ChatTheme.Color.accent : ChatTheme.Color.elevatedSurface)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Filter \(item)")
                }
            }
            .padding(.vertical, 2)
        }
    }
}

struct ComposeLauncher: View {
    let title: String
    let subtitle: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: ChatTheme.Space.small) {
                ZStack {
                    Circle()
                        .fill(ChatTheme.Color.accent)
                        .frame(width: 40, height: 40)
                    Image(systemName: "square.and.pencil")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(ChatTheme.Typography.bodyStrong)
                        .foregroundStyle(ChatTheme.Color.textPrimary)
                    Text(subtitle)
                        .font(ChatTheme.Typography.metaCompact)
                        .foregroundStyle(ChatTheme.Color.textSecondary)
                }

                Spacer(minLength: 6)

                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(ChatTheme.Color.textSecondary)
            }
            .padding(.horizontal, ChatTheme.Space.small)
            .padding(.vertical, 10)
            .background(ChatTheme.Color.surface)
            .clipShape(RoundedRectangle(cornerRadius: ChatTheme.Radius.card, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: ChatTheme.Radius.card, style: .continuous)
                    .stroke(ChatTheme.Color.separator, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}

struct ThreadRowCard: View {
    let item: ThreadPresentationItem
    let density: ThreadDensity
    let statusPriority: [ThreadStatusPriority]
    let onTap: () -> Void
    let onAvatarTap: () -> Void

    @State private var resolvedName: String?
    @State private var resolvedAvatar: String?
    @State private var resolvedSubtitle: String?

    init(
        item: ThreadPresentationItem,
        density: ThreadDensity = .comfortable,
        statusPriority: [ThreadStatusPriority] = ThreadStatusPriority.allCases,
        onTap: @escaping () -> Void,
        onAvatarTap: @escaping () -> Void
    ) {
        self.item = item
        self.density = density
        self.statusPriority = statusPriority
        self.onTap = onTap
        self.onAvatarTap = onAvatarTap
    }

    private var title: String { resolvedName ?? item.title }
    private var subtitleText: String { resolvedSubtitle ?? item.subtitle }
    private var isUnreadHighlighted: Bool { item.hasUnread }
    private var resolutionKey: String {
        let ts = item.chat.lastMessageTime?.timeIntervalSince1970 ?? 0
        return [
            item.chat.id,
            String(ts),
            item.chat.lastMessage ?? "",
            item.chat.lastMessageSenderId ?? "",
            item.chat.lastMessageSenderName ?? ""
        ].joined(separator: "|")
    }

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: ChatTheme.Space.small) {
                avatar
                    .contentShape(Circle())
                    .onTapGesture {
                        if item.chat.type == "direct" {
                            onAvatarTap()
                        }
                    }

                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(title)
                            .font(ChatTheme.Typography.rowTitle)
                            .foregroundStyle(isUnreadHighlighted ? ChatTheme.Color.accent : ChatTheme.Color.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.88)

                        Spacer(minLength: 8)

                        if let time = item.chat.lastMessageTime {
                            Text(relativeTime(for: time))
                                .font(ChatTheme.Typography.metaCompact)
                                .foregroundStyle(item.hasUnread ? ChatTheme.Color.accent : ChatTheme.Color.textSecondary)
                                .lineLimit(1)
                        }
                    }

                    if item.chat.eventId != nil && item.hasNewEventUpdate {
                        HStack(spacing: 5) {
                            Image(systemName: "megaphone.fill")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(ChatTheme.Color.accent)
                            Text("Event Update")
                                .font(ChatTheme.Typography.metaCompact.weight(.semibold))
                                .foregroundStyle(ChatTheme.Color.accent)
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(ChatTheme.Color.accent.opacity(0.1))
                        .clipShape(Capsule())
                    }

                    HStack(spacing: 8) {
                        Text(subtitleText)
                            .font(ChatTheme.Typography.rowSubtitle)
                            .foregroundStyle(isUnreadHighlighted ? ChatTheme.Color.textPrimary : ChatTheme.Color.textSecondary)
                            .lineLimit(2)
                            .minimumScaleFactor(0.9)
                            .multilineTextAlignment(.leading)

                        Spacer(minLength: 4)

                        HStack(spacing: 5) {
                            ForEach(statusPriority, id: \.self) { status in
                                statusIndicator(status)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, ChatTheme.Space.medium)
            .padding(.vertical, density.verticalPadding)
            .background(isUnreadHighlighted ? ChatTheme.Color.accent.opacity(0.08) : ChatTheme.Color.surface)
            .clipShape(RoundedRectangle(cornerRadius: ChatTheme.Radius.card, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: ChatTheme.Radius.card, style: .continuous)
                    .stroke(isUnreadHighlighted ? ChatTheme.Color.accent.opacity(0.35) : ChatTheme.Color.separator, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .task(id: resolutionKey) {
            resolvedSubtitle = nil
            await resolveDirectIdentityIfNeeded()
            await resolveDirectSubtitleIfNeeded()
            await resolveGroupSubtitleIfNeeded()
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }

    private func statusIndicator(_ status: ThreadStatusPriority) -> some View {
        Group {
            switch status {
            case .unread:
                let unreadCount = max(item.chat.unreadCount, item.state.isMarkedUnread ? 1 : 0)
                if unreadCount > 0 {
                    Text("\(unreadCount)")
                        .font(ChatTheme.Typography.captionStrong)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .frame(minWidth: ChatTheme.Metrics.unreadBadgeMinSize, minHeight: ChatTheme.Metrics.unreadBadgeMinSize)
                        .background(item.state.isMuted ? ChatTheme.Color.badgeNeutral : ChatTheme.Color.unreadBadge)
                        .clipShape(Capsule())
                }
            case .muted:
                if item.state.isMuted {
                    Image(systemName: "speaker.slash.fill")
                        .foregroundStyle(ChatTheme.Color.muted)
                        .font(.system(size: 11, weight: .semibold))
                }
            case .locked:
                if item.state.isLocked {
                    Image(systemName: "lock.fill")
                        .foregroundStyle(ChatTheme.Color.locked)
                        .font(.system(size: 11, weight: .semibold))
                }
            case .pinned:
                if item.state.isPinned {
                    Image(systemName: "pin.fill")
                        .foregroundStyle(ChatTheme.Color.pinned)
                        .font(.system(size: 11, weight: .semibold))
                }
            }
        }
    }

    private var accessibilitySummary: String {
        var parts: [String] = [title, subtitleText]
        if item.hasUnread { parts.append("Unread") }
        if item.state.isMuted { parts.append("Muted") }
        if item.state.isLocked { parts.append("Locked") }
        if item.state.isPinned { parts.append("Pinned") }
        return parts.joined(separator: ", ")
    }

    private var avatar: some View {
        ZStack {
            if let link = resolvedAvatar ?? item.avatarURL,
               let url = URL(string: link),
               !link.isEmpty {
                CachedAsyncImage(url: url) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    Circle().fill(ChatTheme.Color.elevatedSurface)
                }
            } else {
                Circle()
                    .fill(item.chat.type == "direct" ? ChatTheme.Color.accent.opacity(0.86) : ChatTheme.Color.elevatedSurface)
                    .overlay(
                        Text(String(title.prefix(1)).uppercased())
                            .font(ChatTheme.Typography.bodyStrong)
                            .foregroundStyle(item.chat.type == "direct" ? Color.white : ChatTheme.Color.textSecondary)
                    )
            }
        }
        .frame(width: ChatTheme.Metrics.directAvatarSize, height: ChatTheme.Metrics.directAvatarSize)
        .overlay {
            storyRingOverlay
        }
        .clipShape(Circle())
    }

    @ViewBuilder
    private var storyRingOverlay: some View {
        if item.chat.type == "direct", item.storyRingState != .none {
            switch item.storyRingState {
            case .unseen:
                ZStack {
                    Circle()
                        .stroke(
                            AngularGradient(
                                colors: [
                                    ChatTheme.Color.directStoryRingUnseen,
                                    ChatTheme.Color.directStoryRingUnseen.opacity(0.78),
                                    ChatTheme.Color.directStoryRingUnseen
                                ],
                                center: .center
                            ),
                            lineWidth: ChatTheme.Metrics.directAvatarRingWidth + 1.1
                        )
                        .scaleEffect(1.12)

                    Circle()
                        .stroke(Color.white.opacity(0.95), lineWidth: 1.1)
                        .scaleEffect(1.04)
                }
                .shadow(color: ChatTheme.Color.directStoryRingUnseen.opacity(0.25), radius: 5, x: 0, y: 2)

            case .seen:
                ZStack {
                    Circle()
                        .stroke(
                            LinearGradient(
                                colors: [
                                    ChatTheme.Color.directStoryRingSeen.opacity(0.92),
                                    ChatTheme.Color.directStoryRingSeen.opacity(0.62)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: ChatTheme.Metrics.directAvatarRingWidth + 0.8
                        )
                        .scaleEffect(1.10)

                    Circle()
                        .stroke(Color.white.opacity(0.85), lineWidth: 0.95)
                        .scaleEffect(1.03)
                }
                .shadow(color: Color.black.opacity(0.08), radius: 3, x: 0, y: 1)

            case .none:
                EmptyView()
            }
        }
    }

    private func resolveDirectIdentityIfNeeded() async {
        guard item.chat.type == "direct" else {
            resolvedName = item.chat.groupName
            resolvedAvatar = item.chat.groupImageURL
            return
        }

        let otherId = item.otherParticipantId
        guard !otherId.isEmpty else { return }

        if let doc = try? await Firestore.firestore().collection("users").document(otherId).getDocument() {
            let data = doc.data() ?? [:]
            await MainActor.run {
                resolvedName = data["name"] as? String
                resolvedAvatar = data["profileImageURL"] as? String
            }
        }
    }

    private func resolveGroupSubtitleIfNeeded() async {
        guard item.chat.type == "group" else { return }

        let baseMessage = (item.chat.lastMessage ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let baseSenderName = (item.chat.lastMessageSenderName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let baseSenderId = (item.chat.lastMessageSenderId ?? "").trimmingCharacters(in: .whitespacesAndNewlines)

        if !baseMessage.isEmpty {
            if baseSenderId == item.currentUserId {
                resolvedSubtitle = "You: \(baseMessage)"
                return
            }
            if !baseSenderName.isEmpty {
                resolvedSubtitle = "\(baseSenderName): \(baseMessage)"
                return
            }
            if let index = item.chat.participantIds.firstIndex(of: baseSenderId),
               index < item.chat.participantNames.count {
                let fallback = item.chat.participantNames[index].trimmingCharacters(in: .whitespacesAndNewlines)
                if !fallback.isEmpty {
                    resolvedSubtitle = "\(fallback): \(baseMessage)"
                    return
                }
            }
        }

        let snapshot = try? await Firestore.firestore()
            .collection("chats")
            .document(item.chat.id)
            .collection("messages")
            .order(by: "timestamp", descending: true)
            .limit(to: 1)
            .getDocuments()

        guard let data = snapshot?.documents.first?.data() else { return }
        let message = (data["content"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !message.isEmpty else { return }

        let senderName = (data["senderName"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let senderId = (data["senderId"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)

        if senderId == item.currentUserId {
            resolvedSubtitle = "You: \(message)"
        } else if !senderName.isEmpty {
            resolvedSubtitle = "\(senderName): \(message)"
        } else if let index = item.chat.participantIds.firstIndex(of: senderId),
                  index < item.chat.participantNames.count {
            let fallback = item.chat.participantNames[index].trimmingCharacters(in: .whitespacesAndNewlines)
            resolvedSubtitle = fallback.isEmpty ? message : "\(fallback): \(message)"
        } else {
            resolvedSubtitle = message
        }
    }

    private func resolveDirectSubtitleIfNeeded() async {
        guard item.chat.type == "direct" else { return }

        let baseMessage = (item.chat.lastMessage ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !baseMessage.isEmpty {
            let senderId = (item.chat.lastMessageSenderId ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if senderId == item.currentUserId {
                resolvedSubtitle = "You: \(baseMessage)"
            } else {
                resolvedSubtitle = baseMessage
            }
            return
        }

        let snapshot = try? await Firestore.firestore()
            .collection("chats")
            .document(item.chat.id)
            .collection("messages")
            .order(by: "timestamp", descending: true)
            .limit(to: 1)
            .getDocuments()

        guard let data = snapshot?.documents.first?.data() else { return }

        let messageType = MessageType(rawValue: data["type"] as? String ?? "text") ?? .text
        let rawContent = (data["content"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let senderId = (data["senderId"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)

        let preview: String
        switch messageType {
        case .text:
            preview = rawContent.isEmpty ? "Message" : rawContent
        case .image:
            preview = rawContent.isEmpty ? "Sent an image" : rawContent
        case .video:
            preview = rawContent.isEmpty ? "Sent a video" : rawContent
        case .file:
            preview = rawContent.isEmpty ? "Sent a file" : rawContent
        case .audio:
            preview = rawContent.isEmpty ? "Sent an audio message" : rawContent
        }

        resolvedSubtitle = senderId == item.currentUserId ? "You: \(preview)" : preview
    }

    private func relativeTime(for date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return date.formatted(date: .omitted, time: .shortened) }
        if calendar.isDateInYesterday(date) { return "Yesterday" }
        if let weekAgo = calendar.date(byAdding: .day, value: -6, to: Date()), date > weekAgo {
            return date.formatted(.dateTime.weekday(.abbreviated))
        }
        return date.formatted(.dateTime.month().day())
    }
}

struct ThreadInboxScreen<Header: View, RowContent: View>: View {
    let phase: ThreadInboxPhase
    let onRetry: (() -> Void)?
    let header: Header
    let rowContent: () -> RowContent

    init(
        phase: ThreadInboxPhase,
        onRetry: (() -> Void)? = nil,
        @ViewBuilder header: () -> Header,
        @ViewBuilder rowContent: @escaping () -> RowContent
    ) {
        self.phase = phase
        self.onRetry = onRetry
        self.header = header()
        self.rowContent = rowContent
    }

    init(
        isLoading: Bool,
        isEmpty: Bool,
        emptyTitle: String,
        emptySubtitle: String,
        onRetry: (() -> Void)? = nil,
        @ViewBuilder header: () -> Header,
        @ViewBuilder rowContent: @escaping () -> RowContent
    ) {
        if isLoading {
            self.phase = .loading()
        } else if isEmpty {
            self.phase = .empty(title: emptyTitle, subtitle: emptySubtitle)
        } else {
            self.phase = .content
        }
        self.onRetry = onRetry
        self.header = header()
        self.rowContent = rowContent
    }

    var body: some View {
        VStack(spacing: ChatTheme.Space.medium) {
            header

            switch phase {
            case .loading(let message):
                VStack(spacing: ChatTheme.Space.small) {
                    ProgressView()
                    Text(message)
                        .font(ChatTheme.Typography.caption)
                        .foregroundStyle(ChatTheme.Color.textSecondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            case .content:
                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: ChatTheme.Space.small) {
                        rowContent()
                    }
                    .padding(.bottom, 88)
                }

            case .empty(let title, let subtitle):
                ContentUnavailableView(
                    title,
                    systemImage: "bubble.left.and.bubble.right",
                    description: Text(subtitle)
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            case .error(let title, let subtitle):
                VStack(spacing: ChatTheme.Space.small) {
                    ContentUnavailableView(
                        title,
                        systemImage: "wifi.exclamationmark",
                        description: Text(subtitle)
                    )

                    if let onRetry {
                        Button("Retry") { onRetry() }
                            .font(ChatTheme.Typography.button)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 10)
                            .background(ChatTheme.Color.accent)
                            .clipShape(Capsule())
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .padding(.horizontal, ChatTheme.Space.large)
        .padding(.top, ChatTheme.Space.small)
    }
}
