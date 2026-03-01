import SwiftUI
import FirebaseFirestore
import FirebaseAuth
import LocalAuthentication

private enum EngageScope: String, CaseIterable {
    case personal = "Personal"
    case events = "Events"
}

private struct EngageRoute: Identifiable, Hashable {
    let id = UUID()
    let chatId: String
    let otherUserId: String
    let name: String
    let avatarUrl: String?
}

struct EngageView: View {
    @EnvironmentObject private var authViewModel: AuthViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @StateObject private var chatRepository = ChatRepository()
    @StateObject private var friendsViewModel = FriendsViewModel()

    @State private var threadBundle: EngageThreadBundle = .empty
    @State private var selectedScope: EngageScope = .personal
    @State private var showArchived = false
    @State private var searchText = ""

    @State private var showComposer = false
    @State private var activeRoute: EngageRoute?

    @State private var isLoading = true
    @State private var bootstrappedUserId: String?

    @State private var chatsListener: ListenerRegistration?
    @State private var userChatStateListener: ListenerRegistration?
    @State private var userChatState: [String: UserChatListState] = [:]
    @State private var blockedUsers: Set<String> = []

    @State private var presentedStoryGroup: UserStoryGroup?
    @State private var didPrimeStories = false
    @State private var unlockedChats: Set<String> = []

    @State private var showAlert = false
    @State private var alertMessage = ""
    @State private var inboxErrorMessage: String?
    @State private var unreadEventUpdateChatIds: Set<String> = []
    @State private var eventUpdatesTask: Task<Void, Never>?
    @State private var eventImageCacheByChatId: [String: String] = [:]
    @State private var realtimeUnreadByChatId: [String: Int] = [:]
    @State private var unreadCountsTask: Task<Void, Never>?
    @State private var chatSummaryByChatId: [String: ChatSummaryRealtimeState] = [:]
    @State private var summaryTask: Task<Void, Never>?

    private var currentUserId: String { authViewModel.currentUser?.id ?? Auth.auth().currentUser?.uid ?? "" }

    var body: some View {
        NavigationStack {
            ZStack {
                ChatTheme.Color.backgroundGradient.ignoresSafeArea()

                ThreadInboxScreen(phase: inboxPhase, onRetry: {
                    Task { await refreshThreads() }
                }) {
                    VStack(spacing: ChatTheme.Space.medium) {
                        titleBlock
                        scopeTabs
                        commandRow
                    }
                } rowContent: {
                    ForEach(visibleItems) { item in
                        ThreadRowCard(
                            item: item,
                            density: .comfortable,
                            statusPriority: [.unread, .muted, .locked, .pinned]
                        ) {
                            openChat(item.chat)
                        } onAvatarTap: {
                            openStoryGroup(for: item.chat)
                        }
                        .swipeActions(edge: .leading, allowsFullSwipe: false) {
                            Button {
                                Task { await togglePin(item.chat) }
                            } label: {
                                Label(item.state.isPinned ? "Unpin" : "Pin", systemImage: item.state.isPinned ? "pin.slash.fill" : "pin.fill")
                            }
                            .tint(.yellow)

                            Button {
                                Task { await toggleMarkedUnread(item.chat) }
                            } label: {
                                Label(item.state.isMarkedUnread ? "Read" : "Unread", systemImage: item.state.isMarkedUnread ? "envelope.open.fill" : "envelope.badge.fill")
                            }
                            .tint(.blue)
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button {
                                Task { await toggleArchive(item.chat) }
                            } label: {
                                Label(item.state.isArchived ? "Unarchive" : "Archive", systemImage: "archivebox.fill")
                            }
                            .tint(ChatTheme.Color.accent)
                        }
                        .contextMenu {
                            ForEach(rowActions(for: item.chat), id: \.id) { action in
                                Button(role: action.role) {
                                    Task { await perform(action: action.kind, for: item.chat) }
                                } label: {
                                    Label(action.title, systemImage: action.systemImage)
                                }
                            }
                        }
                        .transition(reduceMotion ? .identity : .opacity.combined(with: .move(edge: .bottom)))
                    }
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showComposer) {
                NewChatView(
                    friendsViewModel: friendsViewModel,
                    chatRepository: chatRepository,
                    onChatSelected: { chatId, friend in
                        activeRoute = EngageRoute(
                            chatId: chatId,
                            otherUserId: friend.friendId,
                            name: friend.friendName,
                            avatarUrl: friend.friendImageUrl
                        )
                    }
                )
            }
            .navigationDestination(item: $activeRoute) { route in
                ChatDetailScreenV2(
                    chatId: route.chatId,
                    otherUserId: route.otherUserId,
                    otherUserName: route.name,
                    otherUserAvatarUrl: route.avatarUrl
                )
            }
            .fullScreenCover(item: $presentedStoryGroup) { group in
                StoryGroupDetailView(group: group, viewModel: friendsViewModel)
            }
            .alert("Engage", isPresented: $showAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(alertMessage)
            }
            .task {
                await bootstrapIfNeeded()
            }
            .onAppear {
                guard !currentUserId.isEmpty else { return }
                if chatsListener == nil || userChatStateListener == nil {
                    startRealtimeListeners()
                }
                startRealtimeUnreadSignals()
                if eventUpdatesTask == nil {
                    startEventUpdateSignals(for: threadBundle.eventThreads)
                }
                friendsViewModel.startListening(userId: currentUserId)
            }
            .onChange(of: currentUserId) { _ in
                startRealtimeUnreadSignals()
                Task { await bootstrapIfNeeded() }
            }
            .onDisappear {
                // Keep realtime listeners alive while navigating in/out of chat detail
                // so inbox state updates are instant when returning.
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

            Spacer(minLength: 10)

            quickComposeAction
        }
    }

    private var quickComposeAction: some View {
        Button {
            showComposer = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "square.and.pencil")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 30, height: 30)
                    .background(ChatTheme.Color.accent)
                    .clipShape(Circle())

                Text("New Chat")
                    .font(ChatTheme.Typography.captionStrong)
                    .foregroundStyle(ChatTheme.Color.textPrimary)
                    .lineLimit(1)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(ChatTheme.Color.surface)
            .clipShape(Capsule())
            .overlay {
                Capsule()
                    .stroke(ChatTheme.Color.separator, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("New chat")
    }

    private var scopeTabs: some View {
        HStack(spacing: 10) {
            ForEach(EngageScope.allCases, id: \.self) { scope in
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

    private var commandRow: some View {
        ChatSearchSurface(searchText: $searchText)
    }

    private var personalChats: [ChatModel] {
        (threadBundle.personalDirect + threadBundle.personalGroups)
            .filter(shouldDisplayInInbox)
            .sorted(by: sortChats)
    }

    private var eventChats: [ChatModel] {
        threadBundle.eventThreads.sorted(by: sortChats)
    }

    private var visibleItems: [ThreadPresentationItem] {
        let baseChats = selectedScope == .personal ? personalChats : eventChats

        let archiveFiltered = baseChats.filter { chat in
            (userChatState[chat.id]?.isArchived ?? false) == showArchived
        }

        let finalChats: [ChatModel]
        if searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            finalChats = archiveFiltered
        } else {
            let q = searchText.lowercased()
            finalChats = archiveFiltered.filter { chat in
                let title = chat.type == "direct"
                    ? chat.otherParticipantName(currentUserId: currentUserId)
                    : (chat.groupName ?? "")
                return title.lowercased().contains(q)
                    || (chat.lastMessage ?? "").lowercased().contains(q)
            }
        }

        return finalChats.map { chat in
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
                state: userChatState[chat.id] ?? UserChatListState(isPinned: false, isArchived: false, isMarkedUnread: false, isLocked: false),
                currentUserId: currentUserId,
                storyRingState: directStoryRingState(for: chat),
                hasNewEventUpdate: unreadEventUpdateChatIds.contains(chat.id)
            )
        }
    }

    private var inboxPhase: ThreadInboxPhase {
        if isLoading {
            return .loading(message: "Syncing conversations")
        }
        if let inboxErrorMessage {
            return .error(title: "Unable to load chats", subtitle: inboxErrorMessage)
        }
        if visibleItems.isEmpty {
            return .empty(title: "No conversations", subtitle: "Start a new chat to connect with your community.")
        }
        return .content
    }

    private func sortChats(lhs: ChatModel, rhs: ChatModel) -> Bool {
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

    private func bootstrap() async {
        guard !currentUserId.isEmpty else {
            return
        }

        friendsViewModel.startListening(userId: currentUserId)

        await loadBlockedUsers()
        await refreshThreads()
        startRealtimeListeners()

        if !didPrimeStories {
            didPrimeStories = true
            friendsViewModel.loadViewedStories()
            await friendsViewModel.loadStories(currentUserId: currentUserId)
        }

        await MainActor.run { isLoading = false }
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
        await bootstrap()
    }

    private func refreshThreads() async {
        do {
            let bundle = try await chatRepository.fetchEngageThreads(userId: currentUserId)
            await MainActor.run {
                threadBundle = bundle
                cacheEventImages(bundle.eventThreads)
                inboxErrorMessage = nil
            }
            startEventUpdateSignals(for: bundle.eventThreads)
        } catch {
            await MainActor.run {
                inboxErrorMessage = "Check your internet connection and retry."
            }
            await showError("Failed to load chats. Please try again.")
        }
    }

    private func startRealtimeListeners() {
        chatsListener?.remove()
        userChatStateListener?.remove()

        chatsListener = chatRepository.observeChats(userId: currentUserId) { chats in
            Task { @MainActor in
                let direct = chats.filter { $0.type == "direct" }
                let groups = chats.filter { $0.type == "group" }
                let previouslyKnownEventIds = Set(self.threadBundle.eventThreads.map(\.id))
                let mergedEvents = groups.filter { chat in
                    if let eventId = chat.eventId, !eventId.isEmpty {
                        return true
                    }
                    return previouslyKnownEventIds.contains(chat.id)
                }.map { chat in
                    self.mergeEventImage(for: chat)
                }
                let mergedEventIds = Set(mergedEvents.map(\.id))
                let personalGroups = groups.filter { !mergedEventIds.contains($0.id) }

                self.threadBundle = EngageThreadBundle(
                    personalDirect: direct,
                    personalGroups: personalGroups,
                    eventThreads: mergedEvents
                )
                self.cacheEventImages(mergedEvents)
            }
        }

        userChatStateListener = chatRepository.observeUserChatListState(userId: currentUserId) { state in
            Task { @MainActor in
                userChatState = state
            }
        }
    }

    private func mergeEventImage(for chat: ChatModel) -> ChatModel {
        guard chat.type == "group" else { return chat }
        let current = (chat.groupImageURL ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !current.isEmpty {
            return chat
        }
        guard let cached = eventImageCacheByChatId[chat.id], !cached.isEmpty else {
            return chat
        }
        var merged = chat
        merged.groupImageURL = cached
        return merged
    }

    private func cacheEventImages(_ eventChats: [ChatModel]) {
        for chat in eventChats {
            let image = (chat.groupImageURL ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if !image.isEmpty {
                eventImageCacheByChatId[chat.id] = image
            }
        }
    }

    private func startEventUpdateSignals(for eventChats: [ChatModel]) {
        eventUpdatesTask?.cancel()
        let eventIdByChatId = eventChats.reduce(into: [String: String]()) { partial, chat in
            if let eventId = chat.eventId, !eventId.isEmpty {
                partial[chat.id] = eventId
            }
        }
        guard !eventIdByChatId.isEmpty else {
            unreadEventUpdateChatIds = []
            return
        }
        eventUpdatesTask = Task {
            for await unread in chatRepository.listenToEventUnreadByChatRTDB(eventIdByChatId: eventIdByChatId, userId: currentUserId) {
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

    private func openChat(_ chat: ChatModel) {
        Task {
            await MainActor.run {
                realtimeUnreadByChatId[chat.id] = 0
            }
            if let eventId = chat.eventId, !eventId.isEmpty {
                try? await chatRepository.markEventUpdatesRead(eventId: eventId, userId: currentUserId)
            }
            let isLocked = userChatState[chat.id]?.isLocked ?? false
            if isLocked && !unlockedChats.contains(chat.id) {
                let allowed = await authenticateUnlock()
                guard allowed else { return }
                await MainActor.run { unlockedChats.insert(chat.id) }
            }

            await MainActor.run {
                if chat.type == "direct" {
                    let otherId = chat.participantIds.first(where: { $0 != currentUserId }) ?? ""
                    let name = chat.otherParticipantName(currentUserId: currentUserId)
                    activeRoute = EngageRoute(chatId: chat.id, otherUserId: otherId, name: name, avatarUrl: nil)
                    return
                }

                activeRoute = EngageRoute(
                    chatId: chat.id,
                    otherUserId: "",
                    name: chat.groupName ?? "Group",
                    avatarUrl: chat.groupImageURL
                )
            }
        }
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

    private func openChatLegacy(_ chat: ChatModel) {
        if chat.type == "direct" {
            let otherId = chat.participantIds.first(where: { $0 != currentUserId }) ?? ""
            let name = chat.otherParticipantName(currentUserId: currentUserId)
            activeRoute = EngageRoute(chatId: chat.id, otherUserId: otherId, name: name, avatarUrl: nil)
            return
        }

        activeRoute = EngageRoute(
            chatId: chat.id,
            otherUserId: "",
            name: chat.groupName ?? "Group",
            avatarUrl: chat.groupImageURL
        )
    }

    private func rowActions(for chat: ChatModel) -> [ChatActionItem] {
        let state = userChatState[chat.id] ?? UserChatListState(isPinned: false, isArchived: false, isMarkedUnread: false, isLocked: false)
        let otherId = chat.participantIds.first(where: { $0 != currentUserId }) ?? ""
        let isBlocked = blockedUsers.contains(otherId)
        return ChatActionBuilderV2.directListActions(state: state, isBlocked: isBlocked)
    }

    private func perform(action: ChatActionKind, for chat: ChatModel) async {
        switch action {
        case .mute, .unmute:
            await toggleMute(chat)
        case .markRead, .markUnread:
            await toggleMarkedUnread(chat)
        case .lock, .unlock:
            await toggleLock(chat)
        case .pin, .unpin:
            await togglePin(chat)
        case .archive, .unarchive:
            await toggleArchive(chat)
        case .block, .unblock:
            await toggleBlock(chat)
        case .deleteChat:
            await delete(chat)
        default:
            break
        }
    }

    private func togglePin(_ chat: ChatModel) async {
        let state = userChatState[chat.id] ?? UserChatListState(isPinned: false, isArchived: false, isMarkedUnread: false, isLocked: false)
        let shouldPin = !state.isPinned

        if shouldPin {
            let pinnedCount = userChatState.values.filter(\.isPinned).count
            if pinnedCount >= 3 {
                await showError("You can pin up to 3 chats.")
                return
            }
        }

        setLocalChatState(chatId: chat.id, isPinned: shouldPin)
        do {
            try await chatRepository.updateChatListState(chatId: chat.id, userId: currentUserId, isPinned: shouldPin)
        } catch {
            setLocalChatState(chatId: chat.id, isPinned: state.isPinned)
            await showError("Unable to update pin state.")
        }
    }

    private func toggleArchive(_ chat: ChatModel) async {
        let state = userChatState[chat.id] ?? UserChatListState(isPinned: false, isArchived: false, isMarkedUnread: false, isLocked: false)
        let next = !state.isArchived
        setLocalChatState(chatId: chat.id, isArchived: next)
        do {
            try await chatRepository.updateChatListState(chatId: chat.id, userId: currentUserId, isArchived: next)
        } catch {
            setLocalChatState(chatId: chat.id, isArchived: state.isArchived)
            await showError("Unable to update archive state.")
        }
    }

    private func toggleMarkedUnread(_ chat: ChatModel) async {
        let state = userChatState[chat.id] ?? UserChatListState(isPinned: false, isArchived: false, isMarkedUnread: false, isLocked: false)
        let next = !state.isMarkedUnread
        setLocalChatState(chatId: chat.id, isMarkedUnread: next)
        do {
            try await chatRepository.updateChatListState(chatId: chat.id, userId: currentUserId, isMarkedUnread: next)
            if next {
                let count = max(realtimeUnreadByChatId[chat.id] ?? 0, 1)
                try? await chatRepository.setRealtimeUnreadCount(chatId: chat.id, userId: currentUserId, count: count)
            } else {
                try? await chatRepository.markChatAsRead(chatId: chat.id, userId: currentUserId)
            }
        } catch {
            setLocalChatState(chatId: chat.id, isMarkedUnread: state.isMarkedUnread)
            await showError("Unable to update read state.")
        }
    }

    private func toggleLock(_ chat: ChatModel) async {
        let state = userChatState[chat.id] ?? UserChatListState(isPinned: false, isArchived: false, isMarkedUnread: false, isLocked: false)
        let next = !state.isLocked
        setLocalChatState(chatId: chat.id, isLocked: next)
        do {
            try await chatRepository.updateChatListState(chatId: chat.id, userId: currentUserId, isLocked: next)
        } catch {
            setLocalChatState(chatId: chat.id, isLocked: state.isLocked)
            await showError("Unable to update lock state.")
        }
    }

    private func toggleMute(_ chat: ChatModel) async {
        do {
            let current = (try? await chatRepository.fetchChatPreferences(chatId: chat.id, userId: currentUserId).isMuted) ?? false
            let next = !current
            setLocalChatState(chatId: chat.id, isMuted: next)
            try await chatRepository.muteChat(chatId: chat.id, userId: currentUserId, isMuted: next)
        } catch {
            await showError("Unable to update mute state.")
        }
    }

    private func toggleBlock(_ chat: ChatModel) async {
        guard let otherId = chat.participantIds.first(where: { $0 != currentUserId }), !otherId.isEmpty else { return }
        do {
            if blockedUsers.contains(otherId) {
                try await chatRepository.unblockUser(currentUserId: currentUserId, unblockedUserId: otherId)
            } else {
                try await chatRepository.blockUser(currentUserId: currentUserId, blockedUserId: otherId)
            }
            await loadBlockedUsers()
        } catch {
            await showError("Unable to update block state.")
        }
    }

    private func delete(_ chat: ChatModel) async {
        removeChatLocally(chatId: chat.id)
        do {
            try await chatRepository.deleteChat(chatId: chat.id, userId: currentUserId)
        } catch {
            await refreshThreads()
            await showError("Unable to delete chat.")
        }
    }

    private func setLocalChatState(
        chatId: String,
        isPinned: Bool? = nil,
        isArchived: Bool? = nil,
        isMarkedUnread: Bool? = nil,
        isLocked: Bool? = nil,
        isMuted: Bool? = nil
    ) {
        let existing = userChatState[chatId] ?? UserChatListState()
        userChatState[chatId] = UserChatListState(
            isPinned: isPinned ?? existing.isPinned,
            isArchived: isArchived ?? existing.isArchived,
            isMarkedUnread: isMarkedUnread ?? existing.isMarkedUnread,
            isLocked: isLocked ?? existing.isLocked,
            isMuted: isMuted ?? existing.isMuted,
            notificationsMode: existing.notificationsMode
        )
    }

    private func removeChatLocally(chatId: String) {
        threadBundle = EngageThreadBundle(
            personalDirect: threadBundle.personalDirect.filter { $0.id != chatId },
            personalGroups: threadBundle.personalGroups.filter { $0.id != chatId },
            eventThreads: threadBundle.eventThreads.filter { $0.id != chatId }
        )
    }

    private func loadBlockedUsers() async {
        do {
            let ids = try await chatRepository.fetchBlockedUsers(userId: currentUserId)
            await MainActor.run { blockedUsers = Set(ids) }
        } catch {
            await MainActor.run { blockedUsers = [] }
        }
    }

    private func directStoryRingState(for chat: ChatModel) -> DirectStoryRingState {
        guard chat.type == "direct" else { return .none }
        let otherId = chat.participantIds.first(where: { $0 != currentUserId }) ?? ""
        guard !otherId.isEmpty,
              let group = friendsViewModel.groupedStories.first(where: { $0.userId == otherId }) else {
            return .none
        }

        return friendsViewModel.hasUnviewedStories(in: group) ? .unseen : .seen
    }

    private func openStoryGroup(for chat: ChatModel) {
        guard chat.type == "direct" else { return }
        let otherId = chat.participantIds.first(where: { $0 != currentUserId }) ?? ""
        guard let group = friendsViewModel.groupedStories.first(where: { $0.userId == otherId }) else { return }
        presentedStoryGroup = group
    }

    @MainActor
    private func showError(_ text: String) async {
        alertMessage = text
        showAlert = true
    }
}
