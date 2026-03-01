//
//  ChatDetailView.swift
//  ThriveUp
//
//  Created on 12/22/25.
//

import SwiftUI
import FirebaseFirestore
import PhotosUI

struct ChatDetailView: View {
    @StateObject private var viewModel: ChatViewModel
    @EnvironmentObject var authViewModel: AuthViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    
    // State properties
    @State private var isMediaMenuOpen = false
    @State private var showChatInfo = false
    @State private var displayName: String
    @State private var displayAvatarUrl: String?
    @State private var scrollProxy: ScrollViewProxy?
    @State private var pendingScrollMessageId: String?
    @State private var highlightedMessageId: String?
    @State private var showJumpToBottom = false
    @FocusState private var isInputFocused: Bool
    
    // Media State
    @StateObject private var audioRecorder = AudioRecorder()
    @State private var showCamera = false
    @State private var showAudioRecorder = false
    @State private var capturedImage: UIImage?
    
    // Media Picker
    @State private var selectedItem: PhotosPickerItem?
    @State private var eventTitle: String = ""
    @State private var eventLocation: String = ""
    @State private var eventOrganizerName: String = ""
    @State private var eventOrganizerId: String = ""
    @State private var eventUpdatedAt: Date?
    @State private var eventIdForContext: String = ""
    @State private var latestEventUpdateText: String = ""
    @State private var latestEventUpdateTimestamp: Date?
    @State private var showingEventDetails = false
    @State private var eventDetailsModel: EventModel?
    @State private var editingMessage: ChatMessage?
    @State private var editDraft = ""
    @State private var showPostEventUpdate = false
    @State private var updateDraftTitle = ""
    @State private var updateDraftContent = ""
    
    let chatId: String
    let otherUserId: String
    let otherUserName: String
    let otherUserAvatarUrl: String?
    
    init(chatId: String, otherUserId: String, otherUserName: String, otherUserAvatarUrl: String? = nil) {
        self.chatId = chatId
        self.otherUserId = otherUserId
        self.otherUserName = otherUserName
        self.otherUserAvatarUrl = otherUserAvatarUrl
        
        // Initialize display values
        _displayName = State(initialValue: otherUserName)
        _displayAvatarUrl = State(initialValue: otherUserAvatarUrl)
        
        // Initialize ViewModel
        _viewModel = StateObject(wrappedValue: ChatViewModel(
            chatId: chatId,
            currentUserId: "temp",
            otherUserId: otherUserId
        ))
    }

    private var canPostEventUpdate: Bool {
        guard viewModel.chat?.eventId != nil else { return false }
        let current = authViewModel.currentUser?.id ?? ""
        if current.isEmpty { return false }
        if let creator = viewModel.chat?.creatorId, creator == current { return true }
        return eventOrganizerId == current
    }

    private var isDirectChat: Bool {
        viewModel.chat?.type == "direct" || (!otherUserId.isEmpty && viewModel.chat?.type == nil)
    }

    private var directPresenceState: ChatPresenceState {
        if viewModel.otherUserTyping {
            return .typing
        }
        if viewModel.otherUserIsOnline {
            return .online
        }
        if let date = viewModel.otherUserLastActive {
            return .lastSeen(date)
        }
        return .hidden
    }

    private var directHeaderStatusText: String {
        switch directPresenceState {
        case .typing:
            return "Typing..."
        case .online:
            return "online"
        case .lastSeen(let date):
            let formatter = RelativeDateTimeFormatter()
            formatter.unitsStyle = .full
            return "last seen \(formatter.localizedString(for: date, relativeTo: Date()))"
        case .hidden:
            return ""
        }
    }

    private var directHeaderStatusColor: Color {
        switch directPresenceState {
        case .typing:
            return ChatTheme.Color.accent
        case .online:
            return ChatTheme.Color.stateSuccess
        case .lastSeen, .hidden:
            return ChatTheme.Color.directLastSeen
        }
    }

    private var editMessageBinding: Binding<Bool> {
        Binding(
            get: { editingMessage != nil },
            set: { show in
                if !show {
                    editingMessage = nil
                }
            }
        )
    }

    private var chatInfoDestinationView: some View {
        ChatInfoView(
            chat: chatInfoModel(),
            currentUserId: authViewModel.currentUser?.id ?? ""
        )
        .navigationBarBackButtonHidden(true)
    }

    @ViewBuilder
    private var eventDetailsSheetView: some View {
        if let eventDetailsModel {
            EventDetailView(event: eventDetailsModel)
        } else {
            NavigationStack {
                VStack(spacing: 12) {
                    ProgressView()
                    Text("Loading event details...")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private var postEventUpdateSheetView: some View {
        NavigationStack {
            Form {
                Section("Title (Optional)") {
                    TextField("Update title", text: $updateDraftTitle)
                        .font(.system(size: 16, weight: .regular))
                }
                Section("Update") {
                    TextField("Write organizer update...", text: $updateDraftContent, axis: .vertical)
                        .lineLimit(4...8)
                        .font(.system(size: 16, weight: .regular))
                }
            }
            .navigationTitle("Post Event Update")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        showPostEventUpdate = false
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Post") {
                        Task { await postEventUpdate() }
                    }
                    .disabled(updateDraftContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
    
    var body: some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: 0) {
                // MARK: iOS WhatsApp Navigation Header
                HStack(spacing: ChatTheme.Space.medium) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(ChatTheme.Color.accent)
                    }
                    
                    Button {
                        showChatInfo = true
                    } label: {
                        HStack(spacing: ChatTheme.Space.small) {
                            if let avatarUrl = displayAvatarUrl, let url = URL(string: avatarUrl) {
                                CachedAsyncImage(url: url) { image in
                                    image.resizable().aspectRatio(contentMode: .fill)
                                } placeholder: {
                                    Circle().fill(ChatTheme.Color.surface)
                                }
                                .frame(width: 36, height: 36)
                                .clipShape(Circle())
                            } else {
                                Circle()
                                    .fill(ChatTheme.Color.surface)
                                    .frame(width: 36, height: 36)
                                    .overlay(
                                        Text(displayName.prefix(1).uppercased())
                                            .font(.system(size: 14, weight: .semibold))
                                            .foregroundStyle(ChatTheme.Color.textSecondary)
                                    )
                            }
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text(displayName)
                                    .font(ChatTheme.Typography.directHeaderName)
                                    .foregroundStyle(ChatTheme.Color.textPrimary)
                                    .lineLimit(1)
                                
                                if isDirectChat {
                                    if !directHeaderStatusText.isEmpty {
                                        Text(directHeaderStatusText)
                                            .font(ChatTheme.Typography.directHeaderStatus)
                                            .foregroundStyle(directHeaderStatusColor)
                                            .lineLimit(1)
                                    }
                                } else {
                                    Text("\(viewModel.chat?.participantIds.count ?? 0) members")
                                        .font(ChatTheme.Typography.directHeaderStatus)
                                        .foregroundStyle(ChatTheme.Color.textSecondary)
                                        .lineLimit(1)
                                }
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    
                    Spacer()
                }
                .padding(.horizontal, ChatTheme.Space.large)
                .padding(.vertical, ChatTheme.Space.small)
                .background(ChatTheme.Color.headerMaterial)
                .shadow(color: .black.opacity(0.05), radius: 2, y: 1)
                .zIndex(10)

                if viewModel.chat?.eventId != nil {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            Image(systemName: "calendar")
                                .font(.system(size: 11, weight: .semibold))
                            Text(eventTitle.isEmpty ? "Event Chat" : eventTitle)
                                .font(ChatTheme.Typography.metadata)
                                .lineLimit(1)
                            Spacer()
                            if let date = latestEventUpdateTimestamp ?? eventUpdatedAt ?? viewModel.chat?.lastMessageTime {
                                Text("Updated \(date.formatted(.relative(presentation: .named)))")
                                    .font(ChatTheme.Typography.metadata)
                                    .foregroundStyle(.secondary)
                            }
                        }

                        if !latestEventUpdateText.isEmpty {
                            Text(latestEventUpdateText)
                                .font(ChatTheme.Typography.caption)
                                .lineLimit(2)
                                .foregroundStyle(ChatTheme.Color.textSecondary)
                        }

                        HStack(spacing: 8) {
                            Button {
                                Task { await openEventDetails() }
                            } label: {
                                Label("Event Details", systemImage: "info.circle")
                                    .font(ChatTheme.Typography.metadata)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(ChatTheme.Color.surface)
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)

                            if !eventLocation.isEmpty {
                                Button {
                                    openMap()
                                } label: {
                                    Label("Open Map", systemImage: "map")
                                        .font(ChatTheme.Typography.metadata)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(ChatTheme.Color.surface)
                                        .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                            }

                            if canPostEventUpdate {
                                Button {
                                    showPostEventUpdate = true
                                } label: {
                                    Label("Post Update", systemImage: "square.and.pencil")
                                        .font(ChatTheme.Typography.metadata)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(ChatTheme.Color.accent.opacity(0.15))
                                        .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                            }

                            Spacer(minLength: 0)
                        }
                    }
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(ChatTheme.Color.elevatedSurface.opacity(0.92))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .padding(.horizontal, 16)
                    .padding(.bottom, 4)
                }
                
                if !viewModel.threadCards.isEmpty || !viewModel.collabItems.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(viewModel.threadCards) { card in
                                threadCardView(card)
                            }
                            ForEach(viewModel.collabItems) { item in
                                collabItemView(item)
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                    .padding(.bottom, 4)
                }
                
                // MARK: iOS WhatsApp Pinned Message Banner
                if let pinnedMessage = viewModel.messages.last(where: { $0.reactions.values.contains("📌") }) {
                    Button {
                        pendingScrollMessageId = pinnedMessage.id
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "pin.fill")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(ChatTheme.Color.accent)
                                .rotationEffect(.degrees(45))
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Pinned Message")
                                    .font(ChatTheme.Typography.metadata.weight(.semibold))
                                    .foregroundStyle(ChatTheme.Color.textPrimary)
                                Text(pinnedMessage.content)
                                    .font(ChatTheme.Typography.rowSubtitle)
                                    .foregroundStyle(ChatTheme.Color.textSecondary)
                                    .lineLimit(1)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(ChatTheme.Color.textSecondary)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(ChatTheme.Color.elevatedSurface)
                        .overlay(
                            Rectangle()
                                .fill(ChatTheme.Color.separator)
                                .frame(height: 0.5),
                            alignment: .bottom
                        )
                    }
                    .buttonStyle(.plain)
                    .zIndex(9)
                }
                
                // Messages List
                messagesScrollView
                
                if viewModel.canSendMessage {
                    messageInputBar
                } else {
                    if viewModel.isBlockedDirectChat {
                        HStack(spacing: 10) {
                            Image(systemName: "hand.raised.fill")
                                .foregroundStyle(.secondary)
                            Text("You blocked this contact")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(.secondary)
                            Spacer()
                            Button("Unblock") {
                                Task { await viewModel.unblockDirectUser() }
                            }
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(ChatTheme.Color.accent)
                        }
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(.ultraThinMaterial)
                        .clipShape(Capsule())
                        .padding()
                    } else {
                        HStack {
                            Image(systemName: "lock.fill")
                                .foregroundStyle(.secondary)
                            Text("Only the organizer can send messages here")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(.secondary)
                        }
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(.ultraThinMaterial)
                        .clipShape(Capsule())
                        .padding()
                    }
                }
            }
            .background {
                ZStack {
                    ChatTheme.Color.background.ignoresSafeArea()
                    Image("messagebg")
                        .resizable()
                        .scaledToFill()
                        .ignoresSafeArea()
                        .opacity(0.12)
                }
            }
            // Hide Tab Bar for Full Screen
            .toolbar(.hidden, for: .tabBar)
            
            // Media Drawer Overlay
            if isMediaMenuOpen {
                Color.black.opacity(0.4) // Dark dim
                    .onTapGesture {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            isMediaMenuOpen = false
                        }
                    }
                    .ignoresSafeArea()
                
                VStack {
                    Spacer()
                    HStack {
                        mediaDrawer
                        Spacer()
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 90)
                }
                .transition(.scale(scale: 0.9, anchor: .bottomLeading).combined(with: .opacity))
                .zIndex(20)
            }
            
            // Audio Recorder Overlay
            if showAudioRecorder {
                Color.black.opacity(0.4)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation { showAudioRecorder = false }
                    }
                    .zIndex(199)
                
                VoiceRecordView(
                    audioRecorder: audioRecorder,
                    onSend: { url in
                        Task {
                            await viewModel.sendAudio(url: url)
                            withAnimation { showAudioRecorder = false }
                        }
                    },
                    onCancel: {
                        audioRecorder.cancelRecording()
                        withAnimation { showAudioRecorder = false }
                    }
                )
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .zIndex(200) // Above everything
            }
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker(selectedImage: $capturedImage)
                .ignoresSafeArea()
        }
        .onChange(of: capturedImage) { image in
            if let image = image, let data = image.jpegData(compressionQuality: 0.7) {
                Task {
                    await viewModel.sendImage(data: data)
                    capturedImage = nil
                }
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            setupViewModel()
            loadOtherUserInfo()
            Task { await loadEventContext() }
            viewModel.startListening()
            
            // Hide global tab overlay
            AppState.shared.setTabOverlayHidden(true, source: "chat_detail_legacy")
        }
        .onDisappear {
            viewModel.stopListening()
            AppState.shared.setTabOverlayHidden(false, source: "chat_detail_legacy")
        }
        .onChange(of: selectedItem) { newItem in
            handleMediaSelection(newItem)
        }
        .onChange(of: viewModel.chat?.eventId) { _ in
            Task { await loadEventContext() }
        }
        .navigationDestination(isPresented: $showChatInfo) {
            chatInfoDestinationView
        }
        .sheet(isPresented: $showingEventDetails) {
            eventDetailsSheetView
        }
        .alert("Edit Message", isPresented: editMessageBinding) {
            TextField("Message", text: $editDraft)
            Button("Cancel", role: .cancel) {
                editingMessage = nil
            }
            Button("Save") {
                if let editingMessage {
                    Task { await viewModel.editMessage(editingMessage, newContent: editDraft) }
                }
                self.editingMessage = nil
            }
        } message: {
            Text("Update your message")
        }
        .sheet(isPresented: $showPostEventUpdate) {
            postEventUpdateSheetView
        }
    }
    
    // MARK: - Messages Scroll View
    
    private var messagesScrollView: some View {
        ScrollViewReader { proxy in
            ZStack {
                if highlightedMessageId != nil {
                    Color.black.opacity(0.08)
                        .ignoresSafeArea()
                        .allowsHitTesting(false)
                        .transition(.opacity)
                }

                ScrollView {
                    LazyVStack(spacing: 2) {
                        // Load more button
                        if viewModel.messages.count > 20 {
                            Button("Load More") {
                                Task { await viewModel.loadMoreMessages() }
                            }
                            .font(.caption)
                            .padding()
                        }
                        
                        ForEach(Array(viewModel.messages.enumerated()), id: \.element.id) { index, message in
                            messageRow(at: index, message: message)
                        }

                        if viewModel.otherUserTyping {
                            TypingIndicatorBubble(userName: displayName.components(separatedBy: " ").first ?? displayName)
                        }
                        
                        Color.clear.frame(height: 20)
                    }
                    .padding(.vertical, 20)
                    .animation(.spring(response: 0.4, dampingFraction: 0.7), value: viewModel.messages.count)
                }
                .simultaneousGesture(
                    DragGesture(minimumDistance: 8)
                        .onChanged { _ in
                            if viewModel.messages.count > 8 {
                                showJumpToBottom = true
                            }
                        }
                )

                if showJumpToBottom && !viewModel.messages.isEmpty {
                    VStack {
                        Spacer()
                        HStack {
                            Spacer()
                            Button {
                                scrollToBottom()
                                withAnimation(.easeOut(duration: ChatTheme.Motion.fabFade)) {
                                    showJumpToBottom = false
                                }
                            } label: {
                                ZStack(alignment: .topTrailing) {
                                    Image(systemName: "chevron.down")
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundStyle(.white)
                                        .frame(width: 40, height: 40)
                                        .background(ChatTheme.Color.fabBackground)
                                        .clipShape(Circle())
                                        .shadow(color: .black.opacity(0.25), radius: 3, x: 0, y: 2)

                                    if unreadBelowCount > 0 {
                                        Text("\(unreadBelowCount)")
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundStyle(.white)
                                            .padding(.horizontal, 5)
                                            .frame(height: 16)
                                            .background(Color.red)
                                            .clipShape(Capsule())
                                            .offset(x: 6, y: -6)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                            .padding(.trailing, 16)
                            .padding(.bottom, 12)
                        }
                    }
                    .transition(.opacity)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .onAppear {
                scrollProxy = proxy
                scrollToBottom()
            }
            .onChange(of: viewModel.messages.count) { _ in scrollToBottom() }
            .onChange(of: isInputFocused) { focused in
                if focused { scrollToBottom() }
            }
            .onChange(of: pendingScrollMessageId) { messageId in
                guard let messageId else { return }
                withAnimation {
                    proxy.scrollTo(messageId, anchor: .center)
                }
                highlightedMessageId = messageId
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
                    withAnimation {
                        highlightedMessageId = nil
                    }
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.24) {
                    pendingScrollMessageId = nil
                }
            }
        }
    }

    @ViewBuilder
    private func messageRow(at index: Int, message: ChatMessage) -> some View {
        if shouldShowDateHeader(at: index) {
            dateSeparator(for: message.timestamp)
        }
        
        let repliedMessage = referencedMessage(for: message)
        let isCurrentUserMessage = message.senderId == authViewModel.currentUser?.id
        
        let role: String? = nil
        
        let senderName: String? = {
            guard viewModel.chat?.type == "group", !isCurrentUserMessage else { return nil }
            return message.senderName
        }()
        
        let avatarUrl = message.senderImageURL ?? displayAvatarUrl
        let isHighlighted = highlightedMessageId == message.id
        let canDeleteMsg = viewModel.isOrganizer
        let replyName = repliedMessage?.senderName ?? message.replyToSenderName
        let replyPreview = repliedMessage.map(replyPreviewText(for:)) ?? message.replyToContent ?? "Original message unavailable"
        let bubblePos = bubblePosition(at: index)
        let canDelEveryone = isCurrentUserMessage || viewModel.isOrganizer

        MessageBubbleView(
            message: message,
            isCurrentUser: isCurrentUserMessage,
            senderAvatarUrl: avatarUrl,
            senderDisplayName: senderName,
            senderRole: role,
            isHighlighted: isHighlighted,
            canDelete: canDeleteMsg, 
            onDelete: { Task { await viewModel.deleteMessage(message) } },
            replySenderName: replyName,
            replyPreviewText: replyPreview,
            onTapReplyPreview: {
                guard let targetId = message.replyToMessageId else { return }
                pendingScrollMessageId = targetId
            },
            onReply: { viewModel.reply(to: message) },
            onReact: { emoji in
                Task { await viewModel.react(to: message, emoji: emoji) }
            },
            onDeleteForMe: {
                Task { await viewModel.deleteMessageForMe(message) }
            },
            onDeleteForEveryone: {
                Task { await viewModel.deleteMessageForEveryone(message) }
            },
            onEdit: {
                editingMessage = message
                editDraft = message.content
            },
            bubblePosition: bubblePos,
            canDeleteForEveryone: canDelEveryone
        )
        .id(message.id)
        .transition(.asymmetric(
            insertion: .push(from: .bottom).combined(with: .opacity),
            removal: .scale.combined(with: .opacity)
        ))
    }

    private var unreadBelowCount: Int {
        let currentUserId = authViewModel.currentUser?.id ?? ""
        return viewModel.messages.filter { !$0.isRead && $0.senderId != currentUserId }.count
    }

    private func bubblePosition(at index: Int) -> BubblePositionInRun {
        guard viewModel.messages.indices.contains(index) else { return .single }
        let current = viewModel.messages[index]
        let hasPreviousInRun = index > 0 && isSameRun(viewModel.messages[index - 1], current)
        let hasNextInRun = index < (viewModel.messages.count - 1) && isSameRun(current, viewModel.messages[index + 1])

        switch (hasPreviousInRun, hasNextInRun) {
        case (false, false):
            return .single
        case (false, true):
            return .leading
        case (true, true):
            return .middle
        case (true, false):
            return .trailing
        }
    }

    private func isSameRun(_ lhs: ChatMessage, _ rhs: ChatMessage) -> Bool {
        guard lhs.senderId == rhs.senderId else { return false }
        let timeGap = abs(lhs.timestamp.timeIntervalSince(rhs.timestamp))
        return timeGap < 300
    }

    private func shouldShowDateHeader(at index: Int) -> Bool {
        guard viewModel.messages.indices.contains(index) else { return false }
        if index == 0 { return true }
        let calendar = Calendar.current
        let current = viewModel.messages[index].timestamp
        let previous = viewModel.messages[index - 1].timestamp
        return !calendar.isDate(current, inSameDayAs: previous)
    }

    private func dateSeparator(for date: Date) -> some View {
        Text(date.formatted(.dateTime.month(.wide).day()))
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(.ultraThinMaterial)
            .clipShape(Capsule())
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
    }
    
    // MARK: - iOS Liquid Glass Input Bar
    private var messageInputBar: some View {
        VStack(spacing: ChatTheme.Space.small) {
            if let replying = viewModel.replyingToMessage {
                HStack {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(ChatTheme.Color.accent)
                        .frame(width: 4)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text(replying.senderName.isEmpty ? "Message" : replying.senderName)
                            .font(ChatTheme.Typography.groupRowName)
                            .foregroundStyle(ChatTheme.Color.accent)
                        Text(replying.content)
                            .font(ChatTheme.Typography.replyRef)
                            .foregroundStyle(ChatTheme.Color.textSecondary)
                            .lineLimit(1)
                    }
                    Spacer()
                    Button {
                        viewModel.clearReply()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(ChatTheme.Color.surface.opacity(0.8))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .padding(.horizontal, 12)
            }

            HStack(alignment: .bottom, spacing: ChatTheme.Space.small) {
                Button {
                    isInputFocused = false
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        isMediaMenuOpen.toggle()
                    }
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 22, weight: .regular))
                        .foregroundStyle(isMediaMenuOpen ? ChatTheme.Color.surface : ChatTheme.Color.accent)
                        .frame(width: 32, height: 32)
                        .background(isMediaMenuOpen ? ChatTheme.Color.accent : Color.clear)
                        .clipShape(Circle())
                        .rotationEffect(.degrees(isMediaMenuOpen ? 45 : 0))
                }

                HStack(alignment: .bottom, spacing: ChatTheme.Space.small) {
                    TextField("Message", text: $viewModel.currentMessage, axis: .vertical)
                        .font(.system(size: 17, weight: .regular))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .focused($isInputFocused)
                        .onChange(of: viewModel.currentMessage) { _ in
                            viewModel.updateTypingIndicator()
                        }
                    
                    if viewModel.currentMessage.isEmpty {
                        Button {
                            // Camera action inline placeholder
                        } label: {
                            Image(systemName: "camera")
                                .font(.system(size: 20, weight: .regular))
                                .foregroundStyle(ChatTheme.Color.accent)
                                .padding(.trailing, 10)
                                .padding(.bottom, 6)
                        }
                    }
                }
                .background(ChatTheme.Color.surface)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(ChatTheme.Color.separator, lineWidth: 0.5)
                )

                ZStack {
                    if !viewModel.currentMessage.isEmpty {
                        Button {
                            Task {
                                let impact = UIImpactFeedbackGenerator(style: .light)
                                impact.impactOccurred()
                                await viewModel.sendMessage()
                                scrollToBottom()
                            }
                        } label: {
                            Image(systemName: "paperplane.fill")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(ChatTheme.Color.surface)
                                .frame(width: 34, height: 34)
                                .background(ChatTheme.Color.accent)
                                .clipShape(Circle())
                        }
                        .transition(.scale.combined(with: .opacity))
                    } else {
                        Button {
                            // Voice note primary action
                        } label: {
                            Image(systemName: "mic")
                                .font(.system(size: 22, weight: .regular))
                                .foregroundStyle(ChatTheme.Color.accent)
                                .frame(width: 34, height: 34)
                                .background(Color.clear)
                        }
                        .transition(.scale.combined(with: .opacity))
                    }
                }
                .animation(.spring(response: ChatTheme.Motion.sendButtonSwap, dampingFraction: 0.7), value: viewModel.currentMessage.isEmpty)
            }
            .padding(.horizontal, ChatTheme.Space.medium)
        }
        .padding(.vertical, ChatTheme.Space.small)
        .background(.ultraThinMaterial)
        .background(ChatTheme.Color.background.opacity(0.5)) // Ensures a solid tint behind the blur
    }
    
    // MARK: - Media Drawer
    
    private var mediaDrawer: some View {
        VStack(alignment: .leading, spacing: 12) {
            PhotosPicker(selection: $selectedItem, matching: .any(of: [.images, .videos])) {
                HStack(spacing: 12) {
                    Image(systemName: "photo")
                        .font(.system(size: 15, weight: .semibold))
                        .frame(width: 30, height: 30)
                        .background(ChatTheme.Color.surface)
                        .clipShape(Circle())
                    Text("Photos")
                        .font(.system(size: 15, weight: .medium))
                }
            }
            .buttonStyle(.plain)
            
            Button {
                Task {
                    await MainActor.run {
                        withAnimation { isMediaMenuOpen = false }
                    }
                    
                    if await audioRecorder.checkPermissions() {
                        try? await Task.sleep(nanoseconds: 200_000_000)
                        await MainActor.run {
                            withAnimation { showAudioRecorder = true }
                            audioRecorder.startRecording()
                        }
                    }
                }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "waveform")
                        .font(.system(size: 15, weight: .semibold))
                        .frame(width: 30, height: 30)
                        .background(ChatTheme.Color.surface)
                        .clipShape(Circle())
                    Text("Audio")
                        .font(.system(size: 15, weight: .medium))
                }
            }
            .buttonStyle(.plain)
            
            Button {
                Task {
                    await MainActor.run {
                        withAnimation { isMediaMenuOpen = false }
                        
                        if UIImagePickerController.isSourceTypeAvailable(.camera) {
                            showCamera = true
                        }
                    }
                }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "camera")
                        .font(.system(size: 15, weight: .semibold))
                        .frame(width: 30, height: 30)
                        .background(ChatTheme.Color.surface)
                        .clipShape(Circle())
                    Text("Camera")
                        .font(.system(size: 15, weight: .medium))
                }
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(ChatTheme.Color.elevatedSurface)
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(ChatTheme.Color.separator, lineWidth: 1)
                )
        )
        .frame(width: 180)
    }

    // MARK: - Helper Methods
    
    private func handleMediaSelection(_ item: PhotosPickerItem?) {
        guard let item = item else { return }
        
        Task {
            // Close menu
            await MainActor.run { 
                withAnimation { isMediaMenuOpen = false }
            }
            
            // Determines type
            if let data = try? await item.loadTransferable(type: Data.self) {
                 // Check if video or image? 
                 // Simple check: mapped to image for now, rigorous check needs content type
                 // For now assuming image if picking from photos
                 await viewModel.sendImage(data: data)
                 scrollToBottom()
                 selectedItem = nil
            }
        }
    }
    
    private func setupViewModel() {
        if let currentUserId = authViewModel.currentUser?.id, !currentUserId.isEmpty {
            viewModel.currentUserId = currentUserId
        }
    }

    private func referencedMessage(for message: ChatMessage) -> ChatMessage? {
        guard let replyId = message.replyToMessageId else { return nil }
        return viewModel.messages.first(where: { $0.id == replyId })
    }

    private func replyPreviewText(for message: ChatMessage?) -> String {
        guard let message else { return "Original message unavailable" }
        if message.deletedForEveryone {
            return "This message was deleted"
        }
        switch message.type {
        case .text:
            return message.content.isEmpty ? "Message" : message.content
        case .image:
            return "Photo"
        case .video:
            return "Video"
        case .file:
            return "Document"
        case .audio:
            return "Audio message"
        }
    }

    private func chatInfoModel() -> ChatModel {
        if let liveChat = viewModel.chat {
            return liveChat
        }

        return ChatModel(
            id: chatId,
            participantIds: [authViewModel.currentUser?.id ?? "", otherUserId].filter { !$0.isEmpty },
            participantNames: [],
            lastMessage: "",
            lastMessageTime: Date(),
            unreadCount: 0,
            type: otherUserId.isEmpty ? "group" : "direct",
            groupName: otherUserId.isEmpty ? otherUserName : nil,
            groupImageURL: otherUserAvatarUrl
        )
    }
    
    private func threadCardView(_ card: ThreadCard) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(card.title)
                .font(ChatTheme.Typography.captionStrong)
                .lineLimit(1)
            if let subtitle = card.subtitle, !subtitle.isEmpty {
                Text(subtitle)
                    .font(ChatTheme.Typography.metadata)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(10)
        .frame(width: 170, alignment: .leading)
        .background(ChatTheme.Color.elevatedSurface.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
    
    private func collabItemView(_ item: CollabItem) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(item.type.uppercased())
                .font(ChatTheme.Typography.metadata)
                .foregroundStyle(ChatTheme.Color.accent)
            Text(item.title)
                .font(ChatTheme.Typography.captionStrong)
                .lineLimit(2)
            Text(item.status.capitalized)
                .font(ChatTheme.Typography.metadata)
                .foregroundStyle(.secondary)
        }
        .padding(10)
        .frame(width: 170, alignment: .leading)
        .background(ChatTheme.Color.elevatedSurface.opacity(0.94))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
    
    private func loadOtherUserInfo() {
        // If we have both name and avatar, we can skip fetching
        if otherUserName != "Unknown" && !otherUserName.isEmpty && otherUserName != "Loading..." && displayAvatarUrl != nil { return }
        
        if otherUserId.isEmpty { return } // Guard for group chats
        
        Task {
            if let doc = try? await Firestore.firestore().collection("users").document(otherUserId).getDocument(),
               let data = doc.data() {
                await MainActor.run {
                    displayName = data["name"] as? String ?? "Unknown User"
                    displayAvatarUrl = data["profileImageURL"] as? String
                }
            }
        }
    }

    private func loadEventContext() async {
        guard let eventId = viewModel.chat?.eventId else { return }
        do {
            let doc = try await Firestore.firestore().collection("events").document(eventId).getDocument()
            let data = doc.data() ?? [:]
            await MainActor.run {
                eventTitle = (data["title"] as? String) ?? "Event Chat"
                eventLocation = (data["locationDetails"] as? String)
                    ?? (data["location"] as? String)
                    ?? (data["venue"] as? String)
                    ?? ""
                eventOrganizerName = (data["organizerName"] as? String) ?? "Organizer"
                eventOrganizerId = (data["organizerUid"] as? String) ?? (data["userId"] as? String) ?? ""
                eventUpdatedAt = (data["updatedAt"] as? Timestamp)?.dateValue()
                    ?? (data["createdAt"] as? Timestamp)?.dateValue()
                eventIdForContext = eventId
                if (displayAvatarUrl ?? "").isEmpty {
                    displayAvatarUrl = (data["thumbnailURL"] as? String)
                        ?? (data["imageURL"] as? String)
                        ?? (data["eventImageURL"] as? String)
                        ?? (data["imageName"] as? String)
                }
            }
            let latest = await ChatRepository().fetchLatestEventUpdate(eventId: eventId)
            await MainActor.run {
                if let latest {
                    latestEventUpdateText = latest.content.isEmpty ? latest.title : latest.content
                    latestEventUpdateTimestamp = latest.timestamp
                } else {
                    latestEventUpdateText = (data["description"] as? String) ?? ""
                    latestEventUpdateTimestamp = eventUpdatedAt
                }
            }
        } catch {
            print("Failed to load event context: \(error)")
        }
    }

    private func openMap() {
        guard !eventLocation.isEmpty else { return }
        let query = eventLocation.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        if let url = URL(string: "http://maps.apple.com/?q=\(query)") {
            openURL(url)
        }
    }

    private func openEventDetails() async {
        guard !eventIdForContext.isEmpty else { return }
        let repository = EventRepository()
        if let event = try? await repository.fetchEvent(eventId: eventIdForContext) {
            await MainActor.run {
                eventDetailsModel = event
                showingEventDetails = true
            }
        }
    }

    private func postEventUpdate() async {
        guard !eventIdForContext.isEmpty else { return }
        let content = updateDraftContent.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !content.isEmpty else { return }
        let title = updateDraftTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let repository = SocialRepository()
        let payload = UpdateModel(
            id: UUID().uuidString,
            eventId: eventIdForContext,
            title: title.isEmpty ? "Organizer Update" : title,
            content: content,
            imageURL: nil,
            timestamp: Date(),
            category: "chat"
        )
        do {
            _ = try await repository.createUpdate(payload)
            await MainActor.run {
                latestEventUpdateText = content
                latestEventUpdateTimestamp = Date()
                updateDraftTitle = ""
                updateDraftContent = ""
                showPostEventUpdate = false
            }
        } catch {
            print("Failed posting event update: \(error)")
        }
    }
    
    private func scrollToBottom() {
        guard let lastMessage = viewModel.messages.last else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            withAnimation {
                scrollProxy?.scrollTo(lastMessage.id, anchor: .bottom)
            }
            showJumpToBottom = false
        }
    }
}

// MARK: - Basic User Profile View

struct BasicUserProfileView: View {
    let userId: String
    let userName: String
    let userImageUrl: String?

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var authViewModel: AuthViewModel
    @State private var userDetails: UserModel?
    @State private var isLoading = true
    @State private var mutualEventSummary: String?
    @State private var showBlockConfirmation = false
    @State private var showReportConfirmation = false

    private let repository = ChatRepository()

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .semibold))
                        .frame(width: 32, height: 32)
                        .background(ChatTheme.Color.surface)
                        .clipShape(Circle())
                }
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 8)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    profileIdentityCard

                    if let summary = mutualEventSummary, !summary.isEmpty {
                        infoCard(title: "Community Context") {
                            Text(summary)
                                .font(.system(size: 15, weight: .regular))
                                .foregroundStyle(.secondary)
                        }
                    }

                    if let bio = userDetails?.bio, !bio.isEmpty {
                        infoCard(title: "Bio") {
                            Text(bio)
                                .font(.system(size: 15, weight: .regular))
                                .foregroundStyle(.secondary)
                        }
                    }

                    if let user = userDetails {
                        if let college = user.college, !college.isEmpty {
                            infoCard(title: "Education") {
                                Text(college)
                                    .font(.system(size: 16, weight: .semibold))
                                if let course = user.course, !course.isEmpty {
                                    Text(course)
                                        .font(.system(size: 14, weight: .regular))
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }

                        if !user.interests.isEmpty {
                            BentoFlowCardCompact(title: "Interests", items: user.interests, color: .gray)
                        }

                        if !user.techStack.isEmpty {
                            BentoFlowCardCompact(title: "Tech Stack", items: user.techStack, color: .gray)
                        }

                        if let github = user.githubUrl, !github.isEmpty, let url = URL(string: github) {
                            socialLinkRow(title: "GitHub Profile", url: url)
                        }

                        if let linkedin = user.linkedinUrl, !linkedin.isEmpty, let url = URL(string: linkedin) {
                            socialLinkRow(title: "LinkedIn Profile", url: url)
                        }
                    } else if isLoading {
                        ProgressView("Loading profile...")
                            .padding(.top, 20)
                    }

                    safetySection
                    Color.clear.frame(height: 24)
                }
                .padding(.horizontal, 16)
            }
        }
        .background(ChatTheme.Color.background.ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .task {
            await loadUserDetails()
            await loadMutualEventContext()
        }
        .alert("Block User?", isPresented: $showBlockConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Block", role: .destructive) {
                Task { await blockUser() }
            }
        } message: {
            Text("This user will no longer be able to message you.")
        }
        .alert("Report User?", isPresented: $showReportConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Report", role: .destructive) {
                Task { await reportUser() }
            }
        } message: {
            Text("A moderation report will be submitted to ThriveUp.")
        }
    }

    private var profileIdentityCard: some View {
        VStack(spacing: 12) {
            Group {
                if let imageUrl = userImageUrl, let url = URL(string: imageUrl) {
                    CachedAsyncImage(url: url) { image in
                        image.resizable().aspectRatio(contentMode: .fill)
                    } placeholder: {
                        Circle().fill(ChatTheme.Color.surface)
                    }
                } else {
                    Circle()
                        .fill(ChatTheme.Color.surface)
                        .overlay(
                            Text(userName.prefix(1).uppercased())
                                .font(.system(size: 30, weight: .semibold))
                                .foregroundStyle(.secondary)
                        )
                }
            }
            .frame(width: 92, height: 92)
            .clipShape(Circle())

            Text(userName)
                .font(.system(size: 24, weight: .semibold))
                .multilineTextAlignment(.center)

            if let headline = userDetails?.description, !headline.isEmpty {
                Text(headline)
                    .font(.system(size: 14, weight: .regular))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(18)
        .background(ChatTheme.Color.elevatedSurface)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(ChatTheme.Color.separator, lineWidth: 1)
        )
    }

    private var safetySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Safety")
                .font(.system(size: 15, weight: .semibold))

            Button {
                showReportConfirmation = true
            } label: {
                HStack {
                    Image(systemName: "flag")
                    Text("Report User")
                    Spacer()
                }
                .font(.system(size: 15, weight: .regular))
                .foregroundStyle(.primary)
                .padding(.vertical, 12)
                .padding(.horizontal, 12)
                .background(ChatTheme.Color.elevatedSurface)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)

            Button {
                showBlockConfirmation = true
            } label: {
                Text("Block User")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.red.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }

    private func infoCard<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.secondary)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(ChatTheme.Color.elevatedSurface)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func socialLinkRow(title: String, url: URL) -> some View {
        Link(destination: url) {
            HStack {
                Image(systemName: "link")
                    .foregroundStyle(.secondary)
                Text(title)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.primary)
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
            .padding(14)
            .background(ChatTheme.Color.elevatedSurface)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    private func loadUserDetails() async {
        do {
            let db = Firestore.firestore()
            let doc = try await db.collection("users").document(userId).getDocument()

            if doc.data() != nil {
                await MainActor.run {
                    userDetails = UserModel.fromFirestore(doc)
                    isLoading = false
                }
            }
        } catch {
            print("Error loading user details: \(error)")
            isLoading = false
        }
    }

    private func loadMutualEventContext() async {
        guard let currentUserId = authViewModel.currentUser?.id, !currentUserId.isEmpty else { return }
        let db = Firestore.firestore()

        do {
            async let mine = db.collection("registrations")
                .whereField("uid", isEqualTo: currentUserId)
                .getDocuments()
            async let theirs = db.collection("registrations")
                .whereField("uid", isEqualTo: userId)
                .getDocuments()

            let mySnapshot = try await mine
            let theirSnapshot = try await theirs
            let myDocs = mySnapshot.documents
            let theirDocs = theirSnapshot.documents

            let myEventIds = Set(myDocs.compactMap { $0.data()["eventId"] as? String })
            let theirEventIds = Set(theirDocs.compactMap { $0.data()["eventId"] as? String })
            let overlap = myEventIds.intersection(theirEventIds)

            if overlap.isEmpty {
                mutualEventSummary = "No mutual registered events yet."
            } else if let firstEventId = overlap.first,
                      let eventDoc = try? await db.collection("events").document(firstEventId).getDocument(),
                      let eventTitle = eventDoc.data()?["title"] as? String {
                mutualEventSummary = overlap.count == 1
                    ? "You both are registered for \(eventTitle)."
                    : "You both are registered for \(overlap.count) events, including \(eventTitle)."
            } else {
                mutualEventSummary = "You both are registered for \(overlap.count) events."
            }
        } catch {
            mutualEventSummary = nil
        }
    }

    private func blockUser() async {
        guard let currentUserId = authViewModel.currentUser?.id else { return }
        do {
            try await repository.blockUser(currentUserId: currentUserId, blockedUserId: userId)
            dismiss()
        } catch {
            print("Failed to block user: \(error)")
        }
    }

    private func reportUser() async {
        guard let currentUserId = authViewModel.currentUser?.id else { return }
        do {
            try await repository.reportThread(
                currentUserId: currentUserId,
                chatId: "user:\(userId)",
                reason: "profile_report"
            )
        } catch {
            print("Failed to report user: \(error)")
        }
    }
}

// MARK: - Bento Flow Card Compact

struct BentoFlowCardCompact: View {
    let title: String
    let items: [String]
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.secondary)
            
            FlowLayout(spacing: 8) {
                ForEach(items, id: \.self) { item in
                    Text(item)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.primary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color(uiColor: .systemGray6))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
        }
        .padding(14)
        .background(ChatTheme.Color.elevatedSurface)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

// MARK: - Info Card (Removed since replaced by inline design)

// MARK: - Preview

#Preview {
    NavigationView {
        ChatDetailView(
            chatId: "chat1",
            otherUserId: "user2",
            otherUserName: "John Doe"
        )
        .environmentObject(AuthViewModel())
    }
}
