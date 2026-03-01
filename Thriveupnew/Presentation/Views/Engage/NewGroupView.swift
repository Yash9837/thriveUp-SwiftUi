import SwiftUI
import PhotosUI
import UIKit

struct NewGroupView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var friendsViewModel: FriendsViewModel
    @ObservedObject var chatRepository: ChatRepository

    var onGroupCreated: (String) -> Void

    @State private var groupName = ""
    @State private var selectedFriendIds: Set<String> = []
    @State private var searchText = ""
    @State private var selectedGroupPhoto: PhotosPickerItem?
    @State private var groupPhotoData: Data?
    @State private var isCreating = false

    private var filteredFriends: [Friendship] {
        let source = friendsViewModel.friends.sorted {
            $0.friendName.localizedCaseInsensitiveCompare($1.friendName) == .orderedAscending
        }

        guard !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return source
        }

        return source.filter { $0.friendName.localizedCaseInsensitiveContains(searchText) }
    }

    private var canCreate: Bool {
        !groupName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !selectedFriendIds.isEmpty
            && !isCreating
    }

    var body: some View {
        ZStack {
            ChatTheme.Color.backgroundGradient.ignoresSafeArea()

            VStack(spacing: ChatTheme.Space.medium) {
                topBar
                identityPanel
                ChatSearchSurface(searchText: $searchText)
                membersHeader

                if !selectedFriendIds.isEmpty {
                    selectedStrip
                }

                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: ChatTheme.Space.small) {
                        ForEach(filteredFriends) { friend in
                            friendSelector(friend)
                        }
                    }
                    .padding(.bottom, 82)
                }
            }
            .padding(.horizontal, ChatTheme.Space.large)
            .padding(.top, ChatTheme.Space.medium)

            VStack {
                Spacer()
                createButton
                    .padding(.horizontal, ChatTheme.Space.large)
                    .padding(.bottom, ChatTheme.Space.large)
            }
        }
        .navigationBarHidden(true)
        .onChange(of: selectedGroupPhoto) { item in
            Task {
                groupPhotoData = try? await item?.loadTransferable(type: Data.self)
            }
        }
    }

    private var topBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Create Group")
                    .font(ChatTheme.Typography.titleMedium)
                    .foregroundStyle(ChatTheme.Color.textPrimary)
                Text("Add members and launch a shared chat")
                    .font(ChatTheme.Typography.caption)
                    .foregroundStyle(ChatTheme.Color.textSecondary)
            }

            Spacer(minLength: 8)

            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(ChatTheme.Color.textPrimary)
                    .frame(width: 34, height: 34)
                    .background(ChatTheme.Color.elevatedSurface)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close")
        }
    }

    private var identityPanel: some View {
        VStack(spacing: ChatTheme.Space.small) {
            PhotosPicker(selection: $selectedGroupPhoto, matching: .images) {
                HStack(spacing: ChatTheme.Space.small) {
                    if let data = groupPhotoData, let image = UIImage(data: data) {
                        Image(uiImage: image)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: 50, height: 50)
                            .clipShape(Circle())
                    } else {
                        Circle()
                            .fill(ChatTheme.Color.elevatedSurface)
                            .frame(width: 50, height: 50)
                            .overlay(Image(systemName: "camera.fill").foregroundStyle(ChatTheme.Color.textSecondary))
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Group Photo")
                            .font(ChatTheme.Typography.bodyStrong)
                            .foregroundStyle(ChatTheme.Color.textPrimary)
                        Text("Optional")
                            .font(ChatTheme.Typography.caption)
                            .foregroundStyle(ChatTheme.Color.textSecondary)
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(ChatTheme.Color.textSecondary)
                }
            }
            .buttonStyle(.plain)

            TextField("Group name", text: $groupName)
                .font(ChatTheme.Typography.body)
                .textInputAutocapitalization(.words)
                .padding(.horizontal, ChatTheme.Space.medium)
                .frame(height: 46)
                .background(ChatTheme.Color.elevatedSurface)
                .clipShape(RoundedRectangle(cornerRadius: ChatTheme.Radius.field, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: ChatTheme.Radius.field, style: .continuous)
                        .stroke(ChatTheme.Color.separator, lineWidth: 1)
                }
        }
        .padding(ChatTheme.Space.medium)
        .background(ChatTheme.Color.surface)
        .clipShape(RoundedRectangle(cornerRadius: ChatTheme.Radius.card, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: ChatTheme.Radius.card, style: .continuous)
                .stroke(ChatTheme.Color.separator, lineWidth: 1)
        }
    }

    private var selectedStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: ChatTheme.Space.xSmall) {
                ForEach(Array(selectedFriendIds), id: \.self) { id in
                    if let friend = friendsViewModel.friends.first(where: { $0.friendId == id }) {
                        Button {
                            selectedFriendIds.remove(friend.friendId)
                        } label: {
                            HStack(spacing: 4) {
                                Text(friend.friendName.components(separatedBy: " ").first ?? friend.friendName)
                                Image(systemName: "xmark.circle.fill")
                            }
                            .font(ChatTheme.Typography.captionStrong)
                            .foregroundStyle(ChatTheme.Color.textPrimary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(ChatTheme.Color.elevatedSurface)
                            .overlay {
                                Capsule(style: .continuous)
                                    .stroke(ChatTheme.Color.separator, lineWidth: 1)
                            }
                            .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var membersHeader: some View {
        HStack {
            Text("Select Members")
                .font(ChatTheme.Typography.captionStrong)
                .foregroundStyle(ChatTheme.Color.textSecondary)
            Spacer()
            Text("\(selectedFriendIds.count) selected")
                .font(ChatTheme.Typography.metaCompact)
                .foregroundStyle(ChatTheme.Color.textSecondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(ChatTheme.Color.elevatedSurface)
                .clipShape(Capsule())
        }
    }

    private func friendSelector(_ friend: Friendship) -> some View {
        Button {
            if selectedFriendIds.contains(friend.friendId) {
                selectedFriendIds.remove(friend.friendId)
            } else {
                selectedFriendIds.insert(friend.friendId)
            }
        } label: {
            HStack(spacing: ChatTheme.Space.small) {
                avatar(for: friend)

                Text(friend.friendName)
                    .font(ChatTheme.Typography.body)
                    .foregroundStyle(ChatTheme.Color.textPrimary)

                Spacer()

                Image(systemName: selectedFriendIds.contains(friend.friendId) ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(selectedFriendIds.contains(friend.friendId) ? ChatTheme.Color.accent : ChatTheme.Color.textSecondary)
                    .font(.system(size: 22, weight: .semibold))
            }
            .padding(.horizontal, ChatTheme.Space.medium)
            .padding(.vertical, ChatTheme.Space.small)
            .background(ChatTheme.Color.surface)
            .clipShape(RoundedRectangle(cornerRadius: ChatTheme.Radius.card, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: ChatTheme.Radius.card, style: .continuous)
                    .stroke(ChatTheme.Color.separator, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
    }

    private var createButton: some View {
        Button {
            createGroup()
        } label: {
            HStack {
                Text(isCreating ? "Creating..." : "Create Group")
                    .font(ChatTheme.Typography.button)
                Spacer()
                Text("\(selectedFriendIds.count)")
                    .font(ChatTheme.Typography.captionStrong)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.white.opacity(0.2))
                    .clipShape(Capsule())
            }
            .foregroundStyle(.white)
            .padding(.horizontal, ChatTheme.Space.large)
            .frame(height: 52)
            .background(canCreate ? ChatTheme.Color.accent : ChatTheme.Color.badgeNeutral)
            .clipShape(RoundedRectangle(cornerRadius: ChatTheme.Radius.field, style: .continuous))
            .shadow(color: canCreate ? .black.opacity(0.14) : .clear, radius: 8, y: 4)
        }
        .disabled(!canCreate)
    }

    private func avatar(for friend: Friendship) -> some View {
        Group {
            if let imageUrl = friend.friendImageUrl,
               let url = URL(string: imageUrl),
               !imageUrl.isEmpty {
                CachedAsyncImage(url: url) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    Circle().fill(ChatTheme.Color.elevatedSurface)
                }
            } else {
                Circle()
                    .fill(ChatTheme.Color.elevatedSurface)
                    .overlay(
                        Text(friend.friendName.prefix(1).uppercased())
                            .font(ChatTheme.Typography.bodyStrong)
                            .foregroundStyle(ChatTheme.Color.textSecondary)
                    )
            }
        }
        .frame(width: 46, height: 46)
        .clipShape(Circle())
    }

    private func createGroup() {
        guard let currentUserId = chatRepository.currentUserId, canCreate else { return }
        isCreating = true

        Task {
            do {
                var uploadedImage: String?
                if let groupPhotoData {
                    uploadedImage = try? await StorageRepository().uploadImage(data: groupPhotoData, folder: "group_images")
                }

                let chatId = try await chatRepository.createGroupChat(
                    creatorId: currentUserId,
                    participantIds: Array(selectedFriendIds),
                    groupName: groupName.trimmingCharacters(in: .whitespacesAndNewlines),
                    groupImage: uploadedImage
                )

                await MainActor.run {
                    isCreating = false
                    onGroupCreated(chatId)
                    dismiss()
                }
            } catch {
                await MainActor.run { isCreating = false }
                print("Error creating group: \(error)")
            }
        }
    }
}
