import SwiftUI
import PhotosUI
import FirebaseFirestore
import FirebaseDatabase
import Combine

struct ChatInfoView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel: ChatInfoViewModel

    @State private var selectedItem: PhotosPickerItem?
    @State private var showMediaHub = false
    @State private var showLeaveConfirmation = false
    @State private var showBlockConfirmation = false
    @State private var showUnblockConfirmation = false
    @State private var showClearChatConfirmation = false
    @State private var showReportConfirmation = false
    @State private var showReportGroupConfirmation = false
    @State private var showPostUpdateSheet = false
    @State private var showDisappearingMenu = false
    @State private var updateTitle = ""
    @State private var updateContent = ""

    init(chat: ChatModel, currentUserId: String) {
        _viewModel = StateObject(wrappedValue: ChatInfoViewModel(chat: chat, currentUserId: currentUserId))
    }

    var body: some View {
        ZStack(alignment: .top) {
            ChatTheme.Color.background.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: ChatTheme.Space.large) {
                    Color.clear.frame(height: 60) // Reduced top padding
                    identitySection
                    settingsSection
                    if viewModel.chat.eventId != nil {
                        eventUpdatesSection
                    }
                    sharedMediaSection
                    if viewModel.isGroup {
                        participantsSection
                    } else {
                        directCommonGroupsSection
                        directActionsSection
                    }
                    safetySection
                }
                .padding(.bottom, ChatTheme.Space.xLarge)
            }
            .background(ChatTheme.Color.background)

            topBar
        }
        .onChange(of: selectedItem) { item in
            Task {
                if let data = try? await item?.loadTransferable(type: Data.self) {
                    await viewModel.updateGroupPhoto(data)
                }
                selectedItem = nil
            }
        }
        .navigationDestination(isPresented: $showMediaHub) {
            SharedMediaHubView(media: viewModel.sharedMedia)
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
                .navigationTitle("Post Update")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Cancel") { showPostUpdateSheet = false }
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Post") {
                            Task {
                                let title = updateTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                                let content = updateContent.trimmingCharacters(in: .whitespacesAndNewlines)
                                guard !content.isEmpty else { return }
                                await viewModel.postEventUpdate(
                                    title: title.isEmpty ? "Organizer Update" : title,
                                    content: content
                                )
                                updateTitle = ""
                                updateContent = ""
                                showPostUpdateSheet = false
                            }
                        }
                        .disabled(updateContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
            }
        }
        .alert("Leave Group?", isPresented: $showLeaveConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Leave", role: .destructive) {
                Task {
                    let success = await viewModel.leaveGroup()
                    if success { dismiss() }
                }
            }
        } message: {
            Text("You will stop receiving messages from this group.")
        }
        .alert("Block User?", isPresented: $showBlockConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Block", role: .destructive) {
                Task { await viewModel.blockDirectUser() }
            }
        } message: {
            Text("This user will remain in your list, but messaging will be disabled.")
        }
        .alert("Unblock User?", isPresented: $showUnblockConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Unblock") {
                Task { await viewModel.unblockDirectUser() }
            }
        } message: {
            Text("Messaging will be enabled again.")
        }
        .alert("Clear Chat?", isPresented: $showClearChatConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Clear", role: .destructive) {
                Task { await viewModel.clearDirectChat() }
            }
        } message: {
            Text("This will clear your local chat history.")
        }
        .alert("Report Contact?", isPresented: $showReportConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Report", role: .destructive) {
                Task { await viewModel.reportDirectUser() }
            }
        } message: {
            Text("A report will be submitted to moderators.")
        }
        .alert("Report Group?", isPresented: $showReportGroupConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Report", role: .destructive) {
                Task { await viewModel.reportGroup() }
            }
        } message: {
            Text("A report for this group will be submitted to moderators.")
        }
        .confirmationDialog("Disappearing messages", isPresented: $showDisappearingMenu, titleVisibility: .visible) {
            Button("Off") { Task { await viewModel.setDisappearingMode(.off) } }
            Button("24 hours") { Task { await viewModel.setDisappearingMode(.day1) } }
            Button("7 days") { Task { await viewModel.setDisappearingMode(.days7) } }
            Button("90 days") { Task { await viewModel.setDisappearingMode(.days90) } }
            Button("Cancel", role: .cancel) {}
        }
        .onAppear {
            AppState.shared.setTabOverlayHidden(true, source: "chat_info_legacy")
        }
        .onDisappear {
            AppState.shared.setTabOverlayHidden(false, source: "chat_info_legacy")
        }
    }

    private var topBar: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(ChatTheme.Color.textPrimary)
                    .frame(width: 34, height: 34)
                    .background(ChatTheme.Color.surface)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)

            Spacer()

            Text(viewModel.isGroup ? "Group Info" : "Contact info")
                .font(ChatTheme.Typography.rowTitle)
                .foregroundStyle(ChatTheme.Color.textPrimary)

            Spacer()

            Color.clear.frame(width: 34, height: 34)
        }
        .padding(.horizontal, ChatTheme.Space.large)
        .padding(.top, ChatTheme.Space.small)
    }

    private var identitySection: some View {
        VStack(spacing: ChatTheme.Space.small) {
            if viewModel.isGroup && viewModel.isGroupAdmin {
                PhotosPicker(selection: $selectedItem, matching: .images) {
                    avatar(size: 100) // Much larger iOS avatar
                }
                .buttonStyle(.plain)
            } else {
                avatar(size: 100)
            }

            Text(viewModel.displayName)
                .font(.system(size: 24, weight: .bold)) // 24pt bold in WhatsApp
                .foregroundStyle(ChatTheme.Color.textPrimary)
                .multilineTextAlignment(.center)
                .lineLimit(2)

            Text(viewModel.subtitleText)
                .font(.system(size: 15, weight: .regular)) // Slightly larger grey subtitle
                .foregroundStyle(ChatTheme.Color.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, ChatTheme.Space.large) // More breathing room Vertical
        .background(ChatTheme.Color.surface) // Clean white/dark background
    }

    private var settingsSection: some View {
        VStack(spacing: 0) {
            if viewModel.isGroup {
                settingsActionRow(icon: "photo.on.rectangle.angled", title: "Media, links and docs", value: viewModel.sharedMedia.isEmpty ? "None" : nil) {
                    showMediaHub = true
                }
                divider
                settingsActionRow(icon: "clock.arrow.circlepath", title: "Disappearing Messages", value: disappearingLabel) {
                    showDisappearingMenu = true
                }
                divider
                settingsActionRow(icon: "lock.shield", title: "Chat Lock", value: viewModel.isLocked ? "On" : "Off") {
                    Task { await viewModel.toggleLock() }
                }
                divider
                settingsActionRow(icon: "bell.badge", title: "Mute", value: viewModel.isMuted ? "On" : "Off") {
                    Task { await viewModel.toggleMute() }
                }

                if viewModel.canToggleOrganizerOnlyMessaging {
                    divider
                    Toggle(isOn: Binding(
                        get: { viewModel.chat.onlyOrganizerMessaging },
                        set: { _ in Task { await viewModel.toggleOrganizerMessagingOnly() } }
                    )) {
                        Label("Organizer-only messaging", systemImage: "megaphone")
                            .font(ChatTheme.Typography.body)
                            .foregroundStyle(ChatTheme.Color.textPrimary)
                    }
                    .padding(ChatTheme.Space.medium)
                }
            } else {
                settingsRow(icon: "photo.on.rectangle.angled", title: "Media, links and docs", value: viewModel.sharedMedia.isEmpty ? "None" : nil)
                divider
                settingsRow(icon: "star", title: "Starred", value: "None")
                divider
                settingsRow(icon: "bell", title: "Notifications", value: viewModel.isMuted ? "Muted" : nil)
                divider
                settingsRow(icon: "paintpalette", title: "Chat theme", value: nil)
                divider
                settingsRow(icon: "square.and.arrow.down", title: "Save to Photos", value: "Default")
                divider
                settingsRow(icon: "clock.arrow.circlepath", title: "Disappearing messages", value: disappearingLabel)
                divider
                settingsRow(icon: "lock", title: "Lock chat", value: "Off")
                if viewModel.supportsAdvancedPrivacy {
                    divider
                    settingsRow(icon: "shield.lefthalf.filled", title: "Advanced chat privacy", value: "Off")
                }
                divider
                settingsRow(icon: "lock.shield", title: "Encryption", value: nil)
                divider
                settingsRow(icon: "person.crop.circle", title: "Contact details", value: nil)
            }
        }
        .background(ChatTheme.Color.surface)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private var directCommonGroupsSection: some View {
        VStack(spacing: 0) {
            HStack {
                Text("\(viewModel.commonGroups.count) group\(viewModel.commonGroups.count == 1 ? "" : "s") in common")
                    .font(ChatTheme.Typography.captionStrong)
                    .foregroundStyle(ChatTheme.Color.textPrimary)
                Spacer()
            }
            .padding(.horizontal, ChatTheme.Space.medium)
            .padding(.vertical, 10)

            if viewModel.commonGroups.isEmpty {
                HStack {
                    Text("No common groups")
                        .font(ChatTheme.Typography.body)
                        .foregroundStyle(ChatTheme.Color.textSecondary)
                    Spacer()
                }
                .padding(ChatTheme.Space.medium)
            } else {
                ForEach(Array(viewModel.commonGroups.enumerated()), id: \.element.id) { index, group in
                    NavigationLink {
                        ChatDetailScreenV2(
                            chatId: group.id,
                            otherUserId: "",
                            otherUserName: group.name,
                            otherUserAvatarUrl: nil
                        )
                    } label: {
                        HStack {
                            commonGroupAvatar(for: group)
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 8) {
                                    Text(group.name)
                                        .font(ChatTheme.Typography.body)
                                        .foregroundStyle(ChatTheme.Color.textPrimary)
                                    if group.isEventGroup {
                                        Text("Event")
                                            .font(ChatTheme.Typography.metadata)
                                            .foregroundStyle(ChatTheme.Color.accent)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 2)
                                            .background(ChatTheme.Color.accent.opacity(0.14))
                                            .clipShape(Capsule())
                                    }
                                }
                                if let subtitle = group.subtitle {
                                    Text(subtitle)
                                        .font(ChatTheme.Typography.metadata)
                                        .foregroundStyle(ChatTheme.Color.textSecondary)
                                }
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(ChatTheme.Color.textSecondary)
                        }
                    }
                    .buttonStyle(.plain)
                    .padding(ChatTheme.Space.medium)
                    if index < viewModel.commonGroups.count - 1 { divider }
                }
            }
        }
        .background(ChatTheme.Color.surface)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private var directActionsSection: some View {
        VStack(spacing: 0) {
            safetyRow(title: "Clear chat", systemImage: "trash", destructive: true) {
                showClearChatConfirmation = true
            }
        }
        .background(ChatTheme.Color.surface)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private var sharedMediaSection: some View {
        VStack(spacing: ChatTheme.Space.small) {
            HStack {
                Text("Shared Media")
                    .font(ChatTheme.Typography.sectionTitle)
                    .foregroundStyle(ChatTheme.Color.textSecondary)
                Spacer()
                Button("See All >") {
                    showMediaHub = true
                }
                .font(ChatTheme.Typography.body)
                .foregroundStyle(ChatTheme.Color.textSecondary)
            }
            .padding(.horizontal, ChatTheme.Space.large)

            if viewModel.sharedMedia.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "photo.on.rectangle")
                        .foregroundStyle(ChatTheme.Color.textSecondary)
                    Text("No shared media yet")
                        .font(ChatTheme.Typography.body)
                        .foregroundStyle(ChatTheme.Color.textSecondary)
                    Spacer()
                }
                .padding(ChatTheme.Space.medium)
                .background(ChatTheme.Color.surface)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: ChatTheme.Space.small) {
                        ForEach(Array(viewModel.sharedMedia.prefix(8))) { item in
                            SharedMediaThumbnail(item: item)
                        }
                    }
                    .padding(.horizontal, ChatTheme.Space.large)
                }
            }
        }
    }

    private var eventUpdatesSection: some View {
        VStack(spacing: ChatTheme.Space.small) {
            HStack {
                Text("Event Updates")
                    .font(ChatTheme.Typography.sectionTitle)
                    .foregroundStyle(ChatTheme.Color.textSecondary)
                Spacer()
                if viewModel.canPostEventUpdates {
                    Button {
                        showPostUpdateSheet = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 16))
                            .foregroundStyle(ChatTheme.Color.accent)
                    }
                }
            }
            .padding(.horizontal, ChatTheme.Space.large)

            if viewModel.eventUpdates.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "megaphone")
                        .foregroundStyle(ChatTheme.Color.textSecondary)
                    Text("No organizer updates yet")
                        .font(ChatTheme.Typography.body)
                        .foregroundStyle(ChatTheme.Color.textSecondary)
                    Spacer()
                }
                .padding(ChatTheme.Space.medium)
                .background(ChatTheme.Color.surface)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(viewModel.eventUpdates.enumerated()), id: \.element.id) { index, update in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(update.title)
                                .font(ChatTheme.Typography.captionStrong)
                                .foregroundStyle(ChatTheme.Color.textPrimary)
                            Text(update.content)
                                .font(ChatTheme.Typography.caption)
                                .foregroundStyle(ChatTheme.Color.textSecondary)
                                .lineLimit(2)
                            Text(update.timestamp.formatted(.dateTime.day().month(.abbreviated).hour().minute()))
                                .font(ChatTheme.Typography.metadata)
                                .foregroundStyle(ChatTheme.Color.textSecondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(ChatTheme.Space.medium)
                        
                        if index < viewModel.eventUpdates.count - 1 {
                            divider
                        }
                    }
                }
                .background(ChatTheme.Color.surface)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
        }
    }

    private var participantsSection: some View {
        VStack(spacing: 0) {
            HStack {
                Text("\(viewModel.participants.count) Participants")
                    .font(ChatTheme.Typography.sectionTitle)
                    .foregroundStyle(ChatTheme.Color.textSecondary)
                Spacer()
            }
            .padding(.horizontal, ChatTheme.Space.large)
            .padding(.bottom, ChatTheme.Space.small)

            VStack(spacing: 0) {
                ForEach(Array(viewModel.participants.enumerated()), id: \.element.id) { index, participant in
                    participantRow(participant)
                    if index < viewModel.participants.count - 1 {
                        divider
                    }
                }
            }
            .background(ChatTheme.Color.surface)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
    }

    private var safetySection: some View {
        VStack(spacing: 0) {
            if viewModel.isGroup {
                safetyRow(title: "Exit Group", systemImage: "rectangle.portrait.and.arrow.right", destructive: true) {
                    showLeaveConfirmation = true
                }
                divider
                safetyRow(title: "Report Group", systemImage: "hand.raised", destructive: true) {
                    showReportGroupConfirmation = true
                }
            } else {
                if viewModel.isBlocked {
                    safetyRow(title: "Unblock \(viewModel.displayName)", systemImage: "person.badge.checkmark", destructive: false) {
                        showUnblockConfirmation = true
                    }
                } else {
                    safetyRow(title: "Block \(viewModel.displayName)", systemImage: "circle.slash", destructive: true) {
                        showBlockConfirmation = true
                    }
                    divider
                    safetyRow(title: "Report \(viewModel.displayName)", systemImage: "hand.raised", destructive: true) {
                        showReportConfirmation = true
                    }
                }
            }
        }
        .background(ChatTheme.Color.surface)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func avatar(size: CGFloat) -> some View {
        Group {
            if let imageUrl = viewModel.displayImageUrl, let url = URL(string: imageUrl) {
                CachedAsyncImage(url: url) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    Circle().fill(ChatTheme.Color.surface)
                }
            } else {
                Circle()
                    .fill(ChatTheme.Color.surface)
                    .overlay(
                        Image(systemName: viewModel.isGroup ? "person.3.fill" : "person.fill")
                            .font(.system(size: size * 0.34, weight: .semibold))
                            .foregroundStyle(ChatTheme.Color.textSecondary)
                    )
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
    }

    private func commonGroupAvatar(for group: ChatInfoViewModel.CommonGroup) -> some View {
        Group {
            if let imageUrl = group.imageUrl, let url = URL(string: imageUrl), !imageUrl.isEmpty {
                CachedAsyncImage(url: url) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    Circle().fill(ChatTheme.Color.surface)
                }
            } else {
                Circle()
                    .fill(ChatTheme.Color.surface)
                    .overlay(
                        Image(systemName: group.isEventGroup ? "calendar.badge.clock" : "person.3.fill")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(ChatTheme.Color.textSecondary)
                    )
            }
        }
        .frame(width: 28, height: 28)
        .clipShape(Circle())
    }

    private func settingsRow(icon: String, title: String, value: String?) -> some View {
        HStack(spacing: ChatTheme.Space.small) {
            Image(systemName: icon)
                .foregroundStyle(ChatTheme.Color.textSecondary)
                .frame(width: 22)
            Text(title)
                .font(ChatTheme.Typography.body)
                .foregroundStyle(ChatTheme.Color.textPrimary)
            Spacer()
            if let value {
                Text(value)
                    .font(ChatTheme.Typography.metadata)
                    .foregroundStyle(ChatTheme.Color.textSecondary)
            }
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(ChatTheme.Color.textSecondary)
        }
        .padding(ChatTheme.Space.medium)
    }

    private func settingsActionRow(icon: String, title: String, value: String?, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            settingsRow(icon: icon, title: title, value: value)
        }
        .buttonStyle(.plain)
    }

    private func participantRow(_ participant: ChatInfoViewModel.Participant) -> some View {
        HStack(spacing: ChatTheme.Space.medium) {
            Group {
                if let imageUrl = participant.imageUrl, let url = URL(string: imageUrl) {
                    CachedAsyncImage(url: url) { image in
                        image.resizable().aspectRatio(contentMode: .fill)
                    } placeholder: {
                        Circle().fill(ChatTheme.Color.surface)
                    }
                } else {
                    Circle()
                        .fill(ChatTheme.Color.surface)
                        .overlay(
                            Text(participant.name.prefix(1).uppercased())
                                .font(ChatTheme.Typography.bodyStrong)
                                .foregroundStyle(ChatTheme.Color.textSecondary)
                        )
                }
            }
            .frame(width: 40, height: 40)
            .clipShape(Circle())

            Text(participant.name)
                .font(ChatTheme.Typography.body)
                .foregroundStyle(ChatTheme.Color.textPrimary)
            Spacer()
            if participant.isAdmin {
                Text(viewModel.chat.eventId != nil ? "Event Admin" : "Admin")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(ChatTheme.Color.accent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(ChatTheme.Color.accent.opacity(0.14))
                    .clipShape(Capsule())
            }
        }
        .padding(ChatTheme.Space.medium)
    }

    private func safetyRow(title: String, systemImage: String, destructive: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: ChatTheme.Space.small) {
                Image(systemName: systemImage)
                    .frame(width: 22)
                Text(title)
                Spacer()
            }
            .font(ChatTheme.Typography.body)
            .foregroundStyle(destructive ? ChatTheme.Color.destructive : ChatTheme.Color.textPrimary)
            .padding(ChatTheme.Space.medium)
        }
        .buttonStyle(.plain)
    }

    private var divider: some View {
        Divider().padding(.leading, 52)
    }

    private var disappearingLabel: String {
        switch viewModel.chat.disappearingMode {
        case .off: return "Off"
        case .day1: return "24h"
        case .days7: return "7d"
        case .days90: return "90d"
        }
    }
}

class ChatInfoViewModel: ObservableObject {
    @Published var chat: ChatModel
    @Published var participants: [Participant] = []
    @Published var sharedMedia: [SharedMediaItem] = []
    @Published var chatImage: UIImage?
    @Published var isMuted = false
    @Published var isBlocked = false
    @Published var eventUpdates: [UpdateModel] = []
    @Published var commonGroups: [CommonGroup] = []
    @Published var supportsAdvancedPrivacy = false
    @Published var supportsPayments = false
    @Published var isLocked = false
    @Published var otherUserIsOnline = false
    @Published var otherUserLastSeen: Date?

    let currentUserId: String

    private let db = Firestore.firestore()
    private let rtdb = Database.database().reference()
    private let chatRepository = ChatRepository()
    private var presenceRef: DatabaseReference?
    private var presenceHandle: DatabaseHandle?

    struct Participant: Identifiable {
        let id: String
        let name: String
        let imageUrl: String?
        let lastActive: Date?
        let isAdmin: Bool
        let isCreator: Bool
    }

    struct CommonGroup: Identifiable {
        let id: String
        let name: String
        let subtitle: String?
        let isEventGroup: Bool
        let imageUrl: String?
    }

    init(chat: ChatModel, currentUserId: String) {
        self.chat = chat
        self.currentUserId = currentUserId
        fetchChatDetails()
    }

    deinit {
        stopPresenceListening()
    }

    var isGroup: Bool { chat.type == "group" }

    var isGroupAdmin: Bool {
        guard isGroup else { return false }
        return chat.isGroupAdmin(userId: currentUserId)
    }

    var canPostEventUpdates: Bool {
        chat.canPostEventUpdates(userId: currentUserId)
    }

    var canToggleOrganizerOnlyMessaging: Bool {
        chat.canToggleOrganizerOnlyMessaging(userId: currentUserId)
    }

    var subtitleText: String {
        if isGroup {
            if let eventId = chat.eventId, !eventId.isEmpty {
                return "Event Group • \(participants.count) members"
            }
            return "Group • \(participants.count) members"
        }
        if otherUserIsOnline {
            return "online"
        }
        if let lastSeen = otherUserLastSeen {
            let formatter = RelativeDateTimeFormatter()
            formatter.unitsStyle = .full
            return "last seen \(formatter.localizedString(for: lastSeen, relativeTo: Date()))"
        }
        if let lastActive = participants.first(where: { $0.id != currentUserId })?.lastActive {
            let formatter = RelativeDateTimeFormatter()
            formatter.unitsStyle = .full
            return "last seen \(formatter.localizedString(for: lastActive, relativeTo: Date()))"
        }
        return "Direct Chat"
    }

    var displayName: String {
        if isGroup { return chat.groupName ?? "Group" }
        return participants.first(where: { $0.id != currentUserId })?.name
            ?? chat.otherParticipantName(currentUserId: currentUserId)
    }

    var displayImageUrl: String? {
        if isGroup { return chat.groupImageURL }
        return participants.first(where: { $0.id != currentUserId })?.imageUrl
    }

    func updateGroupPhoto(_ data: Data) async {
        guard chat.canModerateMembers(userId: currentUserId) else { return }
        chatImage = UIImage(data: data)
        do {
            let storageRepo = StorageRepository()
            let imageUrl = try await storageRepo.uploadImage(data: data, folder: "group_images")
            try await chatRepository.updateGroupIdentity(
                chatId: chat.id,
                actorUserId: currentUserId,
                name: nil,
                imageURL: imageUrl
            )
            await MainActor.run {
                self.chat.groupImageURL = imageUrl
            }
        } catch {
            await MainActor.run {
                self.chatImage = nil
            }
        }
    }

    func toggleMute() async {
        let newValue = !isMuted
        do {
            try await chatRepository.updateChatPreferences(
                chatId: chat.id,
                userId: currentUserId,
                isMuted: newValue,
                notificationsMode: newValue ? .muted : .all
            )
            await MainActor.run {
                self.isMuted = newValue
            }
        } catch {
            await MainActor.run {
                self.isMuted.toggle()
            }
        }
    }

    func toggleLock() async {
        let newValue = !isLocked
        do {
            try await chatRepository.updateChatListState(
                chatId: chat.id,
                userId: currentUserId,
                isLocked: newValue
            )
            await MainActor.run { self.isLocked = newValue }
        } catch {
            return
        }
    }

    func setDisappearingMode(_ mode: DisappearingMode) async {
        guard chat.disappearingMode != mode else { return }
        if isGroup && !chat.canModerateMembers(userId: currentUserId) {
            return
        }
        do {
            try await db.collection("chats").document(chat.id).updateData([
                "disappearingMode": mode.rawValue
            ])
            await MainActor.run { self.chat.disappearingMode = mode }
        } catch {
            return
        }
    }

    func toggleOrganizerMessagingOnly() async {
        guard canToggleOrganizerOnlyMessaging else { return }
        let newValue = !chat.onlyOrganizerMessaging
        do {
            try await chatRepository.setOrganizerOnlyMessaging(chatId: chat.id, actorUserId: currentUserId, enabled: newValue)
            await MainActor.run { self.chat.onlyOrganizerMessaging = newValue }
        } catch {
            return
        }
    }

    func leaveGroup() async -> Bool {
        guard isGroup else { return false }
        do {
            try await chatRepository.leaveGroupChat(chatId: chat.id, userId: currentUserId)
            return true
        } catch {
            return false
        }
    }

    func blockDirectUser() async {
        guard !isGroup,
              let otherUserId = participants.first(where: { $0.id != currentUserId })?.id,
              !otherUserId.isEmpty else { return }
        do {
            try await chatRepository.blockUser(currentUserId: currentUserId, blockedUserId: otherUserId)
            await MainActor.run { self.isBlocked = true }
        } catch {
            return
        }
    }

    func unblockDirectUser() async {
        guard !isGroup,
              let otherUserId = participants.first(where: { $0.id != currentUserId })?.id,
              !otherUserId.isEmpty else { return }
        do {
            try await chatRepository.unblockUser(currentUserId: currentUserId, unblockedUserId: otherUserId)
            await MainActor.run { self.isBlocked = false }
        } catch {
            return
        }
    }

    func clearDirectChat() async {
        guard !isGroup else { return }
        _ = try? await chatRepository.deleteChat(chatId: chat.id, userId: currentUserId)
    }

    func reportDirectUser() async {
        guard !isGroup,
              let otherUserId = participants.first(where: { $0.id != currentUserId })?.id,
              !otherUserId.isEmpty else { return }

        let payload: [String: Any] = [
            "reporterId": currentUserId,
            "reportedUserId": otherUserId,
            "chatId": chat.id,
            "source": "chat_info",
            "createdAt": FieldValue.serverTimestamp()
        ]
        _ = try? await db.collection("reports").addDocument(data: payload)
    }

    func reportGroup() async {
        guard isGroup else { return }
        try? await chatRepository.reportThread(
            currentUserId: currentUserId,
            chatId: chat.id,
            reason: "group_abuse"
        )
    }

    private func fetchChatDetails() {
        Task {
            do {
                let doc = try await db.collection("chats").document(chat.id).getDocument()
                if let updatedChat = ChatModel.fromFirestore(doc) {
                    await MainActor.run { self.chat = updatedChat }
                }
                let chatData = doc.data() ?? [:]

                var loaded: [Participant] = []
                for uid in chat.participantIds {
                    if let userDoc = try? await db.collection("users").document(uid).getDocument(),
                       let data = userDoc.data() {
                        let isAdmin = self.chat.isGroupAdmin(userId: uid)
                        loaded.append(Participant(
                            id: uid,
                            name: data["name"] as? String ?? "User",
                            imageUrl: data["profileImageURL"] as? String,
                            lastActive: (data["lastActive"] as? Timestamp)?.dateValue(),
                            isAdmin: isAdmin,
                            isCreator: uid == self.chat.creatorId
                        ))
                    }
                }

                if chat.groupImageURL == nil, let eventId = chat.eventId, !eventId.isEmpty {
                    var eventData: [String: Any] = [:]
                    let eventDoc = try? await db.collection("events").document(eventId).getDocument()
                    eventData = eventDoc?.data() ?? [:]
                    if eventData.isEmpty {
                        let query = try? await db.collection("events")
                            .whereField("eventId", isEqualTo: eventId)
                            .limit(to: 1)
                            .getDocuments()
                        eventData = query?.documents.first?.data() ?? [:]
                    }
                    let image = (eventData["thumbnailURL"] as? String)
                        ?? (eventData["imageURL"] as? String)
                        ?? (eventData["eventImageURL"] as? String)
                        ?? (eventData["imageName"] as? String)
                    if let image, !image.isEmpty {
                        await MainActor.run { self.chat.groupImageURL = image }
                    }
                }

                await MainActor.run {
                    self.participants = loaded
                    self.supportsAdvancedPrivacy = chatData["supportsAdvancedPrivacy"] as? Bool ?? false
                    self.supportsPayments = chatData["supportsPayments"] as? Bool ?? false
                }

                let directOtherUserId = loaded.first(where: { $0.id != currentUserId })?.id
                if !isGroup, let directOtherUserId, !directOtherUserId.isEmpty {
                    startPresenceListening(for: directOtherUserId)
                } else {
                    stopPresenceListening()
                }

                async let prefsTask = chatRepository.fetchChatPreferences(chatId: chat.id, userId: currentUserId)
                async let listStateTask = chatRepository.fetchUserChatListState(userId: currentUserId)
                async let blockedTask = chatRepository.fetchBlockedUsers(userId: currentUserId)
                async let updatesTask: [UpdateModel] = {
                    if let eventId = chat.eventId, !eventId.isEmpty {
                        return (try? await chatRepository.fetchEventUpdates(eventId: eventId)) ?? []
                    }
                    return []
                }()
                async let mediaTask = loadSharedMediaItems(limit: 40)
                async let commonGroupsTask = loadCommonGroups(otherUserId: directOtherUserId)

                let prefs = try? await prefsTask
                let listState = try? await listStateTask
                let blocked = try? await blockedTask
                let updates = await updatesTask
                let mediaItems = await mediaTask
                let discoveredCommonGroups = await commonGroupsTask

                await MainActor.run {
                    self.sharedMedia = mediaItems
                    self.isMuted = prefs?.isMuted ?? false
                    self.eventUpdates = updates
                    self.commonGroups = discoveredCommonGroups
                    self.isLocked = listState?[self.chat.id]?.isLocked ?? false
                    if let otherId = directOtherUserId {
                        self.isBlocked = blocked?.contains(otherId) ?? false
                    }
                }
            } catch {
                return
            }
        }
    }

    private func startPresenceListening(for userId: String) {
        stopPresenceListening()
        let ref = rtdb.child("presence").child(userId)
        presenceRef = ref
        presenceHandle = ref.observe(.value) { [weak self] snapshot in
            guard let self = self else { return }
            guard let payload = snapshot.value as? [String: Any] else {
                Task { @MainActor in
                    self.otherUserIsOnline = false
                    self.otherUserLastSeen = nil
                }
                return
            }

            let isOnline = payload["isOnline"] as? Bool ?? false
            let lastSeen: Date?
            if let millis = payload["lastSeen"] as? Double {
                lastSeen = Date(timeIntervalSince1970: millis / 1000)
            } else if let millis = payload["lastSeen"] as? Int {
                lastSeen = Date(timeIntervalSince1970: Double(millis) / 1000)
            } else if let millis = payload["lastSeen"] as? NSNumber {
                lastSeen = Date(timeIntervalSince1970: millis.doubleValue / 1000)
            } else {
                lastSeen = nil
            }

            Task { @MainActor in
                self.otherUserIsOnline = isOnline
                self.otherUserLastSeen = lastSeen
            }
        }
    }

    private func stopPresenceListening() {
        if let handle = presenceHandle {
            presenceRef?.removeObserver(withHandle: handle)
        }
        presenceHandle = nil
        presenceRef = nil
    }

    private func loadSharedMediaItems(limit: Int) async -> [SharedMediaItem] {
        let snapshot = try? await db.collection("chats").document(chat.id)
            .collection("messages")
            .order(by: "timestamp", descending: true)
            .limit(to: limit)
            .getDocuments()

        let mediaItems = snapshot?.documents.compactMap { doc -> SharedMediaItem? in
            let data = doc.data()
            let url = (data["mediaUrl"] as? String) ?? (data["mediaURL"] as? String)
            let type = MessageType(rawValue: data["type"] as? String ?? "image") ?? .image
            let attachmentKindRaw = (data["attachmentKind"] as? String ?? "").lowercased()
            let timestamp = (data["timestamp"] as? Timestamp)?.dateValue()
            let senderName = (data["senderName"] as? String) ?? "User"
            let text = (data["content"] as? String) ?? ""
            let fileName = data["fileName"] as? String
            let mimeType = data["mimeType"] as? String
            let isViewOnce = data["isViewOnce"] as? Bool ?? false
            let liveLocationDurationSec = data["liveLocationDurationSec"] as? Int
            let liveLocationExpiresAt = (data["liveLocationExpiresAt"] as? Timestamp)?.dateValue()

            if type == .text {
                if attachmentKindRaw == "location" || AttachmentPreviewContext.resolveLocation(fromText: text) != nil {
                    return SharedMediaItem(
                        id: doc.documentID,
                        url: text,
                        type: .text,
                        kind: .location,
                        senderName: senderName,
                        timestamp: timestamp,
                        caption: text,
                        fileName: nil,
                        mimeType: nil,
                        isViewOnce: isViewOnce,
                        liveLocationDurationSec: liveLocationDurationSec,
                        liveLocationExpiresAt: liveLocationExpiresAt
                    )
                }
                let lower = text.lowercased()
                if lower.contains("http://") || lower.contains("https://") {
                    return SharedMediaItem(
                        id: doc.documentID,
                        url: text,
                        type: .text,
                        kind: .link,
                        senderName: senderName,
                        timestamp: timestamp,
                        caption: text,
                        fileName: nil,
                        mimeType: nil,
                        isViewOnce: isViewOnce,
                        liveLocationDurationSec: liveLocationDurationSec,
                        liveLocationExpiresAt: liveLocationExpiresAt
                    )
                }
                return nil
            }

            guard let mediaUrl = url, !mediaUrl.isEmpty else { return nil }
            return SharedMediaItem(
                id: doc.documentID,
                url: mediaUrl,
                type: type,
                kind: {
                    switch type {
                    case .image: return .image
                    case .video: return .video
                    case .audio: return .audio
                    case .file: return .file
                    case .text: return .location
                    }
                }(),
                senderName: senderName,
                timestamp: timestamp,
                caption: text.isEmpty ? nil : text,
                fileName: fileName,
                mimeType: mimeType,
                isViewOnce: isViewOnce,
                liveLocationDurationSec: liveLocationDurationSec,
                liveLocationExpiresAt: liveLocationExpiresAt
            )
        } ?? []
        return mediaItems
    }

    private func loadCommonGroups(otherUserId: String?) async -> [CommonGroup] {
        guard !isGroup, let otherUserId, !otherUserId.isEmpty else { return [] }
        let groupSnapshot = try? await db.collection("chats")
            .whereField("participants", arrayContains: currentUserId)
            .whereField("type", isEqualTo: "group")
            .getDocuments()
        let docs = groupSnapshot?.documents ?? []

        var groups: [CommonGroup] = []
        for groupDoc in docs {
            let data = groupDoc.data()
            let participants = data["participants"] as? [String] ?? []
            guard participants.contains(otherUserId) else { continue }
            let groupName = data["groupName"] as? String ?? "Group"
            let eventId = (data["eventId"] as? String) ?? ""
            var groupImage = (data["groupImageURL"] as? String)
                ?? (data["groupImageUrl"] as? String)
                ?? ""
            if groupImage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !eventId.isEmpty {
                var eventData: [String: Any] = [:]
                let eventDoc = try? await db.collection("events").document(eventId).getDocument()
                eventData = eventDoc?.data() ?? [:]
                if eventData.isEmpty {
                    let query = try? await db.collection("events")
                        .whereField("eventId", isEqualTo: eventId)
                        .limit(to: 1)
                        .getDocuments()
                    eventData = query?.documents.first?.data() ?? [:]
                }
                groupImage = (eventData["thumbnailURL"] as? String)
                    ?? (eventData["imageURL"] as? String)
                    ?? (eventData["eventImageURL"] as? String)
                    ?? (eventData["imageName"] as? String)
                    ?? ""
            }
            groups.append(
                CommonGroup(
                    id: groupDoc.documentID,
                    name: groupName,
                    subtitle: nil,
                    isEventGroup: !eventId.isEmpty,
                    imageUrl: groupImage.isEmpty ? nil : groupImage
                )
            )
        }
        return groups
    }

    func postEventUpdate(title: String, content: String) async {
        guard canPostEventUpdates, let eventId = chat.eventId, !eventId.isEmpty else { return }
        do {
            try await chatRepository.createEventUpdate(
                eventId: eventId,
                actorUserId: currentUserId,
                title: title,
                content: content
            )
            let refreshed = (try? await chatRepository.fetchEventUpdates(eventId: eventId)) ?? []
            await MainActor.run {
                self.eventUpdates = refreshed
            }
        } catch {
            return
        }
    }

    func renameGroup(_ newName: String) async {
        guard isGroupAdmin else { return }
        do {
            try await chatRepository.updateGroupIdentity(
                chatId: chat.id,
                actorUserId: currentUserId,
                name: newName,
                imageURL: nil
            )
            await MainActor.run {
                self.chat.groupName = newName.trimmingCharacters(in: .whitespacesAndNewlines)
            }
            fetchChatDetails()
        } catch {
            return
        }
    }

    func promoteToAdmin(_ participantId: String) async {
        guard isGroupAdmin else { return }
        do {
            try await chatRepository.promoteGroupMemberToAdmin(
                chatId: chat.id,
                actorUserId: currentUserId,
                targetUserId: participantId
            )
            fetchChatDetails()
        } catch {
            return
        }
    }

    func demoteAdmin(_ participantId: String) async {
        guard isGroupAdmin else { return }
        do {
            try await chatRepository.demoteGroupAdmin(
                chatId: chat.id,
                actorUserId: currentUserId,
                targetUserId: participantId
            )
            fetchChatDetails()
        } catch {
            return
        }
    }

    func removeParticipant(_ participantId: String) async {
        guard isGroupAdmin else { return }
        do {
            try await chatRepository.removeGroupMember(
                chatId: chat.id,
                actorUserId: currentUserId,
                targetUserId: participantId
            )
            fetchChatDetails()
        } catch {
            return
        }
    }
}

struct SharedMediaItem: Identifiable, Hashable {
    let id: String
    let url: String
    let type: MessageType
    let kind: AttachmentPreviewKind
    let senderName: String
    let timestamp: Date?
    let caption: String?
    let fileName: String?
    let mimeType: String?
    let isViewOnce: Bool
    let liveLocationDurationSec: Int?
    let liveLocationExpiresAt: Date?
}

struct SharedMediaThumbnail: View {
    let item: SharedMediaItem

    var body: some View {
        ZStack {
            if item.type == .audio {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(ChatTheme.Color.surface)
                Image(systemName: "waveform")
                    .foregroundStyle(ChatTheme.Color.textSecondary)
            } else if item.type == .file {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(ChatTheme.Color.surface)
                Image(systemName: "doc")
                    .foregroundStyle(ChatTheme.Color.textSecondary)
            } else if let url = URL(string: item.url) {
                CachedAsyncImage(url: url) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(ChatTheme.Color.surface)
                }
            }
        }
        .frame(width: 112, height: 112)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(ChatTheme.Color.separator, lineWidth: 1)
        )
    }
}
