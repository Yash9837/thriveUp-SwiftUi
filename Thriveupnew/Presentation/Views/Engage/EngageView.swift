//
//  EngageView.swift
//  ThriveUp
//
//  Created on 12/22/25.
//

import SwiftUI
import FirebaseFirestore

struct EngageView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var chatRepository = ChatRepository()
    @StateObject private var friendsViewModel = FriendsViewModel()
    
    @State private var selectedSegment = 0
    @State private var searchText = ""
    @State private var showChat = false
    @State private var showNewChat = false
    @State private var selectedChatId: String?
    @State private var selectedFriend: Friendship?
    @State private var selectedChat: ChatModel? // Added: To handle generic chat navigation (Group & Direct)
    @State private var isCleaningDuplicates = false
    @State private var showCleanupAlert = false
    @State private var cleanupMessage = ""
    @State private var personalSubTab = 0


    @Namespace private var animationNamespace
    @FocusState private var isSearchFocused: Bool
    
    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                // Background
                Color(uiColor: .systemGroupedBackground)
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // MARK: - 1. Custom Header & Filter Row
                    VStack(spacing: 16) {
                        // Header Row
                        HStack(alignment: .center) {
                            Text("Engage")
                                .font(.system(size: 38, weight: .heavy, design: .rounded))
                                .foregroundStyle(Color.primary)
                                .tracking(-1)
                            
                            Spacer()
                            
                                    // New Chat Button - Show only on Personal tab
                            if selectedSegment == 0 {
                                Button {
                                    showNewChat = true
                                } label: {
                                    Image(systemName: "plus")
                                        .font(.system(size: 20, weight: .semibold))
                                        .foregroundStyle(.white)
                                        .frame(width: 44, height: 44)
                                        .background(Color.thriveOrange)
                                        .clipShape(Circle())
                                }
                                .transition(.scale.combined(with: .opacity))
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 12)
                        .background(Color.white)
                        
                        // MARK: - Filter Segments (Personal / Events)
                        HStack(spacing: 0) {
                            ForEach(["Personal", "Events"], id: \.self) { tab in
                                let index = ["Personal", "Events"].firstIndex(of: tab) ?? 0
                                let isSelected = selectedSegment == index
                                
                                Button {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                        selectedSegment = index
                                    }
                                } label: {
                                    Text(tab)
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundStyle(isSelected ? .white : .primary.opacity(0.6))
                                        .frame(height: 38)
                                        .frame(maxWidth: .infinity)
                                        .background(
                                            ZStack {
                                                if isSelected {
                                                    Capsule()
                                                        .fill(Color.thriveOrange)
                                                        .matchedGeometryEffect(id: "ActiveMainTab", in: animationNamespace)
                                                }
                                            }
                                        )
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                        .padding(4)
                        .background(Capsule().fill(Color.white))
                        .shadow(color: Color.black.opacity(0.05), radius: 10, y: 5)
                        .padding(.horizontal, 20)
                        .padding(.bottom, 10)
                        
                        // MARK: - Personal Tab Sub-Header (Single Row: Search + Filter)
                        HStack(spacing: 12) {
                            // Search Bar
                            HStack(spacing: 8) {
                                Image(systemName: "magnifyingglass")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(Color.secondary)
                                
                                TextField("Search chats...", text: $searchText)
                                    .font(.system(size: 16, weight: .medium))
                                    .focused($isSearchFocused)
                                
                                if !searchText.isEmpty {
                                    Button { searchText = "" } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .foregroundStyle(Color.secondary)
                                    }
                                }
                            }
                            .padding(.horizontal, 16)
                            .frame(height: 46)
                            .background(Color.white)
                            .clipShape(Capsule())
                            .shadow(color: Color.black.opacity(0.05), radius: 10, y: 5)
                            
                            // Filter Menu Button
                            Menu {
                                Button { personalSubTab = 0 } label: {
                                    Label("All Chats", systemImage: personalSubTab == 0 ? "checkmark" : "")
                                }
                                Button { personalSubTab = 1 } label: {
                                    Label("Direct Messages", systemImage: personalSubTab == 1 ? "checkmark" : "")
                                }
                                Button { personalSubTab = 2 } label: {
                                    Label("Groups", systemImage: personalSubTab == 2 ? "checkmark" : "")
                                }
                            } label: {
                                ZStack {
                                    Circle()
                                        .fill(personalSubTab == 0 ? Color.white : Color.thriveOrange)
                                        .frame(width: 46, height: 46)
                                    
                                    Image(systemName: "line.3.horizontal.decrease.circle")
                                        .font(.system(size: 20, weight: .semibold))
                                        .foregroundStyle(personalSubTab == 0 ? Color.primary : .white)
                                }
                                .shadow(color: Color.black.opacity(0.05), radius: 10, y: 5)
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 10)
                        .zIndex(9)
                        
                        // MARK: - Content Views
                        ZStack {
                            Color(uiColor: .systemGroupedBackground).ignoresSafeArea()
                            
                            if selectedSegment == 0 {
                                chatsView
                                    .transition(.opacity)
                            } else {
                                eventsList
                                    .transition(.opacity)
                            }
                        }
                    }
                }
            }
            .navigationBarHidden(true)
            
            // Destinations/Sheets
            .sheet(isPresented: $showNewChat) {
                if selectedSegment == 0 {
                    NewChatView(
                        friendsViewModel: friendsViewModel,
                        chatRepository: chatRepository,
                        onChatSelected: { chatId, friend in
                            // For new chat flow, reset selectedChat (model) as we rely on friend details first
                            selectedChat = nil 
                            selectedChatId = chatId
                            selectedFriend = friend
                            showChat = true
                        }
                    )
                }
            }
            .navigationDestination(isPresented: $showChat) {
                // Priority to selectedChat model (Works for Groups & Existing DMs)
                if let chat = selectedChat {
                    chatDetailView(chat: chat)
                } 
                // Fallback for New Chat flow (where we might not have a full ChatModel yet, just ID + Friend)
                else if let chatId = selectedChatId, let friend = selectedFriend {
                    ChatDetailView(
                        chatId: chatId,
                        otherUserId: friend.friendId,
                        otherUserName: friend.friendName,
                        otherUserAvatarUrl: friend.friendImageUrl
                    )
                }
            }
            .onAppear { loadData() }
            .onDisappear { friendsViewModel.stopListening() }
            
            // Loading Overlay
            .overlay {
                if isCleaningDuplicates {
                    ZStack {
                        Color.black.opacity(0.6).ignoresSafeArea()
                        VStack(spacing: 16) {
                            ProgressView().tint(.white).scaleEffect(1.2)
                            Text("Cleaning Up...").font(.headline).foregroundStyle(.white)
                        }
                    }
                }
            }
            .alert("Status", isPresented: $showCleanupAlert) {
                Button("OK", role: .cancel) { }
            } message: { Text(cleanupMessage) }
        }
    }
    
    // MARK: - Chats View
    
    private var chatsView: some View {
        ZStack {
            Color(uiColor: .systemGroupedBackground)
                .ignoresSafeArea()
            
            if chatRepository.chats.isEmpty {
                VStack(spacing: 24) {
                    Spacer()
                    // Empty State ...
                    Text("No Chats Yet").font(.headline).foregroundStyle(.secondary)
                    Spacer()
                }
            } else {
                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: 0) { // Removed spacing
                        // Chats List
                        if filteredChats.isEmpty {
                            ContentUnavailableView.search(text: searchText)
                                .padding(.top, 60)
                        } else {
                            // Spacer for header
                            Color.clear.frame(height: 10)
                            
                            ForEach(filteredChats) { chat in
                                Button {
                                    // Use ChatModel driven navigation
                                    selectedChat = chat
                                    selectedFriend = nil // Clear friend to ensure priority logic
                                    showChat = true
                                } label: {
                                    PremiumChatRow(chat: chat, currentUserId: authViewModel.currentUser?.id ?? "")
                                }
                                .buttonStyle(PlainButtonStyle()) // Changed to plain for list feel
                                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                    Button(role: .destructive) {
                                        Task {
                                            try? await chatRepository.deleteChat(chatId: chat.id, userId: authViewModel.currentUser?.id ?? "")
                                            refreshChats()
                                        }
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                    
                                    Button {
                                        Task {
                                            try? await chatRepository.muteChat(chatId: chat.id, userId: authViewModel.currentUser?.id ?? "", isMuted: true)
                                        }
                                    } label: {
                                        Label("Mute", systemImage: "bell.slash")
                                    }
                                    .tint(.orange)
                                }
                                .contextMenu {
                                    Button(role: .destructive) {
                                        Task {
                                            try? await chatRepository.deleteChat(chatId: chat.id, userId: authViewModel.currentUser?.id ?? "")
                                            refreshChats()
                                        }
                                    } label: {
                                        Label("Delete Chat", systemImage: "trash")
                                    }
                                    
                                    Button {
                                        Task {
                                            let currentUserId = authViewModel.currentUser?.id ?? ""
                                            let otherUserId = chat.participantIds.first(where: { $0 != currentUserId }) ?? ""
                                            try? await chatRepository.blockUser(currentUserId: currentUserId, blockedUserId: otherUserId)
                                        }
                                    } label: {
                                        Label("Block User", systemImage: "hand.raised.fill")
                                    }
                                }
                                
                                Divider().padding(.leading, 80) // List separator
                            }
                        }
                        
                        // Sent Requests Section (from friend's changes)
                        if !friendsViewModel.sentRequests.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Sent Requests (\(friendsViewModel.sentRequests.count))")
                                    .font(.system(size: 18, weight: .bold, design: .rounded))
                                    .padding(.horizontal, 16)
                                    .padding(.top, 20)
                                
                                ForEach(friendsViewModel.sentRequests) { request in
                                    SentRequestRow(
                                        request: request,
                                        onCancel: {
                                            guard let currentUserId = authViewModel.currentUser?.id else { return }
                                            Task {
                                                await friendsViewModel.cancelFriendRequest(requestId: request.id, currentUserId: currentUserId)
                                            }
                                        },
                                        viewModel: friendsViewModel
                                    )
                                    Divider().padding(.leading, 16)
                                }
                            }
                            //Removed horizontal padding for full bleed
                        }
                        
                        // Bottom Padding
                        Color.clear.frame(height: 100)
                    }
                }
            }
        }
    }
    
    // MARK: - Events List View
    private var eventsList: some View {
        let baseEventChats = chatRepository.chats.filter { $0.type == "group" }
        let eventChats: [ChatModel] = searchText.isEmpty ? baseEventChats : baseEventChats.filter { chat in
             let lastMsg = chat.lastMessage ?? ""
             return lastMsg.lowercased().contains(searchText.lowercased()) ||
                    (chat.groupName ?? "").lowercased().contains(searchText.lowercased())
        }
        
        return ZStack {
            Color(uiColor: .systemGroupedBackground).ignoresSafeArea()
            
            if eventChats.isEmpty {
                if searchText.isEmpty {
                     VStack(spacing: 16) {
                         Image(systemName: "person.3.fill")
                             .font(.system(size: 44))
                             .foregroundStyle(.gray.opacity(0.3))
                         Text("No Event Groups")
                             .font(.headline)
                             .foregroundStyle(.gray)
                         Text("Register for events to join their groups!")
                             .font(.subheadline)
                             .foregroundStyle(.secondary)
                     }
                } else {
                    ContentUnavailableView.search(text: searchText)
                }
            } else {
                ScrollView(showsIndicators: false) {
                     LazyVStack(spacing: 0) {
                         Color.clear.frame(height: 10)
                         
                         ForEach(eventChats) { chat in
                             Button {
                                 // Use ChatModel driven navigation for Groups
                                 selectedChat = chat
                                 selectedFriend = nil
                                 showChat = true
                             } label: {
                                 PremiumChatRow(chat: chat, currentUserId: authViewModel.currentUser?.id ?? "")
                             }
                             .buttonStyle(PlainButtonStyle())
                             
                             Divider().padding(.leading, 80)
                        }
                        
                         Color.clear.frame(height: 100)
                     }
                }
            }
        }
    }
    
    // MARK: - Premium Chat Row
    struct PremiumChatRow: View {
        let chat: ChatModel
        let currentUserId: String
        
        @State private var otherUserImageUrl: String?
        @State private var isLoadingAvatar = true
        
        private var otherUserId: String {
            chat.participantIds.first(where: { $0 != currentUserId }) ?? ""
        }
        
        private var hasUnreadMessages: Bool {
            return chat.unreadCount > 0
        }
        
        // Gradient ring for unread
        private var gradientRing: AngularGradient {
            AngularGradient(gradient: Gradient(colors: [.red, .orange, .pink, .purple, .blue, .red]), center: .center)
        }
        
        var body: some View {
            HStack(spacing: 16) {
                // Avatar with Gradient Ring for unread
                ZStack {
                    if hasUnreadMessages {
                        Circle()
                            .strokeBorder(gradientRing, lineWidth: 3)
                            .frame(width: 60, height: 60)
                    }
                    
                    if let imageUrl = otherUserImageUrl, let url = URL(string: imageUrl) {
                        CachedAsyncImage(url: url) { image in
                            image.resizable().aspectRatio(contentMode: .fill)
                        } placeholder: {
                            avatarPlaceholder
                        }
                        .frame(width: 50, height: 50)
                        .clipShape(Circle())
                    } else {
                        avatarPlaceholder
                    }
                }
                
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(chat.type == "group" ? (chat.groupName ?? "Group") : chat.otherParticipantName(currentUserId: currentUserId))
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(Color.primary)
                        
                        Spacer()
                        
                        if let time = chat.lastMessageTime {
                            Text(timeAgo(from: time))
                                .font(.system(size: 12, weight: .regular))
                                .foregroundStyle(hasUnreadMessages ? Color.thriveOrange : Color.secondary)
                        }
                    }
                    
                    HStack(alignment: .center) {
                        Text(chat.lastMessage ?? "Start a conversation ✨")
                            .font(.system(size: 14, weight: hasUnreadMessages ? .semibold : .regular))
                            .foregroundStyle(hasUnreadMessages ? Color.primary : Color.secondary)
                            .lineLimit(1)
                            .multilineTextAlignment(.leading)
                        
                        Spacer(minLength: 8)
                        
                        if hasUnreadMessages {
                            // Unread Indicator (Bubble Style like Chat Detail)
                            Text("\(chat.unreadCount)")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.thriveOrange)
                                .clipShape(Capsule())
                        } else {
                            // Chevron for normal state
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Color.gray.opacity(0.3))
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color.white) // Clean list background
            .contentShape(Rectangle()) // Full tap area
            .task {
                if chat.type == "group" {
                    self.otherUserImageUrl = chat.groupImageURL
                    self.isLoadingAvatar = false
                } else {
                    await loadUserImage()
                }
            }
        }
        
        private var avatarPlaceholder: some View {
            Circle()
            .fill(Color(uiColor: .systemGray6))
                .frame(width: 50, height: 50)
                .overlay(
                    Group {
                         if chat.type == "group" {
                             Image(systemName: "person.3.fill")
                                 .font(.system(size: 22))
                                 .foregroundStyle(.gray)
                         } else {
                             Text(chat.otherParticipantName(currentUserId: currentUserId).prefix(1).uppercased())
                                 .font(.system(size: 22, weight: .bold))
                                 .foregroundStyle(.gray)
                         }
                    }
                )
        }
        
        private func loadUserImage() async {
            guard !otherUserId.isEmpty else { return }
            
            do {
                let db = Firestore.firestore()
                let doc = try await db.collection("users").document(otherUserId).getDocument()
                if let imageUrl = doc.data()?["profileImageURL"] as? String {
                    await MainActor.run {
                        self.otherUserImageUrl = imageUrl
                        self.isLoadingAvatar = false
                    }
                }
            } catch {
                print("Error loading user image: \(error)")
            }
        }
        
        private func timeAgo(from date: Date) -> String {
            let diff = Date().timeIntervalSince(date)
            if diff < 60 { return "now" }
            else if diff < 3600 { return "\(Int(diff / 60))m" }
            else if diff < 86400 { return "\(Int(diff / 3600))h" }
            else if diff < 604800 { return "\(Int(diff / 86400))d" }
            else { return date.formatted(.dateTime.month(.abbreviated).day()) }
        }
    }

    private var filteredChats: [ChatModel] {
        let currentChats = chatRepository.chats.filter { chat in
             let isGroup = chat.type == "group"
             
             switch personalSubTab {
             case 0: return !isGroup
             // ALL in Personal Tab = Direct
                if chat.eventId != nil { return false }
                
                return chat.type != "group"
                 
             case 1: return chat.type != "group" // Direct only
             case 2: return chat.type == "group" && chat.eventId == nil // Non-event groups if any
             default: return chat.type != "group"
             }
        }
        
        if searchText.isEmpty {
            return currentChats
        }
        return currentChats.filter { chat in
            let lastMsg = chat.lastMessage ?? ""
            return lastMsg.lowercased().contains(searchText.lowercased()) ||
                   chat.participantNames.joined(separator: " ").lowercased().contains(searchText.lowercased())
        }
    }
    
    private func chatDetailView(chat: ChatModel) -> some View {
        let currentUserId = authViewModel.currentUser?.id ?? ""
        if chat.type == "group" {
            // Group Chat Logic
            return ChatDetailView(
                chatId: chat.id,
                otherUserId: "", 
                otherUserName: chat.groupName ?? "Group Chat",
                otherUserAvatarUrl: chat.groupImageURL
            )
        } else {
            // Direct Chat Logic
            let otherUserId = chat.participantIds.first(where: { $0 != currentUserId }) ?? ""
            return ChatDetailView(
                chatId: chat.id,
                otherUserId: otherUserId,
                otherUserName: chat.otherParticipantName(currentUserId: currentUserId),
                otherUserAvatarUrl: nil
            )
        }
    }
    
    // MARK: - Actions
    
    private func loadData() {
        guard let currentUserId = authViewModel.currentUser?.id else { return }
        
        // Load chats
        Task {
            do {
                chatRepository.chats = try await chatRepository.fetchUserChats(userId: currentUserId)
            } catch {
                print("Error loading chats: \(error)")
            }
        }
        
        // Start listening to friends data
        friendsViewModel.startListening(userId: currentUserId)
    }
    
    private func startChat(with friend: Friendship) {
        guard let currentUserId = authViewModel.currentUser?.id else { return }
        
        print("💬 ========== Starting chat with \(friend.friendName) ==========")
        print("   Friend ID: \(friend.friendId)")
        print("   Current User ID: \(currentUserId)")
        
        Task {
            do {
                let foundChatId = try await chatRepository.findOrCreateDirectChat(
                    currentUserId: currentUserId,
                    otherUserId: friend.friendId
                )
                
                print("✅ Chat ID returned: \(foundChatId)")
                print("   This should be an EXISTING chat if you've messaged before")
                
                // Refresh chat list to ensure it's up to date
                chatRepository.chats = try await chatRepository.fetchUserChats(userId: currentUserId)
                print("   Chat list refreshed")
                
                await MainActor.run {
                    self.selectedFriend = friend
                    self.selectedChatId = foundChatId
                    self.showChat = true
                    print("🚀 Navigating to chat \(foundChatId)...")
                }
            } catch {
                print("❌ Error creating/finding chat: \(error)")
            }
        }
    }
    
    private func removeFriend(_ friend: Friendship) {
        guard let currentUserId = authViewModel.currentUser?.id else { return }
        
        Task {
            await friendsViewModel.removeFriend(currentUserId: currentUserId, friendId: friend.friendId)
        }
    }
    
    private func refreshChats() {
        guard let currentUserId = authViewModel.currentUser?.id else { return }
        
        print("🔄 Refreshing chats...")
        Task {
            do {
                chatRepository.chats = try await chatRepository.fetchUserChats(userId: currentUserId)
                print("✅ Chats refreshed")
            } catch {
                print("❌ Error refreshing chats: \(error)")
            }
        }
    }
    
    private func cleanupAllDuplicates() {
        print("🧹 ============ Starting duplicate cleanup ============")
        guard let currentUserId = authViewModel.currentUser?.id else {
            print("❌ No current user ID")
            return
        }
        
        print("👤 Current user ID: \(currentUserId)")
        isCleaningDuplicates = true
        
        Task {
            var totalDuplicatesRemoved = 0
            
            do {
                // Get ALL chats for the current user from Firestore
                print("🔍 Querying Firestore for all direct chats...")
                let snapshot = try await chatRepository.db.collection("chats")
                    .whereField("participants", arrayContains: currentUserId)
                    .getDocuments()
                
                print("📊 Found \(snapshot.documents.count) total chats in Firestore")
                
                // Group chats by participant pair
                var chatsByPair: [String: [(id: String, timestamp: Date?, messageCount: Int, participants: [String])]] = [:]
                
                for document in snapshot.documents {
                    let data = document.data()
                    print("\n📝 Chat ID: \(document.documentID)")
                    print("   Type: \(data["type"] as? String ?? "unknown")")
                    
                    guard let participants = data["participants"] as? [String] else {
                        print("   ⚠️ No participants array found")
                        continue
                    }
                    
                    print("   Participants: \(participants)")
                    
                    guard participants.count == 2 else {
                        print("   ⚠️ Not a 2-person chat (count: \(participants.count))")
                        continue
                    }
                    
                    // Create a sorted pair key
                    let pairKey = participants.sorted().joined(separator: "|")
                    print("   Pair Key: \(pairKey)")
                    
                    // Get timestamp
                    let timestamp = (data["lastMessageTime"] as? Timestamp)?.dateValue()
                    print("   Last Message: \(timestamp?.description ?? "none")")
                    
                    // Count messages
                    let messagesSnapshot = try await chatRepository.db.collection("chats")
                        .document(document.documentID)
                        .collection("messages")
                        .getDocuments()
                    
                    let messageCount = messagesSnapshot.documents.count
                    print("   Message Count: \(messageCount)")
                    
                    if chatsByPair[pairKey] == nil {
                        chatsByPair[pairKey] = []
                    }
                    chatsByPair[pairKey]?.append((
                        id: document.documentID,
                        timestamp: timestamp,
                        messageCount: messageCount,
                        participants: participants
                    ))
                }
                
                print("\n📊 ============ Summary ============")
                print("Total unique pairs: \(chatsByPair.count)")
                
                // Find and clean up duplicates
                for (pairKey, chats) in chatsByPair {
                    print("\n🔍 Pair: \(pairKey)")
                    print("   Number of chats: \(chats.count)")
                    
                    if chats.count > 1 {
                        print("   ⚠️ DUPLICATES FOUND!")
                        
                        // Print all chats for this pair
                        for (index, chat) in chats.enumerated() {
                            print("   Chat \(index + 1): \(chat.id) - \(chat.messageCount) messages")
                        }
                        
                        // Sort to keep the best one (most messages, then most recent)
                        let sortedChats = chats.sorted { chat1, chat2 in
                            if chat1.messageCount != chat2.messageCount {
                                return chat1.messageCount > chat2.messageCount
                            }
                            guard let time1 = chat1.timestamp else { return false }
                            guard let time2 = chat2.timestamp else { return true }
                            return time1 > time2
                        }
                        
                        let keepChat = sortedChats[0]
                        print("   ✅ KEEPING: \(keepChat.id) (\(keepChat.messageCount) messages)")
                        
                        // Delete the rest
                        for duplicate in sortedChats.dropFirst() {
                            print("   🗑️ DELETING: \(duplicate.id) (\(duplicate.messageCount) messages)")
                            try await chatRepository.db.collection("chats").document(duplicate.id).delete()
                            totalDuplicatesRemoved += 1
                        }
                    } else {
                        print("   ✅ No duplicates")
                    }
                }
                
                print("\n✅ ============ Cleanup complete! ============")
                print("Total duplicates removed: \(totalDuplicatesRemoved)")
                
            } catch {
                print("❌ Error during cleanup: \(error)")
                print("Error details: \(error.localizedDescription)")
            }
            
            await MainActor.run {
                isCleaningDuplicates = false
                
                if totalDuplicatesRemoved > 0 {
                    cleanupMessage = "Successfully removed \(totalDuplicatesRemoved) duplicate chat(s)"
                } else {
                    cleanupMessage = "No duplicate chats found"
                }
                showCleanupAlert = true
                
                // Refresh chats
                refreshChats()
            }
        }
    }
}

#Preview {
    EngageView()
        .environmentObject(AuthViewModel())
}
