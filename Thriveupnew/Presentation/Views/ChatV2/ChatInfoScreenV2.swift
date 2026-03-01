import SwiftUI
import PhotosUI

struct ChatInfoScreenV2: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel: ChatInfoViewModel

    @State private var showBlock = false
    @State private var showUnblock = false
    @State private var showClear = false
    @State private var showLeave = false
    @State private var showMediaHub = false
    @State private var showDisappearingSheet = false
    @State private var showPostUpdateSheet = false
    @State private var updateTitle = ""
    @State private var updateContent = ""
    @State private var showRenameSheet = false
    @State private var renameDraft = ""
    @State private var selectedAvatarItem: PhotosPickerItem?

    init(chat: ChatModel, currentUserId: String) {
        _viewModel = StateObject(wrappedValue: ChatInfoViewModel(chat: chat, currentUserId: currentUserId))
    }

    var body: some View {
        List {
            Section {
                VStack(spacing: 10) {
                    if viewModel.isGroup && viewModel.isGroupAdmin {
                        PhotosPicker(selection: $selectedAvatarItem, matching: .images) {
                            avatar
                                .frame(width: 92, height: 92)
                        }
                        .buttonStyle(.plain)
                    } else {
                        avatar
                            .frame(width: 92, height: 92)
                    }
                    Text(viewModel.displayName)
                        .font(.system(size: 30, weight: .bold))
                    Text(viewModel.subtitleText)
                        .font(.system(size: 15))
                        .foregroundStyle(ChatTokens.Colors.secondaryText)
                }
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
            }

            Section {
                Button {
                    showMediaHub = true
                } label: {
                    HStack {
                        Text("Media, links and docs")
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(ChatTokens.Colors.secondaryText)
                    }
                }
                Toggle("Mute notifications", isOn: Binding(
                    get: { viewModel.isMuted },
                    set: { _ in
                        Task { await viewModel.toggleMute() }
                    }
                ))
                Button {
                    showDisappearingSheet = true
                } label: {
                    HStack {
                        Text("Disappearing messages")
                        Spacer()
                        Text(modeLabel)
                            .foregroundStyle(ChatTokens.Colors.secondaryText)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(ChatTokens.Colors.secondaryText)
                    }
                }
                Toggle("Lock chat", isOn: Binding(
                    get: { viewModel.isLocked },
                    set: { _ in Task { await viewModel.toggleLock() } }
                ))
                if viewModel.canToggleOrganizerOnlyMessaging {
                    Toggle("Organizer-only messaging", isOn: Binding(
                        get: { viewModel.chat.onlyOrganizerMessaging },
                        set: { _ in Task { await viewModel.toggleOrganizerMessagingOnly() } }
                    ))
                }
            }

            if viewModel.chat.eventId != nil {
                Section("Event Updates") {
                    if viewModel.eventUpdates.isEmpty {
                        Text("No updates yet")
                            .foregroundStyle(ChatTokens.Colors.secondaryText)
                    } else {
                        ForEach(viewModel.eventUpdates) { update in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(update.title)
                                    .font(.system(size: 15, weight: .semibold))
                                Text(update.content)
                                    .font(.system(size: 14))
                                    .foregroundStyle(ChatTokens.Colors.secondaryText)
                                Text(update.timestamp.formatted(.dateTime.day().month(.abbreviated).hour().minute()))
                                    .font(.system(size: 12))
                                    .foregroundStyle(ChatTokens.Colors.secondaryText)
                            }
                            .padding(.vertical, 2)
                        }
                    }

                    if viewModel.canPostEventUpdates {
                        Button {
                            showPostUpdateSheet = true
                        } label: {
                            Label("Post update", systemImage: "square.and.pencil")
                        }
                    }
                }
            }

            if viewModel.isGroup {
                if viewModel.isGroupAdmin {
                    Section("Group Management") {
                        Button {
                            renameDraft = viewModel.displayName
                            showRenameSheet = true
                        } label: {
                            Label("Edit Group Name", systemImage: "pencil")
                        }
                    }
                }

                Section("\(viewModel.participants.count) Members") {
                    ForEach(viewModel.participants) { participant in
                        participantRow(participant)
                    }
                }
            }

            if !viewModel.isGroup {
                Section("Groups in common") {
                    if viewModel.commonGroups.isEmpty {
                        Text("No common groups")
                            .foregroundStyle(ChatTokens.Colors.secondaryText)
                    } else {
                        ForEach(viewModel.commonGroups) { group in
                            NavigationLink {
                                ChatDetailScreenV2(
                                    chatId: group.id,
                                    otherUserId: "",
                                    otherUserName: group.name,
                                    otherUserAvatarUrl: nil
                                )
                            } label: {
                                HStack {
                                    Group {
                                        if let imageUrl = group.imageUrl, let url = URL(string: imageUrl), !imageUrl.isEmpty {
                                            CachedAsyncImage(url: url) { img in
                                                img.resizable().aspectRatio(contentMode: .fill)
                                            } placeholder: {
                                                Circle().fill(ChatTokens.Colors.elevated)
                                            }
                                        } else {
                                            Circle().fill(ChatTokens.Colors.elevated)
                                                .overlay(
                                                    Image(systemName: group.isEventGroup ? "calendar.badge.clock" : "person.3.fill")
                                                        .foregroundStyle(ChatTokens.Colors.secondaryText)
                                                )
                                        }
                                    }
                                    .frame(width: 26, height: 26)
                                    .clipShape(Circle())
                                    Text(group.name)
                                    if group.isEventGroup {
                                        Text("Event")
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundStyle(ChatTokens.Colors.accent)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 2)
                                            .background(ChatTokens.Colors.accent.opacity(0.12))
                                            .clipShape(Capsule())
                                    }
                                    Spacer()
                                }
                            }
                        }
                    }
                }

                Section("Actions") {
                    Button("Clear chat", role: .destructive) { showClear = true }
                }
            }

            if viewModel.isGroup {
                Section("Actions") {
                    Button("Exit group", role: .destructive) { showLeave = true }
                }
            }

            Section {
                if !viewModel.isGroup {
                    if viewModel.isBlocked {
                        Button("Unblock \(viewModel.displayName)") { showUnblock = true }
                    } else {
                        Button("Block \(viewModel.displayName)", role: .destructive) { showBlock = true }
                        Button("Report \(viewModel.displayName)", role: .destructive) { Task { await viewModel.reportDirectUser() } }
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(ChatTokens.Colors.screenBackground.ignoresSafeArea())
        .navigationTitle(viewModel.isGroup ? "Group Info" : "Contact info")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button { dismiss() } label: { Image(systemName: "chevron.left") }
            }
        }
        .alert("Block user?", isPresented: $showBlock) {
            Button("Cancel", role: .cancel) {}
            Button("Block", role: .destructive) { Task { await viewModel.blockDirectUser() } }
        }
        .alert("Unblock user?", isPresented: $showUnblock) {
            Button("Cancel", role: .cancel) {}
            Button("Unblock") { Task { await viewModel.unblockDirectUser() } }
        }
        .alert("Clear chat?", isPresented: $showClear) {
            Button("Cancel", role: .cancel) {}
            Button("Clear", role: .destructive) { Task { await viewModel.clearDirectChat() } }
        }
        .alert("Leave group?", isPresented: $showLeave) {
            Button("Cancel", role: .cancel) {}
            Button("Leave", role: .destructive) {
                Task {
                    let success = await viewModel.leaveGroup()
                    if success { dismiss() }
                }
            }
        }
        .navigationDestination(isPresented: $showMediaHub) {
            SharedMediaHubView(media: viewModel.sharedMedia)
        }
        .sheet(isPresented: $showDisappearingSheet) {
            NavigationStack {
                List {
                    disappearingOptionRow(title: "Off", mode: .off)
                    disappearingOptionRow(title: "24 hours", mode: .day1)
                    disappearingOptionRow(title: "7 days", mode: .days7)
                    disappearingOptionRow(title: "90 days", mode: .days90)
                }
                .navigationTitle("Disappearing messages")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Close") { showDisappearingSheet = false }
                    }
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
        .sheet(isPresented: $showRenameSheet) {
            NavigationStack {
                Form {
                    Section("Group Name") {
                        TextField("Name", text: $renameDraft)
                    }
                }
                .navigationTitle("Edit Group Name")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Cancel") { showRenameSheet = false }
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Save") {
                            Task { await viewModel.renameGroup(renameDraft) }
                            showRenameSheet = false
                        }
                        .disabled(renameDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
            }
        }
        .onChange(of: selectedAvatarItem) { item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self) {
                    await viewModel.updateGroupPhoto(data)
                }
                selectedAvatarItem = nil
            }
        }
        .onAppear {
            AppState.shared.setTabOverlayHidden(true, source: "chat_info_v2")
        }
        .onDisappear {
            AppState.shared.setTabOverlayHidden(false, source: "chat_info_v2")
        }
    }

    private var avatar: some View {
        Group {
            if let image = viewModel.displayImageUrl, let url = URL(string: image) {
                CachedAsyncImage(url: url) { img in img.resizable().aspectRatio(contentMode: .fill) } placeholder: {
                    Circle().fill(ChatTokens.Colors.elevated)
                }
            } else {
                Circle().fill(ChatTokens.Colors.elevated)
                    .overlay(Image(systemName: viewModel.isGroup ? "person.3.fill" : "person.fill"))
            }
        }
        .clipShape(Circle())
    }

    private var modeLabel: String {
        switch viewModel.chat.disappearingMode {
        case .off: return "Off"
        case .day1: return "24h"
        case .days7: return "7d"
        case .days90: return "90d"
        }
    }

    private func disappearingOptionRow(title: String, mode: DisappearingMode) -> some View {
        Button {
            Task { await viewModel.setDisappearingMode(mode) }
        } label: {
            HStack {
                Text(title)
                    .foregroundStyle(ChatTokens.Colors.primaryText)
                Spacer()
                if viewModel.chat.disappearingMode == mode {
                    Image(systemName: "checkmark")
                        .foregroundStyle(ChatTokens.Colors.accent)
                }
            }
        }
    }

    private func participantRow(_ participant: ChatInfoViewModel.Participant) -> some View {
        HStack(spacing: 12) {
            Group {
                if let imageUrl = participant.imageUrl,
                   let url = URL(string: imageUrl),
                   !imageUrl.isEmpty {
                    CachedAsyncImage(url: url) { image in
                        image.resizable().aspectRatio(contentMode: .fill)
                    } placeholder: {
                        Circle().fill(ChatTokens.Colors.elevated)
                    }
                } else {
                    Circle()
                        .fill(ChatTokens.Colors.elevated)
                        .overlay(
                            Text(participant.name.prefix(1).uppercased())
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(ChatTokens.Colors.secondaryText)
                        )
                }
            }
            .frame(width: 34, height: 34)
            .clipShape(Circle())

            Text(participant.name)
                .font(.system(size: 16, weight: .medium))

            Spacer()

            if participant.isAdmin {
                Text(viewModel.chat.eventId != nil ? "Event Admin" : "Admin")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(ChatTokens.Colors.accent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(ChatTokens.Colors.accent.opacity(0.12))
                    .clipShape(Capsule())
            }

            if viewModel.isGroupAdmin, participant.id != viewModel.currentUserId {
                Menu {
                    if participant.isAdmin {
                        if !participant.isCreator {
                            Button("Demote Admin") {
                                Task { await viewModel.demoteAdmin(participant.id) }
                            }
                        }
                    } else {
                        Button("Promote to Admin") {
                            Task { await viewModel.promoteToAdmin(participant.id) }
                        }
                    }
                    if !participant.isCreator {
                        Button("Remove Member", role: .destructive) {
                            Task { await viewModel.removeParticipant(participant.id) }
                        }
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(ChatTokens.Colors.secondaryText)
                }
                .buttonStyle(.plain)
            }
        }
    }
}
