import SwiftUI

struct NewChatView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var friendsViewModel: FriendsViewModel
    @ObservedObject var chatRepository: ChatRepository

    var onChatSelected: (String, Friendship) -> Void

    @State private var searchText = ""
    @State private var showNewGroup = false
    @State private var isStartingChat = false

    private var filteredFriends: [Friendship] {
        let source = friendsViewModel.friends.sorted {
            $0.friendName.localizedCaseInsensitiveCompare($1.friendName) == .orderedAscending
        }

        guard !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return source
        }

        return source.filter { $0.friendName.localizedCaseInsensitiveContains(searchText) }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                ChatTheme.Color.backgroundGradient.ignoresSafeArea()

                VStack(spacing: ChatTheme.Space.medium) {
                    topBar

                    ChatSearchSurface(searchText: $searchText)

                    composeCard

                    sectionHeader

                    if filteredFriends.isEmpty {
                        ContentUnavailableView.search(text: searchText)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        ScrollView(showsIndicators: false) {
                            LazyVStack(spacing: ChatTheme.Space.small) {
                                ForEach(filteredFriends) { friend in
                                    Button {
                                        startDirectChat(with: friend)
                                    } label: {
                                        HStack(spacing: ChatTheme.Space.small) {
                                            avatar(for: friend)

                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(friend.friendName)
                                                    .font(ChatTheme.Typography.bodyStrong)
                                                    .foregroundStyle(ChatTheme.Color.textPrimary)
                                                    .lineLimit(1)
                                                Text("Tap to start direct chat")
                                                    .font(ChatTheme.Typography.caption)
                                                    .foregroundStyle(ChatTheme.Color.textSecondary)
                                            }

                                            Spacer(minLength: 8)

                                            ZStack {
                                                Circle()
                                                    .fill(ChatTheme.Color.elevatedSurface)
                                                    .frame(width: 28, height: 28)
                                                Image(systemName: "chevron.right")
                                                    .font(.system(size: 11, weight: .bold))
                                                    .foregroundStyle(ChatTheme.Color.textSecondary)
                                            }
                                        }
                                        .padding(.horizontal, ChatTheme.Space.medium)
                                        .padding(.vertical, ChatTheme.Space.medium)
                                        .background(ChatTheme.Color.surface)
                                        .clipShape(RoundedRectangle(cornerRadius: ChatTheme.Radius.card, style: .continuous))
                                        .overlay {
                                            RoundedRectangle(cornerRadius: ChatTheme.Radius.card, style: .continuous)
                                                .stroke(ChatTheme.Color.separator, lineWidth: 1)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.bottom, 80)
                        }
                    }
                }
                .padding(.horizontal, ChatTheme.Space.large)
                .padding(.top, ChatTheme.Space.medium)
            }
            .navigationBarHidden(true)
            .navigationDestination(isPresented: $showNewGroup) {
                NewGroupView(
                    friendsViewModel: friendsViewModel,
                    chatRepository: chatRepository,
                    onGroupCreated: { chatId in
                        let pseudoFriend = Friendship(
                            id: chatId,
                            userId: "",
                            friendId: "",
                            friendName: "Group",
                            friendImageUrl: nil,
                            friendCollegeId: nil
                        )
                        onChatSelected(chatId, pseudoFriend)
                        dismiss()
                    }
                )
            }
        }
    }

    private var topBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("New Conversation")
                    .font(ChatTheme.Typography.titleMedium)
                    .foregroundStyle(ChatTheme.Color.textPrimary)
                Text("Start a direct chat or create a group")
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

    private var composeCard: some View {
        HStack(spacing: 10) {
            ComposeLauncher(title: "Create Group", subtitle: "Add members and start") {
                showNewGroup = true
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var sectionHeader: some View {
        HStack {
            Text("People")
                .font(ChatTheme.Typography.captionStrong)
                .foregroundStyle(ChatTheme.Color.textSecondary)
            Spacer()
            Text("\(filteredFriends.count)")
                .font(ChatTheme.Typography.metaCompact)
                .foregroundStyle(ChatTheme.Color.textSecondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(ChatTheme.Color.elevatedSurface)
                .clipShape(Capsule())
        }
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
        .frame(width: 48, height: 48)
        .clipShape(Circle())
    }

    private func startDirectChat(with friend: Friendship) {
        Task {
            do {
                guard let currentUserId = chatRepository.currentUserId else { return }
                await MainActor.run { isStartingChat = true }
                let chatId = try await chatRepository.findOrCreateDirectChat(
                    currentUserId: currentUserId,
                    otherUserId: friend.friendId
                )

                await MainActor.run {
                    isStartingChat = false
                    onChatSelected(chatId, friend)
                    dismiss()
                }
            } catch {
                await MainActor.run { isStartingChat = false }
                print("Error creating direct chat: \(error)")
            }
        }
    }
}
