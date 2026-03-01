//
//  ChatListView.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import SwiftUI
import FirebaseFirestore

struct ChatListView: View {
    @StateObject private var chatRepository = ChatRepository()
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var searchText = ""
    
    var filteredChats: [ChatModel] {
        if searchText.isEmpty {
            return chatRepository.chats
        }
        return chatRepository.chats.filter { chat in
            let lastMsg = chat.lastMessage ?? ""
            return lastMsg.lowercased().contains(searchText.lowercased())
        }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(uiColor: .systemGroupedBackground)
                    .ignoresSafeArea()
                
                if chatRepository.chats.isEmpty {
                    // Empty State
                    VStack(spacing: 24) {
                        Spacer()
                        
                        ZStack {
                            Circle()
                                .fill(Color.thriveOrange.opacity(0.1))
                                .frame(width: 120, height: 120)
                            
                            Image(systemName: "bubble.left.and.bubble.right.fill")
                                .font(.system(size: 50))
                                .foregroundColor(.thriveOrange)
                        }
                        
                        VStack(spacing: 8) {
                            Text("No Conversations Yet")
                                .font(.system(size: 24, weight: .bold, design: .rounded))
                                .foregroundColor(.primary)
                            
                            Text("Join event groups or find friends\nto start chatting.")
                                .font(.system(size: 16, weight: .medium, design: .rounded))
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 40)
                        }
                        
                        Spacer()
                    }
                } else {
                    // Chat List
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            // Search Bar
                            HStack(spacing: 12) {
                                Image(systemName: "magnifyingglass")
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundColor(.secondary)
                                
                                TextField("Search conversations...", text: $searchText)
                                    .font(.system(size: 16, weight: .medium, design: .rounded))
                                
                                if !searchText.isEmpty {
                                    Button { searchText = "" } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .foregroundColor(.secondary)
                                    }
                                }
                            }
                            .padding(16)
                            .background(Color.white)
                            .cornerRadius(16)
                            .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            
                            // Chats
                            ForEach(filteredChats) { chat in
                                NavigationLink(destination: chatDetailView(chat: chat)) {
                                    ChatRowView(chat: chat, currentUserId: authViewModel.currentUser?.id ?? "")
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                            
                            // Bottom padding
                            Color.clear.frame(height: 100)
                        }
                    }
                }
            }
            .navigationTitle("Messages")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Menu {
                        Button {
                            migrateChats()
                        } label: {
                            Label("Refresh Names", systemImage: "arrow.clockwise")
                        }
                        
                        Button {
                            cleanupAllDuplicates()
                        } label: {
                            Label("Clean Duplicates", systemImage: "trash.circle")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(.thriveOrange)
                    }
                }
            }
            .onAppear {
                loadChats()
            }
        }
    }
    
    private func chatDetailView(chat: ChatModel) -> some View {
        let currentUserId = authViewModel.currentUser?.id ?? ""
        let otherUserId = chat.participantIds.first(where: { $0 != currentUserId }) ?? ""
        
        return ChatDetailScreenV2(
            chatId: chat.id,
            otherUserId: otherUserId,
            otherUserName: chat.otherParticipantName(currentUserId: currentUserId),
            otherUserAvatarUrl: nil
        )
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
    
    private func migrateChats() {
        print("🔄 Starting chat migration...")
        Task {
            for chat in chatRepository.chats {
                if chat.participantNames.isEmpty {
                    do {
                        try await chatRepository.updateChatWithParticipantNames(chatId: chat.id)
                    } catch {
                        print("❌ Error migrating chat \(chat.id): \(error)")
                    }
                }
            }
            print("✅ Migration complete! Reloading chats...")
            loadChats()
        }
    }
    
    private func cleanupAllDuplicates() {
        print("🧹 Starting duplicate cleanup...")
        guard let currentUserId = authViewModel.currentUser?.id else { return }
        
        Task {
            // Get all unique participant pairs
            var processedPairs = Set<String>()
            
            for chat in chatRepository.chats {
                if chat.participantIds.count == 2 {
                    let otherUserId = chat.participantIds.first(where: { $0 != currentUserId }) ?? ""
                    
                    // Create a sorted pair to avoid duplicates (e.g., "A-B" is same as "B-A")
                    let pairKey = [currentUserId, otherUserId].sorted().joined(separator: "-")
                    
                    if !processedPairs.contains(pairKey) && !otherUserId.isEmpty {
                        processedPairs.insert(pairKey)
                        
                        do {
                            try await chatRepository.cleanupDuplicateChats(
                                userId1: currentUserId,
                                userId2: otherUserId
                            )
                        } catch {
                            print("❌ Error cleaning duplicates for \(pairKey): \(error)")
                        }
                    }
                }
            }
            
            print("✅ Duplicate cleanup complete! Reloading chats...")
            await MainActor.run {
                loadChats()
            }
        }
    }
}

// MARK: - Chat Row View

// MARK: - Chat Row View

struct ChatRowView: View {
    let chat: ChatModel
    let currentUserId: String
    
    @State private var otherUserName: String = "Loading..."
    @State private var otherUserImageUrl: String?
    
    var hasUnreadMessages: Bool {
        chat.unreadCount > 0
    }
    
    var body: some View {
        HStack(spacing: 16) {
            // Avatar with Shadow
            ZStack {
                Circle()
                    .fill(Color.white)
                    .frame(width: 60, height: 60)
                    .shadow(color: Color.black.opacity(0.1), radius: 4, x: 0, y: 2)
                
                AsyncImage(url: URL(string: otherUserImageUrl ?? "")) { image in
                    image.resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    Image(systemName: "person.fill")
                        .font(.system(size: 24))
                        .foregroundColor(.gray.opacity(0.5))
                }
                .frame(width: 54, height: 54)
                .clipShape(Circle())
            }
            .overlay(alignment: .bottomTrailing) {
                // Online Status Indicator (Placeholder logic)
                Circle()
                    .fill(Color.green)
                    .frame(width: 14, height: 14)
                    .overlay(Circle().stroke(Color.white, lineWidth: 2))
                    .offset(x: -2, y: -2)
                    // Logic for online status can be added here
                    .opacity(0) // Hidden for now
            }
            
            // Content
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(otherUserName)
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                        .lineLimit(1)
                    
                    Spacer()
                    
                    Text(formattedDate)
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(.secondary)
                }
                
                HStack(alignment: .top) {
                    Text((chat.lastMessage ?? "").isEmpty ? "Start a conversation" : (chat.lastMessage ?? ""))
                        .font(.system(size: 14, weight: hasUnreadMessages ? .semibold : .regular, design: .rounded))
                        .foregroundColor(hasUnreadMessages ? .primary : .secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    
                    Spacer()
                    
                    if hasUnreadMessages {
                        Text("\(chat.unreadCount)")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 6)
                            .frame(height: 22)
                            .frame(minWidth: 22)
                            .background(
                                Capsule()
                                    .fill(Color.thriveOrange)
                                    .shadow(color: Color.thriveOrange.opacity(0.4), radius: 4, x: 0, y: 2)
                            )
                    }
                }
            }
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 4)
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
        .task {
            await loadOtherUserInfo()
        }
    }
    
    private func loadOtherUserInfo() async {
        // First try to get name from chat model
        let nameFromChat = chat.otherParticipantName(currentUserId: currentUserId)
        
        if nameFromChat != "Unknown" {
            otherUserName = nameFromChat
            return
        }
        
        // If chat doesn't have names, fetch from Firestore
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
            otherUserName = "Unknown"
        }
    }
    
    private var formattedDate: String {
        guard let date = chat.lastMessageTime else { return "" }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

#Preview {
    ChatListView()
        .environmentObject(AuthViewModel())
}
