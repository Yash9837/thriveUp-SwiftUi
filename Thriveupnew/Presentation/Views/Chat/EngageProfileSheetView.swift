import SwiftUI
import FirebaseFirestore

struct EngageProfileSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var authViewModel: AuthViewModel

    let userId: String
    let userName: String
    let userImageUrl: String?

    @StateObject private var chatRepository = ChatRepository()
    @State private var userBio: String = ""
    @State private var mutualEventsCount: Int = 0
    @State private var isBlocked = false
    @State private var showBlockAlert = false
    @State private var showUnblockAlert = false

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: ChatTheme.Space.large) {
                    avatar

                    VStack(spacing: ChatTheme.Space.xxSmall) {
                        Text(userName)
                            .font(.system(size: 30, weight: .bold))
                            .foregroundStyle(ChatTheme.Color.textPrimary)
                            .multilineTextAlignment(.center)

                        if !userBio.isEmpty {
                            Text(userBio)
                                .font(ChatTheme.Typography.body)
                                .foregroundStyle(ChatTheme.Color.textSecondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, ChatTheme.Space.large)
                        }
                    }

                    VStack(spacing: 0) {
                        infoRow(icon: "calendar", title: "Mutual events", value: "\(mutualEventsCount)")
                        Divider().padding(.leading, 48)
                        infoRow(icon: "person.crop.circle", title: "User ID", value: String(userId.prefix(8)).uppercased())
                    }
                    .background(ChatTheme.Color.elevatedSurface)
                    .clipShape(RoundedRectangle(cornerRadius: ChatTheme.Radius.card, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: ChatTheme.Radius.card, style: .continuous)
                            .stroke(ChatTheme.Color.separator, lineWidth: 1)
                    )

                    VStack(spacing: 0) {
                        Button {
                            if isBlocked {
                                showUnblockAlert = true
                            } else {
                                showBlockAlert = true
                            }
                        } label: {
                            HStack {
                                Image(systemName: isBlocked ? "person.badge.checkmark" : "hand.raised")
                                    .frame(width: 22)
                                Text(isBlocked ? "Unblock User" : "Block User")
                                Spacer()
                            }
                            .font(ChatTheme.Typography.body)
                            .foregroundStyle(isBlocked ? ChatTheme.Color.textPrimary : ChatTheme.Color.destructive)
                            .padding(ChatTheme.Space.medium)
                        }
                        .buttonStyle(.plain)

                        Divider().padding(.leading, 48)

                        Button {
                            // Hook for moderation/report surface
                        } label: {
                            HStack {
                                Image(systemName: "exclamationmark.bubble")
                                    .frame(width: 22)
                                Text("Report User")
                                Spacer()
                            }
                            .font(ChatTheme.Typography.body)
                            .foregroundStyle(ChatTheme.Color.destructive)
                            .padding(ChatTheme.Space.medium)
                        }
                        .buttonStyle(.plain)
                    }
                    .background(ChatTheme.Color.elevatedSurface)
                    .clipShape(RoundedRectangle(cornerRadius: ChatTheme.Radius.card, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: ChatTheme.Radius.card, style: .continuous)
                            .stroke(ChatTheme.Color.separator, lineWidth: 1)
                    )
                }
                .padding(ChatTheme.Space.large)
            }
            .background(ChatTheme.Color.background)
            .navigationTitle("Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") { dismiss() }
                }
            }
        }
        .task {
            await loadProfile()
        }
        .alert("Block User?", isPresented: $showBlockAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Block", role: .destructive) {
                Task { await blockUser() }
            }
        } message: {
            Text("This user will remain in your chat list, but messaging is disabled.")
        }
        .alert("Unblock User?", isPresented: $showUnblockAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Unblock") {
                Task { await unblockUser() }
            }
        }
    }

    private var avatar: some View {
        Group {
            if let userImageUrl, let url = URL(string: userImageUrl) {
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
                            .font(.system(size: 34, weight: .bold))
                            .foregroundStyle(ChatTheme.Color.textSecondary)
                    )
            }
        }
        .frame(width: 110, height: 110)
        .clipShape(Circle())
        .overlay(
            Circle().stroke(ChatTheme.Color.separator, lineWidth: 1)
        )
    }

    private func infoRow(icon: String, title: String, value: String) -> some View {
        HStack(spacing: ChatTheme.Space.small) {
            Image(systemName: icon)
                .foregroundStyle(ChatTheme.Color.textSecondary)
                .frame(width: 22)
            Text(title)
                .font(ChatTheme.Typography.body)
                .foregroundStyle(ChatTheme.Color.textPrimary)
            Spacer()
            Text(value)
                .font(ChatTheme.Typography.metadata)
                .foregroundStyle(ChatTheme.Color.textSecondary)
        }
        .padding(ChatTheme.Space.medium)
    }

    private func loadProfile() async {
        let db = Firestore.firestore()
        if let doc = try? await db.collection("users").document(userId).getDocument(), let data = doc.data() {
            await MainActor.run {
                userBio = (data["bio"] as? String) ?? (data["about"] as? String) ?? ""
            }
        }

        guard let currentUserId = authViewModel.currentUser?.id else { return }

        let myRegs = (try? await db.collection("registrations").whereField("uid", isEqualTo: currentUserId).getDocuments())?.documents ?? []
        let otherRegs = (try? await db.collection("registrations").whereField("uid", isEqualTo: userId).getDocuments())?.documents ?? []
        let myIds = Set(myRegs.compactMap { $0.data()["eventId"] as? String })
        let otherIds = Set(otherRegs.compactMap { $0.data()["eventId"] as? String })

        let blocked = (try? await chatRepository.fetchBlockedUsers(userId: currentUserId)) ?? []

        await MainActor.run {
            mutualEventsCount = myIds.intersection(otherIds).count
            isBlocked = blocked.contains(userId)
        }
    }

    private func blockUser() async {
        guard let currentUserId = authViewModel.currentUser?.id else { return }
        try? await chatRepository.blockUser(currentUserId: currentUserId, blockedUserId: userId)
        await MainActor.run {
            isBlocked = true
        }
    }

    private func unblockUser() async {
        guard let currentUserId = authViewModel.currentUser?.id else { return }
        try? await chatRepository.unblockUser(currentUserId: currentUserId, unblockedUserId: userId)
        await MainActor.run {
            isBlocked = false
        }
    }
}
