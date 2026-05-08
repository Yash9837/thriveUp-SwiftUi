import SwiftUI
import PhotosUI
import FirebaseFirestore
import FirebaseAuth

struct ChatDetailScreenV2: View {
    @StateObject private var viewModel: ChatViewModel
    @StateObject private var chatRepository = ChatRepository()
    @EnvironmentObject var authViewModel: AuthViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    @State private var displayName: String
    @State private var displayAvatarUrl: String?
    @State private var pendingScrollMessageId: String?
    @State private var highlightedMessageId: String?
    @State private var showJumpToBottom = false
    @State private var isMediaMenuOpen = false
    @State private var showInfo = false
    @State private var showReportSheet = false
    @State private var showBlockConfirmation = false
    @State private var showCamera = false
    @State private var selectedItem: PhotosPickerItem?
    @State private var capturedImage: UIImage?
    @State private var pendingImageData: Data?
    @State private var pendingImagePreview: UIImage?
    @State private var showImageComposer = false
    @State private var imageCaptionDraft = ""
    @State private var editingMessage: ChatMessage?
    @State private var editDraft = ""
    @State private var eventModel: EventModel?
    @State private var eventUpdates: [UpdateModel] = []
    @State private var showEventDetails = false
    @State private var showPostUpdateSheet = false
    @State private var updateTitle = ""
    @State private var updateContent = ""
    @FocusState private var isInputFocused: Bool

    let chatId: String
    let otherUserId: String
    let otherUserName: String
    let otherUserAvatarUrl: String?

    init(chatId: String, otherUserId: String, otherUserName: String, otherUserAvatarUrl: String? = nil) {
        self.chatId = chatId
        self.otherUserId = otherUserId
        self.otherUserName = otherUserName
        self.otherUserAvatarUrl = otherUserAvatarUrl
        _displayName = State(initialValue: otherUserName)
        _displayAvatarUrl = State(initialValue: otherUserAvatarUrl)
        _viewModel = StateObject(wrappedValue: ChatViewModel(chatId: chatId, currentUserId: "", otherUserId: otherUserId))
    }

    private var isDirect: Bool {
        viewModel.chat?.type == "direct" || (!otherUserId.isEmpty && viewModel.chat?.type == nil)
    }

    private var statusLine: String {
        if viewModel.isBlockedByOtherUser { return "" }
        if viewModel.otherUserTyping { return "typing..." }
        if viewModel.otherUserIsOnline { return "online" }
        if let last = viewModel.otherUserLastActive {
            let formatter = RelativeDateTimeFormatter()
            formatter.unitsStyle = .full
            return "last seen \(formatter.localizedString(for: last, relativeTo: Date()))"
        }
        return viewModel.chat?.type == "group" ? "\(viewModel.chat?.participantIds.count ?? 0) members" : ""
    }

    private var infoDestination: some View {
        ChatInfoScreenV2(
            chat: viewModel.chat ?? fallbackChat,
            currentUserId: authViewModel.currentUser?.id ?? ""
        )
        .navigationBarBackButtonHidden(true)
    }

    private var eventId: String? {
        viewModel.chat?.eventId
    }

    private var canPostEventUpdate: Bool {
        guard let chat = viewModel.chat, chat.eventId != nil else { return false }
        let currentUserId = authViewModel.currentUser?.id ?? ""
        return chat.canPostEventUpdates(userId: currentUserId)
    }

    var body: some View {
        VStack(spacing: 0) {
            header

            if viewModel.isBlockedDirectChat && isDirect {
                blockBanner
            }

            if eventId != nil {
                eventUtilityBanner
            }

            MessageTimelineV2(
                viewModel: viewModel,
                currentUserId: authViewModel.currentUser?.id ?? "",
                displayAvatarUrl: displayAvatarUrl,
                displayName: displayName,
                pendingScrollMessageId: $pendingScrollMessageId,
                highlightedMessageId: $highlightedMessageId,
                showJumpToBottom: $showJumpToBottom,
                onEdit: { message in
                    editingMessage = message
                    editDraft = message.content
                }
            )

            if viewModel.canSendMessage {
                ComposerV2(
                    viewModel: viewModel,
                    isMediaMenuOpen: $isMediaMenuOpen,
                    selectedItem: $selectedItem,
                    isInputFocused: $isInputFocused,
                    onOpenCamera: { showCamera = true },
                    onSend: {
                        Task { await viewModel.sendMessage() }
                    }
                )
            }
        }
        .background(screenBackground)
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .navigationDestination(isPresented: $showInfo) {
            infoDestination
        }
        .sheet(isPresented: $showReportSheet) {
            ReportContentSheet(
                targetType: "user",
                targetId: otherUserId,
                targetOwnerId: nil,
                targetDisplayName: displayName
            ) { _ in }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .alert("Block \(displayName)?", isPresented: $showBlockConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Block", role: .destructive) {
                Task {
                    if let me = authViewModel.currentUser?.id {
                        let repo = FriendsRepository()
                        try? await repo.blockUser(currentUserId: me, userId: otherUserId)
                        UINotificationFeedbackGenerator().notificationOccurred(.success)
                        await MainActor.run { dismiss() }
                    }
                }
            }
        } message: {
            Text("They won't be able to message you. You can unblock from settings.")
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker(selectedImage: $capturedImage)
                .ignoresSafeArea()
        }
        .onChange(of: selectedItem) { item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self) {
                    await MainActor.run {
                        pendingImageData = data
                        pendingImagePreview = UIImage(data: data)
                        imageCaptionDraft = ""
                        showImageComposer = true
                    }
                }
                selectedItem = nil
            }
        }
        .onChange(of: capturedImage) { image in
            if let image, let data = image.jpegData(compressionQuality: 0.75) {
                pendingImageData = data
                pendingImagePreview = image
                imageCaptionDraft = ""
                showImageComposer = true
                capturedImage = nil
            }
        }
        .onChange(of: viewModel.isBlockedByOtherUser) { blockedByOther in
            if blockedByOther {
                displayAvatarUrl = nil
            } else {
                loadOtherUserInfo()
            }
        }
        .alert("Edit Message", isPresented: Binding(get: { editingMessage != nil }, set: { if !$0 { editingMessage = nil } })) {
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
        }
        .onAppear {
            if let userId = (authViewModel.currentUser?.id ?? Auth.auth().currentUser?.uid), !userId.isEmpty {
                viewModel.currentUserId = userId
            }
            viewModel.startListening()
            loadOtherUserInfo()
            Task { await loadEventContext() }
            AppState.shared.setTabOverlayHidden(true, source: "chat_detail_v2")
        }
        .onChange(of: eventId) { _ in
            Task { await loadEventContext() }
        }
        .sheet(isPresented: $showEventDetails) {
            if let eventModel {
                EventDetailView(event: eventModel)
            } else {
                NavigationStack {
                    ProgressView("Loading event details...")
                }
            }
        }
        .sheet(isPresented: $showPostUpdateSheet) {
            NavigationStack {
                Form {
                    Section("Title (Optional)") {
                        TextField("Update title", text: $updateTitle)
                    }
                    Section("Update") {
                        TextField("Write organizer update...", text: $updateContent, axis: .vertical)
                            .lineLimit(3...8)
                    }
                }
                .navigationTitle("Post Event Update")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Cancel") { showPostUpdateSheet = false }
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Post") { Task { await postEventUpdate() } }
                            .disabled(updateContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
            }
        }
        .sheet(isPresented: $showImageComposer, onDismiss: {
            pendingImageData = nil
            pendingImagePreview = nil
            imageCaptionDraft = ""
        }) {
            imageComposerSheet
        }
        .onDisappear {
            viewModel.stopListening()
            AppState.shared.setTabOverlayHidden(false, source: "chat_detail_v2")
        }
        .onChange(of: authViewModel.currentUser?.id) { newUserId in
            guard let newUserId, !newUserId.isEmpty, newUserId != viewModel.currentUserId else { return }
            viewModel.stopListening()
            viewModel.currentUserId = newUserId
            viewModel.startListening()
            Task { await loadEventContext() }
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(ChatTheme.Color.accent)
                    .frame(width: 34, height: 34)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button {
                showInfo = true
            } label: {
                HStack(spacing: 10) {
                    avatarView

                    VStack(alignment: .leading, spacing: 1) {
                        Text(displayName)
                            .font(ChatTheme.Typography.directHeaderName)
                            .foregroundStyle(ChatTheme.Color.textPrimary)
                            .lineLimit(1)
                        if !statusLine.isEmpty {
                            Text(statusLine)
                                .font(ChatTheme.Typography.directHeaderStatus)
                                .foregroundStyle(viewModel.otherUserTyping ? ChatTheme.Color.accent : ChatTheme.Color.textSecondary)
                                .lineLimit(1)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)

            // More menu — Report / Block / Info (App Store guideline 1.2)
            Menu {
                Button {
                    showInfo = true
                } label: {
                    Label("Chat info", systemImage: "info.circle")
                }
                Divider()
                Button {
                    showReportSheet = true
                } label: {
                    Label("Report", systemImage: "exclamationmark.bubble")
                }
                Button(role: .destructive) {
                    showBlockConfirmation = true
                } label: {
                    Label("Block user", systemImage: "hand.raised")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(ChatTheme.Color.textPrimary)
                    .frame(width: 34, height: 34)
                    .contentShape(Rectangle())
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(
            Rectangle()
                .fill(ChatTheme.Color.headerMaterial)
                .overlay(alignment: .bottom) {
                    Divider().opacity(0.6)
                }
        )
    }

    private var avatarView: some View {
        Group {
            if viewModel.isBlockedByOtherUser {
                Circle()
                    .fill(ChatTheme.Color.surface)
                    .overlay(
                        Image(systemName: "person.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(ChatTheme.Color.textSecondary)
                    )
            } else if let displayAvatarUrl, let url = URL(string: displayAvatarUrl) {
                CachedAsyncImage(url: url) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    Circle().fill(ChatTheme.Color.surface)
                }
            } else {
                Circle()
                    .fill(ChatTheme.Color.surface)
                    .overlay(
                        Text(String(displayName.prefix(1)).uppercased())
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(ChatTheme.Color.textSecondary)
                    )
            }
        }
        .frame(width: 38, height: 38)
        .clipShape(Circle())
    }

    private var blockBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "hand.raised.fill")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(ChatTheme.Color.accent)
            Text("You blocked this contact")
                .font(ChatTheme.Typography.captionStrong)
                .foregroundStyle(ChatTheme.Color.textPrimary)
            Spacer(minLength: 0)
            Button("Unblock") {
                Task { await viewModel.unblockDirectUser() }
            }
            .font(ChatTheme.Typography.metaCompact)
            .foregroundStyle(ChatTheme.Color.accent)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(ChatTheme.Color.surface)
        .overlay(alignment: .bottom) { Divider().opacity(0.35) }
    }

    private var screenBackground: some View {
        ZStack {
            LinearGradient(
                colors: [
                    ChatTheme.Color.listBackground,
                    ChatTheme.Color.listBackground.opacity(0.96)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            Image("messagebg")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()
                .opacity(0.12)

            VStack {
                Circle()
                    .fill(ChatTheme.Color.accent.opacity(0.05))
                    .frame(width: 320, height: 320)
                    .blur(radius: 60)
                    .offset(x: -110, y: -120)
                Spacer()
            }
            .ignoresSafeArea()
        }
    }

    private var eventUtilityBanner: some View {
        Group {
            if let latest = eventUpdates.first {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 10) {
                        Image(systemName: "calendar.badge.clock")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(ChatTheme.Color.accent)
                            .frame(width: 24, height: 24)
                            .background(ChatTheme.Color.accent.opacity(0.12))
                            .clipShape(Circle())

                        Text("Latest update")
                            .font(ChatTheme.Typography.captionStrong)
                            .foregroundStyle(ChatTheme.Color.textPrimary)

                        Spacer(minLength: 0)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Text(latest.title)
                                .font(ChatTheme.Typography.metaCompact.weight(.semibold))
                                .foregroundStyle(ChatTheme.Color.accent)
                                .lineLimit(1)
                            Spacer(minLength: 0)
                            Text(latest.timestamp.formatted(.dateTime.hour().minute()))
                                .font(ChatTheme.Typography.metaCompact)
                                .foregroundStyle(ChatTheme.Color.textSecondary)
                        }

                        Text(latest.content)
                            .font(ChatTheme.Typography.caption)
                            .foregroundStyle(ChatTheme.Color.textSecondary)
                            .lineLimit(2)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(ChatTheme.Color.elevatedSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                    eventActionStrip(includePostUpdate: canPostEventUpdate)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(ChatTheme.Color.surface)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(ChatTheme.Color.separator, lineWidth: 1)
                        )
                )
                .shadow(color: .black.opacity(0.06), radius: 8, y: 3)
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(ChatTheme.Color.elevatedSurface)
                .overlay(alignment: .bottom) {
                    Divider().opacity(0.35)
                }
            } else {
                eventActionStrip(includePostUpdate: false)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(ChatTheme.Color.elevatedSurface)
                    .overlay(alignment: .bottom) {
                        Divider().opacity(0.35)
                    }
            }
        }
    }

    private func eventActionStrip(includePostUpdate: Bool) -> some View {
        HStack(spacing: 8) {
            bannerActionChip(title: "Event Details", icon: "info.circle") { showEventDetails = true }
            if hasDirectionsDestination {
                bannerActionChip(title: "Get Directions", icon: "map") { openDirections() }
            }
            if includePostUpdate {
                bannerActionChip(title: "Post Update", icon: "square.and.pencil", emphasized: true) { showPostUpdateSheet = true }
            }
        }
        .frame(maxWidth: .infinity, alignment: .center)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(ChatTheme.Color.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(ChatTheme.Color.separator, lineWidth: 1)
                )
        )
        .shadow(color: .black.opacity(0.04), radius: 4, y: 2)
    }

    private func bannerActionChip(title: String, icon: String, emphasized: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(ChatTheme.Typography.metaCompact)
                .foregroundStyle(emphasized ? ChatTheme.Color.accent : ChatTheme.Color.textPrimary)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(emphasized ? ChatTheme.Color.accent.opacity(0.14) : ChatTheme.Color.elevatedSurface)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private var fallbackChat: ChatModel {
        ChatModel(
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

    private func loadOtherUserInfo() {
        if otherUserId.isEmpty { return }
        Task {
            if let doc = try? await Firestore.firestore().collection("users").document(otherUserId).getDocument() {
                let data = doc.data() ?? [:]
                await MainActor.run {
                    displayName = data["name"] as? String ?? displayName
                    if !viewModel.isBlockedByOtherUser {
                        displayAvatarUrl = data["profileImageURL"] as? String ?? displayAvatarUrl
                    }
                }
            }
        }
    }

    private func loadEventContext() async {
        guard let eventId, !eventId.isEmpty, let currentUserId = authViewModel.currentUser?.id else {
            await MainActor.run {
                eventModel = nil
                eventUpdates = []
            }
            return
        }

        async let fetchedEvent = EventRepository().fetchEvent(eventId: eventId)
        async let fetchedUpdates = chatRepository.fetchEventUpdates(eventId: eventId, limit: 20)

        let event = try? await fetchedEvent
        let updates = (try? await fetchedUpdates) ?? []

        await MainActor.run {
            eventModel = event
            eventUpdates = updates.sorted(by: { $0.timestamp > $1.timestamp })
        }
        try? await chatRepository.markEventUpdatesRead(eventId: eventId, userId: currentUserId)
    }

    private var hasDirectionsDestination: Bool {
        guard let eventModel else { return false }
        if eventModel.latitude != nil, eventModel.longitude != nil {
            return true
        }
        return !eventModel.location.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func openDirections() {
        guard let eventModel else { return }
        if let latitude = eventModel.latitude, let longitude = eventModel.longitude {
            if let url = URL(string: "http://maps.apple.com/?ll=\(latitude),\(longitude)") {
                openURL(url)
                return
            }
        }
        let query = eventModel.location.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        guard !query.isEmpty else { return }
        if let url = URL(string: "http://maps.apple.com/?q=\(query)") {
            openURL(url)
        }
    }

    private func postEventUpdate() async {
        guard let eventId else { return }
        let trimmedContent = updateContent.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedContent.isEmpty else { return }
        let trimmedTitle = updateTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            try await chatRepository.createEventUpdate(
                eventId: eventId,
                actorUserId: authViewModel.currentUser?.id ?? "",
                title: trimmedTitle.isEmpty ? "Organizer Update" : trimmedTitle,
                content: trimmedContent
            )
            await loadEventContext()
            await MainActor.run {
                updateTitle = ""
                updateContent = ""
                showPostUpdateSheet = false
            }
        } catch {
            return
        }
    }

    private var imageComposerSheet: some View {
        NavigationStack {
            ZStack {
                ChatTheme.Color.listBackground.ignoresSafeArea()

                VStack(spacing: 0) {
                    Group {
                        if let preview = pendingImagePreview {
                            Image(uiImage: preview)
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                                        .stroke(ChatTheme.Color.separator.opacity(0.7), lineWidth: 1)
                                )
                        } else {
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(ChatTheme.Color.elevatedSurface)
                                .overlay(
                                    Image(systemName: "photo")
                                        .font(.system(size: 30, weight: .semibold))
                                        .foregroundStyle(ChatTheme.Color.textSecondary)
                                )
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.top, 12)

                    VStack(spacing: 10) {
                        TextField("Write a caption...", text: $imageCaptionDraft, axis: .vertical)
                            .lineLimit(1...4)
                            .padding(12)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(ChatTheme.Color.surface)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .stroke(ChatTheme.Color.separator, lineWidth: 1)
                                    )
                            )

                        HStack {
                            Text("Ready to send")
                                .font(ChatTheme.Typography.metaCompact)
                                .foregroundStyle(ChatTheme.Color.textSecondary)
                            Spacer()
                            Button {
                                guard let data = pendingImageData else { return }
                                Task {
                                    await viewModel.sendImage(data: data, caption: imageCaptionDraft)
                                    await MainActor.run {
                                        showImageComposer = false
                                    }
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "paperplane.fill")
                                        .font(.system(size: 13, weight: .bold))
                                    Text("Send")
                                        .font(ChatTheme.Typography.captionStrong)
                                }
                                .foregroundStyle(.white)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .background(ChatTheme.Color.accent)
                                .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(12)
                    .background(ChatTheme.Color.listBackground)
                }
            }
            .navigationTitle("Image Preview")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        showImageComposer = false
                    }
                }
            }
        }
    }
}
