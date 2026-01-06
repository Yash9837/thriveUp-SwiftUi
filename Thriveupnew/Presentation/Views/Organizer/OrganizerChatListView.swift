//
//  OrganizerChatListView.swift
//  ThriveUp
//
//  Compact Chat List for Organizer Dashboard
//

import SwiftUI
import FirebaseFirestore

struct OrganizerChatListView: View {
    @StateObject private var chatRepository = ChatRepository()
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var searchText = ""
    @State private var animateEntry = false
    
    @State private var selectedTab = 0 // 0: Messages, 1: Groups
    
    var filteredChats: [ChatModel] {
        let chats = chatRepository.chats.filter { chat in
            if selectedTab == 0 {
                return chat.type != "group"
            } else {
                return chat.type == "group"
            }
        }
        
        if searchText.isEmpty {
            return chats
        }
        return chats.filter { chat in
            let lastMsg = chat.lastMessage ?? ""
            let name = chat.type == "group" ? (chat.groupName ?? "") : chat.otherParticipantName(currentUserId: authViewModel.currentUser?.id ?? "")
            return lastMsg.lowercased().contains(searchText.lowercased()) || name.lowercased().contains(searchText.lowercased())
        }
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Search Bar (Organizer Style)
                HStack {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.gray.opacity(0.7))
                    
                    TextField("Search messages...", text: $searchText)
                    
                    if !searchText.isEmpty {
                        Button { searchText = "" } label: {
                            Image(systemName: "xmark.circle.fill").foregroundStyle(.gray)
                        }
                    }
                }
                .padding(14)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .shadow(color: Color.black.opacity(0.04), radius: 6, x: 0, y: 3)
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
                
                // Filter Toggle
                Picker("Filter", selection: $selectedTab) {
                    Text("Messages").tag(0)
                    Text("Groups").tag(1)
                }
                .pickerStyle(SegmentedPickerStyle())
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                
                if filteredChats.isEmpty {
                    // Empty State
                    VStack(spacing: 16) {
                        Image(systemName: "bubble.left.and.bubble.right.fill")
                            .font(.system(size: 44))
                            .foregroundStyle(.gray.opacity(0.3))
                        Text("No messages yet")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.gray.opacity(0.7))
                    }
                    .padding(.top, 60)
                } else {
                    // List
                    LazyVStack(spacing: 12) {
                        ForEach(filteredChats) { chat in
                            NavigationLink(destination: chatDetailView(chat: chat)) {
                                OrganizerChatRow(chat: chat, currentUserId: authViewModel.currentUser?.id ?? "")
                            }
                            .buttonStyle(PlainButtonStyle())
                            .contextMenu {
                                Button(role: .destructive) {
                                    Task {
                                        await deleteChat(chat)
                                    }
                                } label: {
                                    Label("Delete Chat", systemImage: "trash")
                                }
                            }
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 100)
                }
                Spacer()
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Messages")
            .navigationBarHidden(true)
        }
        .onAppear {
            loadChats()
            withAnimation {
                animateEntry = true
            }
        }
    }
    
    private func loadChats() {
        guard let userId = authViewModel.currentUser?.id else { return }
        Task {
            do {
                chatRepository.chats = try await chatRepository.fetchUserChats(userId: userId)
            } catch {
                print("Error loading chats: \(error)")
            }
        }
    }
    
    private func chatDetailView(chat: ChatModel) -> some View {
        let currentUserId = authViewModel.currentUser?.id ?? ""
        if chat.type == "group" {
            return ChatDetailView(
                chatId: chat.id,
                otherUserId: "", // Not used for groups
                otherUserName: chat.groupName ?? "Group Chat",
                otherUserAvatarUrl: chat.groupImageURL // Or nil
            )
        } else {
            let otherUserId = chat.participantIds.first(where: { $0 != currentUserId }) ?? ""
            
            return ChatDetailView(
                chatId: chat.id,
                otherUserId: otherUserId,
                otherUserName: chat.otherParticipantName(currentUserId: currentUserId),
                otherUserAvatarUrl: nil
            )
        }
    }
    
    private func deleteChat(_ chat: ChatModel) async {
        do {
            try await chatRepository.deleteChat(chatId: chat.id)
            // Local update if needed, but repository is ObservableObject so it might auto-update if observed correctly.
            // But we're observing `chatRepository.chats` which is @Published.
            // Let's re-fetch to be safe or remove locally.
            if let index = chatRepository.chats.firstIndex(where: { $0.id == chat.id }) {
                withAnimation {
                    chatRepository.chats.remove(at: index)
                }
            }
            // Haptic
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.success)
        } catch {
            print("Error deleting chat: \(error)")
        }
    }
}

// Simplified Row for Organization
struct OrganizerChatRow: View {
    let chat: ChatModel
    let currentUserId: String
    @State private var otherUserName: String = "Loading..."
    @State private var otherUserImageUrl: String?
    
    var hasUnread: Bool { chat.unreadCount > 0 }
    
    var body: some View {
        HStack(spacing: 14) {
             // Avatar
             ZStack {
                if let imageUrl = otherUserImageUrl, !imageUrl.isEmpty {
                    AsyncImage(url: URL(string: imageUrl)) { image in
                        image
                            .resizable()
                            .scaledToFill()
                            .frame(width: 50, height: 50)
                            .clipShape(Circle())
                    } placeholder: {
                        Circle().fill(Color.gray.opacity(0.1)).frame(width: 50, height: 50)
                    }
                } else if chat.type == "group" {
                    Circle().fill(Color.blue.opacity(0.1)).frame(width: 50, height: 50)
                    Image(systemName: "person.3.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(Color.blue)
                } else {
                    Circle().fill(Color.thriveOrange.opacity(0.1)).frame(width: 50, height: 50)
                    Text(otherUserName.prefix(1).uppercased())
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(Color.thriveOrange)
                }
            }
            .overlay(alignment: .bottomTrailing) {
                 if hasUnread {
                     Circle()
                         .stroke(Color.white, lineWidth: 2)
                         .background(Circle().fill(Color.thriveOrange))
                         .frame(width: 12, height: 12)
                 }
            }
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(otherUserName)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.primary)
                    Spacer()
                    if let date = chat.lastMessageTime {
                        Text(date.formatted(date: .omitted, time: .shortened))
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                }
                
                Text(chat.lastMessage ?? "Start chatting")
                    .font(.system(size: 14, weight: hasUnread ? .semibold : .regular))
                    .foregroundStyle(hasUnread ? .primary : .secondary)
                    .lineLimit(1)
            }
        }
        .padding(16)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: Color.black.opacity(0.04), radius: 6, x: 0, y: 3)
        .task { await loadOtherUserInfo() }
    }
    


    private func loadOtherUserInfo() async {
        // First try to get name from chat model
        let nameFromChat = chat.otherParticipantName(currentUserId: currentUserId)
        
        if nameFromChat != "Unknown" {
            otherUserName = nameFromChat
            // Even if name is known, we might need the image if it's not in the chat model
             // Note: ChatModel doesn't seem to have participant images, so we should fetch unless we have a caching strategy.
             // For now, let's fetch if we default to name only or if we want to be sure.
             // But to follow the pattern:
        }
        
        if chat.type == "group" {
            otherUserName = chat.groupName ?? "Group Chat"
            otherUserImageUrl = chat.groupImageURL
            return
        }
        
        // If chat doesn't have names OR we want the image, fetch from Firestore
        // Optimize: If we have name but no image, maybe we just fetch image?
        // For robustness, let's fetch the latest user profile.
        
        guard let otherUserId = chat.participantIds.first(where: { $0 != currentUserId }) else {
            otherUserName = "Unknown"
            return
        }
        
        do {
            let db = Firestore.firestore()
            let userDoc = try await db.collection("users").document(otherUserId).getDocument()
            
            if let data = userDoc.data() {
                await MainActor.run {
                    otherUserName = data["name"] as? String ?? "Unknown User"
                    otherUserImageUrl = data["profileImageURL"] as? String
                }
            }
        } catch {
            print("❌ Error fetching user info: \(error)")
            // Fallback to what we have
            if nameFromChat != "Unknown" {
                 otherUserName = nameFromChat
            } else {
                otherUserName = "Unknown"
            }
        }
    }
}
