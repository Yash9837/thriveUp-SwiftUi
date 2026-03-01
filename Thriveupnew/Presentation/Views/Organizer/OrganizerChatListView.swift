import SwiftUI
import FirebaseFirestore
import FirebaseAuth
import LocalAuthentication

private enum OrganizerScope: String, CaseIterable {
    case personal = "Personal"
    case events = "Events"
}

private enum OrganizerPersonalFilter: String, CaseIterable {
    case all = "All"
    case direct = "Direct"
    case groups = "Groups"
}

private struct OrganizerRowFramePreferenceKey: PreferenceKey {
    static var defaultValue: [String: CGRect] = [:]

    static func reduce(value: inout [String: CGRect], nextValue: () -> [String: CGRect]) {
        value.merge(nextValue(), uniquingKeysWith: { _, new in new })
    }
}

struct OrganizerChatListView: View {
    @StateObject private var chatRepository = ChatRepository()
    @EnvironmentObject var authViewModel: AuthViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var threadBundle: EngageThreadBundle = .empty
    @State private var organizerEventThreads: [ChatModel] = []

    @State private var selectedScope: OrganizerScope = .personal
    @State private var personalFilter: OrganizerPersonalFilter = .all
    @State private var searchText = ""
    @State private var showArchived = false
    @State private var isLoading = true

    @State private var userChatState: [String: UserChatListState] = [:]
    @State private var chatsListener: ListenerRegistration?
    @State private var userChatStateListener: ListenerRegistration?

    @State private var unlockedChats: Set<String> = []
    @State private var chatLists: [UserChatList] = []
    @State private var selectedListId: String?

    @State private var selectedChat: ChatModel?
    @State private var showChat = false
    @State private var moreActionsChat: ChatModel?
    @State private var rowFrames: [String: CGRect] = [:]

    @State private var showDeleteConfirmation = false
    @State private var pendingDeleteChat: ChatModel?
    @State private var blockedUsers: Set<String> = []

    @State private var organizerEventChatIds: Set<String> = []
    @State private var showPostUpdateSheet = false
    @State private var postUpdateChat: ChatModel?
    @State private var updateTitle = ""
    @State private var updateContent = ""

    @State private var showManageUpdatesSheet = false
    @State private var manageUpdatesChat: ChatModel?
    @State private var inboxErrorMessage: String?
    @State private var unreadEventUpdateChatIds: Set<String> = []
    @State private var eventUpdatesTask: Task<Void, Never>?
    @State private var bootstrappedUserId: String?
    @State private var realtimeUnreadByChatId: [String: Int] = [:]
    @State private var unreadCountsTask: Task<Void, Never>?
    @State private var chatSummaryByChatId: [String: ChatSummaryRealtimeState] = [:]
    @State private var summaryTask: Task<Void, Never>?

    private var currentUserId: String { authViewModel.currentUser?.id ?? Auth.auth().currentUser?.uid ?? "" }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                ChatTheme.Color.backgroundGradient.ignoresSafeArea()

                ThreadInboxScreen(phase: inboxPhase, onRetry: {
                    Task { await refreshData() }
                }) {
                    VStack(spacing: ChatTheme.Space.medium) {
                        titleBlock
                        scopeTabs
                        ChatSearchSurface(searchText: $searchText)
                    }
                } rowContent: {
                    ForEach(visibleItems) { item in
                        ThreadRowCard(
                            item: item,
                            density: .comfortable,
                            statusPriority: [.unread, .muted, .locked, .pinned]
                        ) {
                            Task { await openChat(item.chat) }
                        } onAvatarTap: {
                            // no-op for organizer
                        }
                        .contextMenu {
                            chatContextMenu(item.chat)
                        }
                        .swipeActions(edge: .leading, allowsFullSwipe: false) {
                            Button {
                                Task { await togglePin(chat: item.chat) }
                            } label: {
                                Label(item.state.isPinned ? "Unpin" : "Pin", systemImage: item.state.isPinned ? "pin.slash" : "pin")
                            }
                            .tint(.yellow)

                            Button {
                                Task { await toggleMarkedUnread(chat: item.chat) }
                            } label: {
                                Label(item.state.isMarkedUnread ? "Read" : "Unread", systemImage: item.state.isMarkedUnread ? "envelope.open" : "envelope.badge")
                            }
                            .tint(.blue)
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button {
                                Task { await toggleArchive(chat: item.chat) }
                            } label: {
                                Label(item.state.isArchived ? "Unarchive" : "Archive", systemImage: "archivebox")
                            }
                            .tint(ChatTheme.Color.accent)

                            Button(role: .destructive) {
                                pendingDeleteChat = item.chat
                                showDeleteConfirmation = true
                            } label: {
                                Label(item.chat.eventId != nil ? "Leave" : "Delete", systemImage: "trash")
                            }
                        }
                        .transition(reduceMotion ? .identity : .opacity.combined(with: .move(edge: .bottom)))
                    }
                }

                if !manageableEventChats.isEmpty {
                    organizerUpdateFAB
                }

            }
            .navigationBarHidden(true)
            .navigationDestination(isPresented: $showChat) {
                if let selectedChat {
                    chatDetailView(chat: selectedChat)
                }
            }
            .alert("Delete Chat?", isPresented: $showDeleteConfirmation) {
                Button("Cancel", role: .cancel) { pendingDeleteChat = nil }
                Button("Delete", role: .destructive) { Task { await performConfirmedDelete() } }
            } message: {
                Text("This will remove this chat from your list.")
            }
            .sheet(isPresented: $showPostUpdateSheet) {
                postUpdateSheet
            }
            .sheet(isPresented: $showManageUpdatesSheet) {
                if let manageUpdatesChat, let eventId = manageUpdatesChat.eventId {
                    OrganizerEventUpdatesManagerSheet(
                        chatRepository: chatRepository,
                        eventId: eventId,
                        actorUserId: currentUserId
                    )
                }
            }
            .onAppear {
                AppState.shared.resetTabOverlayVisibility(source: "organizer_chat_list")
                if !currentUserId.isEmpty {
                    startListeners()
                    startRealtimeUnreadSignals()
                    if eventUpdatesTask == nil {
                        startEventUpdateSignals(for: organizerEventThreads)
                    }
                }
                Task { await bootstrapIfNeeded() }
            }
            .onChange(of: currentUserId) { _ in
                startRealtimeUnreadSignals()
                Task { await bootstrapIfNeeded() }
            }
            .onDisappear {
                // Keep listeners attached during chat navigation to ensure list is hot
                // and reflects message changes immediately on back.
            }
        }
    }

    private var titleBlock: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Engage")
                    .font(.system(size: 40, weight: .bold, design: .default))
                    .foregroundStyle(ChatTheme.Color.textPrimary)
            }
        }
    }

    private var scopeTabs: some View {
        HStack(spacing: 10) {
            ForEach(OrganizerScope.allCases, id: \.self) { scope in
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        selectedScope = scope
                    }
                } label: {
                    Text(scope.rawValue)
                        .font(ChatTheme.Typography.captionStrong)
                        .foregroundStyle(selectedScope == scope ? .white : ChatTheme.Color.textPrimary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 38)
                        .background(selectedScope == scope ? ChatTheme.Color.accent : ChatTheme.Color.elevatedSurface)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var actionRail: some View {
        HStack(spacing: ChatTheme.Space.small) {
            Button {
                showArchived.toggle()
            } label: {
                Label(showArchived ? "Archived" : "Active", systemImage: showArchived ? "archivebox.fill" : "tray.fill")
                    .font(ChatTheme.Typography.captionStrong)
                    .foregroundStyle(ChatTheme.Color.textPrimary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(ChatTheme.Color.elevatedSurface)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)

            Spacer()

            Menu {
                Button("Create List from Visible") {
                    Task { await createListFromVisibleChats() }
                }
                if selectedScope == .events {
                    Button("Post Event Update") {
                        if let chat = filteredEventChats.first(where: { canManageEventUpdates($0) }) {
                            postUpdateChat = chat
                            updateTitle = ""
                            updateContent = ""
                            showPostUpdateSheet = true
                        }
                    }
                }
            } label: {
                Label("Actions", systemImage: "slider.horizontal.3")
                    .font(ChatTheme.Typography.captionStrong)
                    .foregroundStyle(ChatTheme.Color.textPrimary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(ChatTheme.Color.elevatedSurface)
                    .clipShape(Capsule())
            }
        }
    }

    private var filterRail: some View {
        ThreadQuickActionsBar(
            items: OrganizerPersonalFilter.allCases.map(\.rawValue),
            selectedItem: personalFilter.rawValue,
            onSelect: { value in
                personalFilter = OrganizerPersonalFilter(rawValue: value) ?? .all
            }
        )
    }

    private var postUpdateSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Choose Event")
                        .font(ChatTheme.Typography.captionStrong)
                        .foregroundStyle(ChatTheme.Color.textSecondary)

                    VStack(spacing: 8) {
                        ForEach(manageableEventChats, id: \.id) { chat in
                            Button {
                                postUpdateChat = chat
                            } label: {
                                HStack(spacing: 10) {
                                    Group {
                                        if let url = chat.groupImageURL, let imageURL = URL(string: url) {
                                            CachedAsyncImage(url: imageURL) { image in
                                                image.resizable().scaledToFill()
                                            } placeholder: {
                                                Circle().fill(ChatTheme.Color.elevatedSurface)
                                            }
                                        } else {
                                            Circle()
                                                .fill(ChatTheme.Color.elevatedSurface)
                                                .overlay(
                                                    Text(chat.groupName?.prefix(1).uppercased() ?? "E")
                                                        .font(.system(size: 12, weight: .bold))
                                                        .foregroundStyle(ChatTheme.Color.textSecondary)
                                                )
                                        }
                                    }
                                    .frame(width: 30, height: 30)
                                    .clipShape(Circle())

                                    Text(chat.groupName ?? "Event Chat")
                                        .font(ChatTheme.Typography.captionStrong)
                                        .foregroundStyle(ChatTheme.Color.textPrimary)
                                        .lineLimit(1)

                                    Spacer()

                                    Image(systemName: postUpdateChat?.id == chat.id ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(postUpdateChat?.id == chat.id ? ChatTheme.Color.accent : ChatTheme.Color.textSecondary)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 10)
                                .background(ChatTheme.Color.surface)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(postUpdateChat?.id == chat.id ? ChatTheme.Color.accent.opacity(0.6) : ChatTheme.Color.separator, lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Title (Optional)")
                            .font(ChatTheme.Typography.captionStrong)
                            .foregroundStyle(ChatTheme.Color.textSecondary)
                        TextField("Update title", text: $updateTitle)
                            .font(ChatTheme.Typography.body)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(ChatTheme.Color.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(ChatTheme.Color.separator, lineWidth: 1)
                            )
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Update")
                            .font(ChatTheme.Typography.captionStrong)
                            .foregroundStyle(ChatTheme.Color.textSecondary)
                        TextField("Write organizer update...", text: $updateContent, axis: .vertical)
                            .lineLimit(4...8)
                            .font(ChatTheme.Typography.body)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(ChatTheme.Color.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(ChatTheme.Color.separator, lineWidth: 1)
                            )
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
            }
            .background(ChatTheme.Color.backgroundGradient.ignoresSafeArea())
            .navigationTitle("Post Event Update")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { showPostUpdateSheet = false }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Post") { Task { await postOrganizerUpdate() } }
                        .disabled(postUpdateChat == nil || updateContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private var organizerUpdateFAB: some View {
        VStack {
            Spacer()
            HStack {
                Spacer()
                Button {
                    postUpdateChat = nil
                    updateTitle = ""
                    updateContent = ""
                    showPostUpdateSheet = true
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "megaphone.fill")
                            .font(.system(size: 14, weight: .bold))
                        Text("Update")
                            .font(ChatTheme.Typography.captionStrong)
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .background(ChatTheme.Color.accent)
                    .clipShape(Capsule())
                    .shadow(color: .black.opacity(0.2), radius: 12, y: 5)
                }
                .padding(.trailing, ChatTheme.Space.large)
                .padding(.bottom, ChatTheme.Space.large)
                .accessibilityLabel("Post event update")
            }
        }
    }

    private var visibleItems: [ThreadPresentationItem] {
        let chats = selectedScope == .personal ? filteredPersonalChats : filteredEventChats
        return chats.map { chat in
            var displayChat = chat
            let realtimeCount = realtimeUnreadByChatId[chat.id] ?? 0
            let markedUnread = (userChatState[chat.id]?.isMarkedUnread ?? false)
            displayChat.unreadCount = max(realtimeCount, markedUnread ? 1 : 0)
            if let summary = chatSummaryByChatId[chat.id] {
                displayChat.lastMessage = summary.lastMessage
                displayChat.lastMessageSenderId = summary.lastMessageSenderId
                displayChat.lastMessageSenderName = summary.lastMessageSenderName
                displayChat.lastMessageTime = Date(timeIntervalSince1970: summary.lastMessageTimestampMs / 1000)
            }
            return ThreadPresentationItem(
                id: displayChat.id,
                chat: displayChat,
                state: userChatState[chat.id] ?? UserChatListState(),
                currentUserId: currentUserId,
                storyRingState: .none,
                hasNewEventUpdate: unreadEventUpdateChatIds.contains(chat.id)
            )
        }
    }

    private var inboxPhase: ThreadInboxPhase {
        if isLoading {
            return .loading(message: "Syncing organizer conversations")
        }
        if let inboxErrorMessage {
            return .error(title: "Unable to load organizer chats", subtitle: inboxErrorMessage)
        }
        if visibleItems.isEmpty {
            if selectedScope == .personal {
                return .empty(title: "No personal chats", subtitle: "Direct and group threads appear here.")
            }
            return .empty(title: "No event chats", subtitle: "Event conversations managed by you appear here.")
        }
        return .content
    }

    private var filteredPersonalChats: [ChatModel] {
        let scoped: [ChatModel]
        switch personalFilter {
        case .direct:
            scoped = threadBundle.personalDirect.filter(shouldDisplayInInbox)
        case .groups:
            scoped = threadBundle.personalGroups
        case .all:
            scoped = threadBundle.personalDirect.filter(shouldDisplayInInbox) + threadBundle.personalGroups
        }

        let archivedFiltered = scoped.filter { (userChatState[$0.id]?.isArchived ?? false) == showArchived }
        let listFiltered = filterBySelectedList(archivedFiltered)

        guard !searchText.isEmpty else { return sortChats(listFiltered) }

        return sortChats(listFiltered.filter { chat in
            let messageMatch = (chat.lastMessage ?? "").localizedCaseInsensitiveContains(searchText)
            let nameMatch = chat.participantNames.joined(separator: " ").localizedCaseInsensitiveContains(searchText)
            let groupMatch = (chat.groupName ?? "").localizedCaseInsensitiveContains(searchText)
            return messageMatch || nameMatch || groupMatch
        })
    }

    private var filteredEventChats: [ChatModel] {
        let scoped = organizerEventThreads.filter { (userChatState[$0.id]?.isArchived ?? false) == showArchived }
        let listFiltered = filterBySelectedList(scoped)

        guard !searchText.isEmpty else { return sortChats(listFiltered) }

        return sortChats(listFiltered.filter { chat in
            let messageMatch = (chat.lastMessage ?? "").localizedCaseInsensitiveContains(searchText)
            let nameMatch = (chat.groupName ?? "").localizedCaseInsensitiveContains(searchText)
            return messageMatch || nameMatch
        })
    }

    private var manageableEventChats: [ChatModel] {
        sortChats(organizerEventThreads.filter { canManageEventUpdates($0) })
    }

    @ViewBuilder
    private func chatContextMenu(_ chat: ChatModel) -> some View {
        let state = userChatState[chat.id]

        if chat.type == "direct" {
            ForEach(directChatActionItems(for: chat)) { item in
                Button(role: item.role) {
                    performDirectChatAction(item.kind, for: chat)
                } label: {
                    Label(item.title, systemImage: item.systemImage)
                }
            }
        } else {
            Button {
                Task { await togglePin(chat: chat) }
            } label: {
                Label((state?.isPinned ?? false) ? "Unpin" : "Pin", systemImage: (state?.isPinned ?? false) ? "pin.slash" : "pin")
            }

            Button {
                Task { await toggleArchive(chat: chat) }
            } label: {
                Label((state?.isArchived ?? false) ? "Unarchive" : "Archive", systemImage: (state?.isArchived ?? false) ? "tray.and.arrow.up" : "archivebox")
            }

            Button {
                Task { await toggleMarkedUnread(chat: chat) }
            } label: {
                Label((state?.isMarkedUnread ?? false) ? "Mark as Read" : "Mark as Unread", systemImage: (state?.isMarkedUnread ?? false) ? "envelope.open" : "envelope.badge")
            }

            Button {
                Task { await toggleLock(chat: chat) }
            } label: {
                Label((state?.isLocked ?? false) ? "Unlock" : "Lock", systemImage: (state?.isLocked ?? false) ? "lock.open" : "lock")
            }
        }

        if chat.eventId != nil && canManageEventUpdates(chat) {
            Divider()

            Button {
                postUpdateChat = chat
                updateTitle = ""
                updateContent = ""
                showPostUpdateSheet = true
            } label: {
                Label("Post Update", systemImage: "square.and.pencil")
            }

            Button {
                manageUpdatesChat = chat
                showManageUpdatesSheet = true
            } label: {
                Label("Manage Updates", systemImage: "slider.horizontal.3")
            }
        }

        if chat.type != "direct" {
            Divider()
            Button(role: .destructive) {
                pendingDeleteChat = chat
                showDeleteConfirmation = true
            } label: {
                Label(chat.eventId != nil ? "Leave Event Chat" : "Delete/Leave", systemImage: "trash")
            }
        }
    }

    private func directChatActionItems(for chat: ChatModel) -> [ChatActionItem] {
        let state = userChatState[chat.id] ?? UserChatListState()
        return [
            ChatActionItem(kind: state.isMuted ? .unmute : .mute),
            ChatActionItem(kind: state.isMarkedUnread ? .markRead : .markUnread),
            ChatActionItem(kind: state.isLocked ? .unlock : .lock),
            ChatActionItem(kind: state.isPinned ? .unpin : .pin),
            ChatActionItem(kind: state.isArchived ? .unarchive : .archive),
            ChatActionItem(kind: isDirectChatBlocked(chat) ? .unblock : .block),
            ChatActionItem(kind: .deleteChat, title: "Delete Chat")
        ]
    }

    private func presentActions(for chat: ChatModel) {
        withAnimation(.spring(response: 0.24, dampingFraction: 0.9)) {
            moreActionsChat = chat
        }
    }

    private func actionMenuPosition(for chatId: String, in container: CGSize) -> CGPoint {
        let frame = rowFrames[chatId] ?? CGRect(x: container.width * 0.5, y: container.height * 0.5, width: 1, height: 1)
        let menuWidth = min(container.width - 24, 320)
        let xPadding = (menuWidth * 0.5) + 12
        let x = min(max(frame.midX, xPadding), container.width - xPadding)

        let topY: CGFloat = 130
        let bottomY: CGFloat = max(topY, container.height - 190)
        let preferredY = frame.midY
        let y = min(max(preferredY, topY), bottomY)
        return CGPoint(x: x, y: y)
    }

    private func customActionsSheet(for chat: ChatModel) -> some View {
        VStack(spacing: 2) {
            if chat.type == "direct" {
                ForEach(directChatActionItems(for: chat)) { item in
                    Button {
                        let action = item.kind
                        moreActionsChat = nil
                        performDirectChatAction(action, for: chat)
                    } label: {
                        actionRow(title: item.title, icon: item.systemImage, destructive: item.role == .destructive)
                    }
                    .buttonStyle(.plain)

                    if item.id != directChatActionItems(for: chat).last?.id {
                        Divider().padding(.leading, 52)
                    }
                }
            } else {
                let state = userChatState[chat.id]

                Button {
                    moreActionsChat = nil
                    Task { await togglePin(chat: chat) }
                } label: {
                    actionRow(
                        title: (state?.isPinned ?? false) ? "Unpin" : "Pin",
                        icon: (state?.isPinned ?? false) ? "pin.slash" : "pin"
                    )
                }
                .buttonStyle(.plain)
                Divider().padding(.leading, 52)

                Button {
                    moreActionsChat = nil
                    Task { await toggleArchive(chat: chat) }
                } label: {
                    actionRow(
                        title: (state?.isArchived ?? false) ? "Unarchive" : "Archive",
                        icon: (state?.isArchived ?? false) ? "tray.and.arrow.up" : "archivebox"
                    )
                }
                .buttonStyle(.plain)
                Divider().padding(.leading, 52)

                Button {
                    moreActionsChat = nil
                    Task { await toggleMarkedUnread(chat: chat) }
                } label: {
                    actionRow(
                        title: (state?.isMarkedUnread ?? false) ? "Mark as Read" : "Mark as Unread",
                        icon: (state?.isMarkedUnread ?? false) ? "envelope.open" : "envelope.badge"
                    )
                }
                .buttonStyle(.plain)
                Divider().padding(.leading, 52)

                Button {
                    moreActionsChat = nil
                    Task { await toggleLock(chat: chat) }
                } label: {
                    actionRow(
                        title: (state?.isLocked ?? false) ? "Unlock" : "Lock",
                        icon: (state?.isLocked ?? false) ? "lock.open" : "lock"
                    )
                }
                .buttonStyle(.plain)

                if chat.eventId != nil && canManageEventUpdates(chat) {
                    Divider().padding(.leading, 52)
                    Button {
                        moreActionsChat = nil
                        postUpdateChat = chat
                        updateTitle = ""
                        updateContent = ""
                        showPostUpdateSheet = true
                    } label: {
                        actionRow(title: "Post Update", icon: "square.and.pencil")
                    }
                    .buttonStyle(.plain)
                    Divider().padding(.leading, 52)
                    Button {
                        moreActionsChat = nil
                        manageUpdatesChat = chat
                        showManageUpdatesSheet = true
                    } label: {
                        actionRow(title: "Manage Updates", icon: "slider.horizontal.3")
                    }
                    .buttonStyle(.plain)
                }

                Divider().padding(.leading, 52)
                Button {
                    moreActionsChat = nil
                    pendingDeleteChat = chat
                    showDeleteConfirmation = true
                } label: {
                    actionRow(
                        title: chat.eventId != nil ? "Leave Event Chat" : "Delete/Leave",
                        icon: "trash",
                        destructive: true
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 6)
        .background(ChatTheme.Color.surface)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(ChatTheme.Color.separator, lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.18), radius: 20, y: 8)
    }

    private func actionRow(title: String, icon: String, destructive: Bool = false) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(destructive ? Color.red : ChatTheme.Color.accent)
                .frame(width: 24)
            Text(title)
                .font(.system(size: 19, weight: .regular))
                .foregroundStyle(destructive ? Color.red : ChatTheme.Color.textPrimary)
            Spacer()
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
    }

    private func performDirectChatAction(_ action: ChatActionKind, for chat: ChatModel) {
        switch action {
        case .mute, .unmute:
            Task { await toggleMute(chat: chat) }
        case .markRead, .markUnread:
            Task { await toggleMarkedUnread(chat: chat) }
        case .lock, .unlock:
            Task { await toggleLock(chat: chat) }
        case .pin, .unpin:
            Task { await togglePin(chat: chat) }
        case .archive, .unarchive:
            Task { await toggleArchive(chat: chat) }
        case .block, .unblock:
            Task { await toggleBlock(chat: chat) }
        case .deleteChat:
            pendingDeleteChat = chat
            showDeleteConfirmation = true
        default:
            break
        }
    }

    private func sortChats(_ chats: [ChatModel]) -> [ChatModel] {
        chats.sorted { lhs, rhs in
            let leftPinned = userChatState[lhs.id]?.isPinned ?? false
            let rightPinned = userChatState[rhs.id]?.isPinned ?? false
            if leftPinned != rightPinned {
                return leftPinned && !rightPinned
            }
            let leftSummaryMs = chatSummaryByChatId[lhs.id]?.lastMessageTimestampMs ?? 0
            let rightSummaryMs = chatSummaryByChatId[rhs.id]?.lastMessageTimestampMs ?? 0
            if leftSummaryMs != rightSummaryMs {
                return leftSummaryMs > rightSummaryMs
            }
            return (lhs.lastMessageTime ?? .distantPast) > (rhs.lastMessageTime ?? .distantPast)
        }
    }

    private func shouldDisplayInInbox(_ chat: ChatModel) -> Bool {
        let hasTimestamp = chat.lastMessageTime != nil
        let hasText = !(chat.lastMessage ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .isEmpty
        if chat.type == "direct" {
            return hasTimestamp || hasText
        }
        return true
    }

    private func startListeners() {
        guard let userId = authViewModel.currentUser?.id else { return }

        chatsListener?.remove()
        chatsListener = chatRepository.observeChats(userId: userId) { chats in
            Task { @MainActor in
                let direct = chats.filter { $0.type == "direct" }
                let groups = chats.filter { $0.type == "group" }

                let existingEventIds = Set(self.organizerEventThreads.map(\.id))
                let inferredEventGroups = groups.filter { chat in
                    if let eventId = chat.eventId, !eventId.isEmpty {
                        return true
                    }
                    return existingEventIds.contains(chat.id)
                }
                let inferredEventGroupIds = Set(inferredEventGroups.map(\.id))
                let personalGroups = groups.filter { !inferredEventGroupIds.contains($0.id) }

                self.threadBundle = EngageThreadBundle(
                    personalDirect: direct,
                    personalGroups: personalGroups,
                    eventThreads: inferredEventGroups
                )

                let organizerEventSet = Set(self.organizerEventThreads.map(\.id))
                let organizerRealtime = groups.filter { group in
                    organizerEventSet.contains(group.id) || (!(group.eventId ?? "").isEmpty && self.organizerEventChatIds.contains(group.id))
                }
                if !organizerRealtime.isEmpty {
                    self.organizerEventThreads = organizerRealtime
                } else if self.organizerEventThreads.isEmpty {
                    self.organizerEventThreads = inferredEventGroups
                } else {
                    let byId = Dictionary(uniqueKeysWithValues: groups.map { ($0.id, $0) })
                    self.organizerEventThreads = self.organizerEventThreads.map { byId[$0.id] ?? $0 }
                }

                self.startEventUpdateSignals(for: self.organizerEventThreads)
                self.inboxErrorMessage = nil
                if self.isLoading {
                    self.isLoading = false
                }
            }
        }

        userChatStateListener?.remove()
        userChatStateListener = chatRepository.observeUserChatListState(userId: userId) { state in
            userChatState = state
        }
    }

    private func refreshData() async {
        guard let userId = authViewModel.currentUser?.id else { return }
        isLoading = true
        defer { isLoading = false }

        do {
            threadBundle = try await chatRepository.fetchEngageThreads(userId: userId)
            organizerEventThreads = try await chatRepository.fetchOrganizerEventThreads(organizerId: userId)
            userChatState = (try? await chatRepository.fetchUserChatListState(userId: userId)) ?? userChatState
            await refreshOrganizerEventPrivileges(chats: organizerEventThreads)
            await loadBlockedUsers()
            chatLists = (try? await chatRepository.fetchChatLists(userId: userId)) ?? []
            inboxErrorMessage = nil
            startEventUpdateSignals(for: organizerEventThreads)
        } catch {
            inboxErrorMessage = "Check your internet connection and retry."
            print("Error loading organizer chats: \(error)")
        }
    }

    private func bootstrapIfNeeded() async {
        guard !currentUserId.isEmpty else {
            await MainActor.run { isLoading = true }
            return
        }
        guard bootstrappedUserId != currentUserId else { return }
        await MainActor.run {
            bootstrappedUserId = currentUserId
            isLoading = true
        }
        startListeners()
        await refreshData()
        await loadBlockedUsers()
    }

    private func startEventUpdateSignals(for eventChats: [ChatModel]) {
        eventUpdatesTask?.cancel()
        let eventIdByChatId = eventChats.reduce(into: [String: String]()) { partialResult, chat in
            if let eventId = chat.eventId, !eventId.isEmpty {
                partialResult[chat.id] = eventId
            }
        }
        guard !eventIdByChatId.isEmpty else {
            unreadEventUpdateChatIds = []
            return
        }

        eventUpdatesTask = Task {
            for await unread in _chatRepository.wrappedValue.listenToEventUnreadByChatRTDB(
                eventIdByChatId: eventIdByChatId,
                userId: currentUserId
            ) {
                await MainActor.run {
                    unreadEventUpdateChatIds = unread
                }
            }
        }
    }

    private func startRealtimeUnreadSignals() {
        unreadCountsTask?.cancel()
        summaryTask?.cancel()
        guard !currentUserId.isEmpty else {
            realtimeUnreadByChatId = [:]
            chatSummaryByChatId = [:]
            return
        }

        unreadCountsTask = Task {
            for await counts in chatRepository.listenToRealtimeUnreadCounts(userId: currentUserId) {
                await MainActor.run {
                    realtimeUnreadByChatId = counts
                }
            }
        }
        summaryTask = Task {
            for await summaries in chatRepository.listenToChatSummaryRTDB(userId: currentUserId) {
                await MainActor.run {
                    chatSummaryByChatId = summaries
                }
            }
        }
    }

    private func refreshOrganizerEventPrivileges(chats: [ChatModel]) async {
        let currentUserId = authViewModel.currentUser?.id ?? ""
        guard !currentUserId.isEmpty else {
            organizerEventChatIds = []
            return
        }

        var allowedChatIds: Set<String> = []
        for chat in chats {
            if chat.canPostEventUpdates(userId: currentUserId) {
                allowedChatIds.insert(chat.id)
            }
        }

        organizerEventChatIds = allowedChatIds
    }

    private func performConfirmedDelete() async {
        guard let userId = authViewModel.currentUser?.id, let chat = pendingDeleteChat else { return }
        removeChatFromLocalBundle(chatId: chat.id)

        do {
            if chat.type == "direct" {
                try await chatRepository.deleteChat(chatId: chat.id, userId: userId)
            } else if chat.eventId != nil {
                try await chatRepository.leaveGroupChat(chatId: chat.id, userId: userId)
            } else if chat.creatorId == userId {
                try await chatRepository.deleteChat(chatId: chat.id)
            } else {
                try await chatRepository.leaveGroupChat(chatId: chat.id, userId: userId)
            }
        } catch {
            print("Delete failed: \(error)")
        }

        pendingDeleteChat = nil
        await refreshData()
    }

    private func togglePin(chat: ChatModel) async {
        guard let userId = authViewModel.currentUser?.id else { return }
        let current = userChatState[chat.id]?.isPinned ?? false
        do {
            if !current {
                let pinnedCount = userChatState.values.filter { $0.isPinned }.count
                if pinnedCount >= 3 { return }
            }
            setUserChatState(chatId: chat.id) { state in
                state["isPinned"] = !current
            }
            try await chatRepository.updateChatListState(chatId: chat.id, userId: userId, isPinned: !current)
        } catch {
            print("Toggle pin failed: \(error)")
            await refreshData()
        }
    }

    private func toggleArchive(chat: ChatModel) async {
        guard let userId = authViewModel.currentUser?.id else { return }
        let current = userChatState[chat.id]?.isArchived ?? false
        do {
            setUserChatState(chatId: chat.id) { state in
                state["isArchived"] = !current
            }
            try await chatRepository.updateChatListState(chatId: chat.id, userId: userId, isArchived: !current)
        } catch {
            print("Toggle archive failed: \(error)")
            await refreshData()
        }
    }

    private func toggleMarkedUnread(chat: ChatModel) async {
        guard let userId = authViewModel.currentUser?.id else { return }
        let current = userChatState[chat.id]?.isMarkedUnread ?? false
        do {
            setUserChatState(chatId: chat.id) { state in
                state["isMarkedUnread"] = !current
            }
            try await chatRepository.updateChatListState(chatId: chat.id, userId: userId, isMarkedUnread: !current)
            if !current {
                let count = max(realtimeUnreadByChatId[chat.id] ?? 0, 1)
                try? await chatRepository.setRealtimeUnreadCount(chatId: chat.id, userId: userId, count: count)
            } else {
                try? await chatRepository.markChatAsRead(chatId: chat.id, userId: userId)
            }
        } catch {
            print("Toggle unread failed: \(error)")
            await refreshData()
        }
    }

    private func toggleLock(chat: ChatModel) async {
        guard let userId = authViewModel.currentUser?.id else { return }
        let current = userChatState[chat.id]?.isLocked ?? false
        do {
            setUserChatState(chatId: chat.id) { state in
                state["isLocked"] = !current
            }
            try await chatRepository.updateChatListState(chatId: chat.id, userId: userId, isLocked: !current)
            if current {
                unlockedChats.remove(chat.id)
            }
        } catch {
            print("Toggle lock failed: \(error)")
            await refreshData()
        }
    }

    private func toggleMute(chat: ChatModel) async {
        guard let userId = authViewModel.currentUser?.id else { return }
        let currentMuted = userChatState[chat.id]?.isMuted ?? false
        do {
            try await chatRepository.updateChatPreferences(
                chatId: chat.id,
                userId: userId,
                isMuted: !currentMuted,
                notificationsMode: !currentMuted ? .muted : .all
            )
            await refreshData()
        } catch {
            print("Toggle mute failed: \(error)")
        }
    }

    private func openChat(_ chat: ChatModel) async {
        realtimeUnreadByChatId[chat.id] = 0
        let isLocked = userChatState[chat.id]?.isLocked ?? false
        if isLocked && !unlockedChats.contains(chat.id) {
            let unlocked = await authenticateUnlock()
            guard unlocked else { return }
            unlockedChats.insert(chat.id)
        }
        if let eventId = chat.eventId, !eventId.isEmpty {
            try? await _chatRepository.wrappedValue.markEventUpdatesRead(eventId: eventId, userId: currentUserId)
        }
        selectedChat = chat
        showChat = true
    }

    private func authenticateUnlock() async -> Bool {
        await withCheckedContinuation { continuation in
            let context = LAContext()
            var error: NSError?
            guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
                continuation.resume(returning: false)
                return
            }
            context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Unlock chat") { success, _ in
                continuation.resume(returning: success)
            }
        }
    }

    private func canManageEventUpdates(_ chat: ChatModel) -> Bool {
        guard chat.eventId != nil else { return false }
        return chat.canPostEventUpdates(userId: currentUserId) || organizerEventChatIds.contains(chat.id)
    }

    private func isDirectChatBlocked(_ chat: ChatModel) -> Bool {
        guard chat.type == "direct" else { return false }
        let currentUserId = authViewModel.currentUser?.id ?? ""
        let otherUserId = chat.participantIds.first(where: { $0 != currentUserId }) ?? ""
        return blockedUsers.contains(otherUserId)
    }

    private func toggleBlock(chat: ChatModel) async {
        guard chat.type == "direct", let currentUserId = authViewModel.currentUser?.id else { return }
        let otherUserId = chat.participantIds.first(where: { $0 != currentUserId }) ?? ""
        guard !otherUserId.isEmpty else { return }
        do {
            if blockedUsers.contains(otherUserId) {
                try await chatRepository.unblockUser(currentUserId: currentUserId, unblockedUserId: otherUserId)
            } else {
                try await chatRepository.blockUser(currentUserId: currentUserId, blockedUserId: otherUserId)
            }
            await loadBlockedUsers()
        } catch {
            print("Toggle block failed: \(error)")
        }
    }

    private func loadBlockedUsers() async {
        guard let currentUserId = authViewModel.currentUser?.id else { return }
        let users = (try? await chatRepository.fetchBlockedUsers(userId: currentUserId)) ?? []
        blockedUsers = Set(users)
    }

    private func postOrganizerUpdate() async {
        guard let chat = postUpdateChat, let eventId = chat.eventId else { return }
        let trimmedContent = updateContent.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedContent.isEmpty else { return }

        do {
            let trimmedTitle = updateTitle.trimmingCharacters(in: .whitespacesAndNewlines)
            try await chatRepository.createEventUpdate(
                eventId: eventId,
                actorUserId: currentUserId,
                title: trimmedTitle.isEmpty ? "Organizer Update" : trimmedTitle,
                content: trimmedContent
            )
            showPostUpdateSheet = false
            updateTitle = ""
            updateContent = ""
        } catch {
            print("Failed to post event update: \(error)")
        }
    }

    private func removeChatFromLocalBundle(chatId: String) {
        threadBundle = EngageThreadBundle(
            personalDirect: threadBundle.personalDirect.filter { $0.id != chatId },
            personalGroups: threadBundle.personalGroups.filter { $0.id != chatId },
            eventThreads: threadBundle.eventThreads.filter { $0.id != chatId }
        )
        organizerEventThreads = organizerEventThreads.filter { $0.id != chatId }
    }

    private func setUserChatState(chatId: String, mutate: (inout [String: Bool]) -> Void) {
        var boolState: [String: Bool] = [
            "isPinned": userChatState[chatId]?.isPinned ?? false,
            "isArchived": userChatState[chatId]?.isArchived ?? false,
            "isMarkedUnread": userChatState[chatId]?.isMarkedUnread ?? false,
            "isLocked": userChatState[chatId]?.isLocked ?? false
        ]
        mutate(&boolState)
        userChatState[chatId] = UserChatListState(
            isPinned: boolState["isPinned"] ?? false,
            isArchived: boolState["isArchived"] ?? false,
            isMarkedUnread: boolState["isMarkedUnread"] ?? false,
            isLocked: boolState["isLocked"] ?? false,
            isMuted: userChatState[chatId]?.isMuted ?? false,
            notificationsMode: userChatState[chatId]?.notificationsMode ?? .all
        )
    }

    private func filterBySelectedList(_ chats: [ChatModel]) -> [ChatModel] {
        guard let selectedListId,
              let list = chatLists.first(where: { $0.id == selectedListId }) else {
            return chats
        }
        let ids = Set(list.chatIds)
        return chats.filter { ids.contains($0.id) }
    }

    private func createListFromVisibleChats() async {
        guard let userId = authViewModel.currentUser?.id else { return }
        let visibleIds: [String] = selectedScope == .personal ? filteredPersonalChats.map(\.id) : filteredEventChats.map(\.id)
        guard !visibleIds.isEmpty else { return }
        do {
            _ = try await chatRepository.createChatList(
                userId: userId,
                name: "Organizer List \(chatLists.count + 1)",
                chatIds: visibleIds
            )
            chatLists = (try? await chatRepository.fetchChatLists(userId: userId)) ?? chatLists
        } catch {
            print("Failed creating chat list: \(error)")
        }
    }

    private func chatDetailView(chat: ChatModel) -> some View {
        if chat.type == "group" {
            return AnyView(
                ChatDetailScreenV2(
                    chatId: chat.id,
                    otherUserId: "",
                    otherUserName: chat.groupName ?? "Group Chat",
                    otherUserAvatarUrl: chat.groupImageURL
                )
            )
        }

        let otherUserId = chat.participantIds.first(where: { $0 != currentUserId }) ?? ""
        return AnyView(
            ChatDetailScreenV2(
                chatId: chat.id,
                otherUserId: otherUserId,
                otherUserName: chat.otherParticipantName(currentUserId: currentUserId),
                otherUserAvatarUrl: nil
            )
        )
    }
}

private struct OrganizerEventUpdatesManagerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var chatRepository: ChatRepository
    let eventId: String
    let actorUserId: String

    @State private var updates: [UpdateModel] = []
    @State private var isLoading = false
    @State private var editingUpdate: UpdateModel?
    @State private var draftTitle = ""
    @State private var draftContent = ""

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView("Loading updates...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if updates.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "megaphone")
                            .font(.system(size: 28))
                            .foregroundStyle(.secondary)
                        Text("No updates yet")
                            .font(ChatTheme.Typography.bodyStrong)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        ForEach(updates) { update in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(update.title)
                                    .font(ChatTheme.Typography.captionStrong)
                                Text(update.content)
                                    .font(ChatTheme.Typography.caption)
                                    .foregroundStyle(.secondary)
                                Text(update.timestamp.formatted(.dateTime.day().month(.abbreviated).hour().minute()))
                                    .font(ChatTheme.Typography.metadata)
                                    .foregroundStyle(.secondary)
                            }
                            .swipeActions {
                                Button("Edit") {
                                    editingUpdate = update
                                    draftTitle = update.title
                                    draftContent = update.content
                                }
                                .tint(.blue)

                                Button("Delete", role: .destructive) {
                                    Task {
                                        try? await chatRepository.deleteEventUpdate(
                                            updateId: update.id,
                                            actorUserId: actorUserId
                                        )
                                        await loadUpdates()
                                    }
                                }
                            }
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Manage Updates")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") { dismiss() }
                }
            }
            .sheet(item: $editingUpdate) { _ in
                NavigationStack {
                    Form {
                        Section("Title") {
                            TextField("Update title", text: $draftTitle)
                        }
                        Section("Content") {
                            TextField("Update content", text: $draftContent, axis: .vertical)
                                .lineLimit(4...8)
                        }
                    }
                    .navigationTitle("Edit Update")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Button("Cancel") { editingUpdate = nil }
                        }
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Save") {
                                Task { await saveEdit() }
                            }
                            .disabled(draftContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        }
                    }
                }
            }
            .task { await loadUpdates() }
        }
    }

    private func loadUpdates() async {
        isLoading = true
        defer { isLoading = false }
        updates = (try? await chatRepository.fetchEventUpdates(eventId: eventId)) ?? []
    }

    private func saveEdit() async {
        guard let editingUpdate else { return }
        let content = draftContent.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !content.isEmpty else { return }

        do {
            let title = draftTitle.trimmingCharacters(in: .whitespacesAndNewlines)
            try await chatRepository.updateEventUpdate(
                updateId: editingUpdate.id,
                actorUserId: actorUserId,
                title: title.isEmpty ? "Organizer Update" : title,
                content: content
            )
            self.editingUpdate = nil
            await loadUpdates()
        } catch {
            print("Failed to update event update: \(error)")
        }
    }
}
