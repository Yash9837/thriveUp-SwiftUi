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
    @State private var selectedChatId: String?
    @State private var selectedFriend: Friendship?
    @State private var isCleaningDuplicates = false
    @State private var showCleanupAlert = false
    @State private var cleanupMessage = ""

    @State private var showRequestsSheet = false
    @Namespace private var animationNamespace
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Minimalist Tab Bar
                VStack(spacing: 0) {
                    HStack(spacing: 0) {
                        ForEach(["Chats", "Friends", "Find"], id: \.self) { tab in
                            let index = ["Chats", "Friends", "Find"].firstIndex(of: tab) ?? 0
                            let isSelected = selectedSegment == index
                            
                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                    selectedSegment = index
                                }
                            } label: {
                                VStack(spacing: 8) {
                                    Text(tab)
                                        .font(.system(size: 16, weight: isSelected ? .bold : .medium, design: .rounded))
                                        .foregroundColor(isSelected ? .thriveOrange : .gray)
                                        .frame(maxWidth: .infinity)
                                    
                                    // Indicator
                                    ZStack {
                                        if isSelected {
                                            RoundedRectangle(cornerRadius: 2)
                                                .fill(Color.thriveOrange)
                                                .frame(height: 3)
                                                .matchedGeometryEffect(id: "TabIndicator", in: animationNamespace)
                                        } else {
                                            // Invisible placeholder to keep height consistent
                                            Rectangle()
                                                .fill(Color.clear)
                                                .frame(height: 3)
                                        }
                                    }
                                }
                                .padding(.top, 12)
                                .contentShape(Rectangle())
                            }
                        }
                    }
                    .background(Color.white)
                    
                    Divider()
                        .opacity(0.5)
                }
                .background(Color.white)
                
                // Scrollable Content based on selection
                TabView(selection: $selectedSegment) {
                    chatsView
                        .tag(0)
                    
                    friendsView
                        .tag(1)
                    
                    searchView
                        .tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Engage")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        showRequestsSheet = true
                    } label: {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: "person.badge.plus")
                                .font(.system(size: 20))
                            
                            if !friendsViewModel.pendingRequests.isEmpty {
                                Circle()
                                    .fill(Color.red)
                                    .frame(width: 10, height: 10)
                                    .offset(x: 4, y: -4)
                            }
                        }
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button {
                            cleanupAllDuplicates()
                        } label: {
                            Label("Clean Duplicate Chats", systemImage: "trash.circle")
                        }
                        
                        Button {
                            refreshChats()
                        } label: {
                            Label("Refresh Chats", systemImage: "arrow.clockwise")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.system(size: 20))
                    }
                }
            }
            .sheet(isPresented: $showRequestsSheet) {
                NavigationStack {
                    requestsView
                        .navigationTitle("Friend Requests")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .navigationBarTrailing) {
                                Button("Done") {
                                    showRequestsSheet = false
                                }
                            }
                        }
                }
            }
            .navigationDestination(isPresented: $showChat) {
                if let chatId = selectedChatId, let friend = selectedFriend {
                    ChatDetailView(
                        chatId: chatId,
                        otherUserId: friend.friendId,
                        otherUserName: friend.friendName,
                        otherUserAvatarUrl: friend.friendImageUrl
                    )
                }
            }
            .onAppear {
                loadData()
            }
            .onDisappear {
                friendsViewModel.stopListening()
            }
            .overlay {
                if isCleaningDuplicates {
                    ZStack {
                        Color.black.opacity(0.4)
                            .ignoresSafeArea()
                        
                        VStack(spacing: 16) {
                            ProgressView()
                                .scaleEffect(1.5)
                                .tint(.white)
                            Text("Cleaning up duplicates...")
                                .foregroundColor(.white)
                                .font(.headline)
                        }
                        .padding(32)
                        .background(Color(.systemGray6))
                        .cornerRadius(16)
                    }
                }
            }
            .alert("Cleanup Complete", isPresented: $showCleanupAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(cleanupMessage)
            }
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
                        
                        Text("Connect with friends to start chatting")
                            .font(.system(size: 16, weight: .medium, design: .rounded))
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 40)
                    }
                    
                    Button {
                        selectedSegment = 2 // Go to Find
                    } label: {
                        Text("Find Friends")
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.black)
                            .cornerRadius(16)
                            .shadow(color: .black.opacity(0.3), radius: 5, x: 0, y: 3)
                    }
                    .padding(.horizontal, 40)
                    .padding(.top, 8)
                    
                    Spacer()
                }
            } else { // ... (ScrollView content mostly standard but checking elements)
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
                            Button {
                                // Navigate to chat
                                let currentUserId = authViewModel.currentUser?.id ?? ""
                                let otherUserId = chat.participantIds.first(where: { $0 != currentUserId }) ?? ""
                                
                                selectedFriend = Friendship(
                                    id: "",
                                    userId: currentUserId,
                                    friendId: otherUserId,
                                    friendName: chat.otherParticipantName(currentUserId: currentUserId),
                                    friendImageUrl: nil,
                                    friendCollegeId: nil
                                )
                                selectedChatId = chat.id
                                showChat = true
                            } label: {
                                ChatRowView(chat: chat, currentUserId: authViewModel.currentUser?.id ?? "")
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                        
                        // Bottom padding
                        Color.clear.frame(height: 100)
                    }
                    .padding(.top, 8)
                }
            }
        }
    }
    
    // MARK: - Friends View
    
    private var friendsView: some View {
        ZStack {
            Color(uiColor: .systemGroupedBackground)
                .ignoresSafeArea()
            
            if friendsViewModel.friends.isEmpty {
                VStack(spacing: 24) {
                    Spacer()
                    
                    ZStack {
                        Circle()
                            .fill(Color.thriveOrange.opacity(0.1))
                            .frame(width: 120, height: 120)
                        
                        Image(systemName: "person.2.fill")
                            .font(.system(size: 50))
                            .foregroundColor(.thriveOrange)
                    }
                    
                    VStack(spacing: 8) {
                        Text("No Friends Yet")
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .foregroundColor(.primary)
                        
                        Text("Search and connect with people\nto build your network")
                            .font(.system(size: 16, weight: .medium, design: .rounded))
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 40)
                    }
                    
                    Button {
                        selectedSegment = 2 // Switch to Find
                    } label: {
                        Text("Find Friends")
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.black)
                            .cornerRadius(16)
                            .shadow(color: .black.opacity(0.3), radius: 5, x: 0, y: 3)
                    }
                    .padding(.horizontal, 40)
                    .padding(.top, 8)
                    
                    Spacer()
                }
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        // Search Bar
                        HStack(spacing: 12) {
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(.secondary)
                            
                            TextField("Search friends...", text: $searchText)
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
                        
                        // Filter Logic for Friends
                        let filteredFriends = searchText.isEmpty ? friendsViewModel.friends : friendsViewModel.friends.filter { $0.friendName.lowercased().contains(searchText.lowercased()) }
                        
                        ForEach(filteredFriends) { friend in
                            FriendRowView(
                                friendship: friend,
                                onMessage: {
                                    startChat(with: friend)
                                },
                                onProfile: {
                                    // Make sure to define selectedFriend property
                                    selectedFriend = friend
                                    // Assuming showProfileSheet exists or handle navigation
                                    // Logic for profile sheet seems missing in EngageView state, adding todo
                                    print("Show profile for \(friend.friendName)")
                                },
                                onRemove: {
                                    removeFriend(friend)
                                }
                            )
                        }
                        
                        // Bottom padding
                        Color.clear.frame(height: 100)
                    }
                    .padding(.top, 8)
                }
            }
        }
    }
    
    // MARK: - Requests View
    
    private var requestsView: some View {
        ZStack {
            Color(uiColor: .systemGroupedBackground)
                .ignoresSafeArea()
            
            if friendsViewModel.pendingRequests.isEmpty && friendsViewModel.sentRequests.isEmpty {
                EmptyRequestsView()
            } else {
                ScrollView {
                    LazyVStack(spacing: 24) {
                        // Pending Requests Section
                        if !friendsViewModel.pendingRequests.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Pending Requests (\(friendsViewModel.pendingRequests.count))")
                                    .font(.system(size: 18, weight: .bold, design: .rounded))
                                    .padding(.horizontal, 16)
                                
                                ForEach(friendsViewModel.pendingRequests) { request in
                                    FriendRequestRow(
                                        request: request,
                                        onAccept: {
                                            Task {
                                                await friendsViewModel.acceptFriendRequest(request: request)
                                            }
                                        },
                                        onReject: {
                                            Task {
                                                await friendsViewModel.rejectFriendRequest(requestId: request.id)
                                            }
                                        },
                                        onTapProfile: {
                                            // TODO: Show profile
                                        }
                                    )
                                }
                            }
                        }
                        
                        // Sent Requests Section
                        if !friendsViewModel.sentRequests.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Sent Requests (\(friendsViewModel.sentRequests.count))")
                                    .font(.system(size: 18, weight: .bold, design: .rounded))
                                    .padding(.horizontal, 16)
                                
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
                                }
                            }
                        }
                        
                        // Bottom Padding
                        Color.clear.frame(height: 100)
                    }
                    .padding(.top, 16)
                }
            }
        }
    }
    
    // MARK: - Search View
    
    private var searchView: some View {
        UserSearchView()
            .environmentObject(authViewModel)
    }
    
    // MARK: - Helper Views
    
    private var filteredChats: [ChatModel] {
        if searchText.isEmpty {
            return chatRepository.chats
        }
        return chatRepository.chats.filter { chat in
            let lastMsg = chat.lastMessage ?? ""
            return lastMsg.lowercased().contains(searchText.lowercased())
        }
    }
    
    private func chatDetailView(chat: ChatModel) -> some View {
        let currentUserId = authViewModel.currentUser?.id ?? ""
        let otherUserId = chat.participantIds.first(where: { $0 != currentUserId }) ?? ""
        
        return ChatDetailView(
            chatId: chat.id,
            otherUserId: otherUserId,
            otherUserName: chat.otherParticipantName(currentUserId: currentUserId),
            otherUserAvatarUrl: nil
        )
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
