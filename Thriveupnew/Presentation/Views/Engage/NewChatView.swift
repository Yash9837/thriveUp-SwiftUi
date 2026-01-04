//
//  NewChatView.swift
//  ThriveUp
//
//  Created on 12/26/25.
//

import SwiftUI
import FirebaseFirestore

struct NewChatView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var friendsViewModel: FriendsViewModel // Shared ViewModel
    @ObservedObject var chatRepository: ChatRepository
    
    // Actions
    var onChatSelected: (String, Friendship) -> Void // chatId, friend
    
    @State private var searchText = ""
    @State private var showNewGroup = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Background
                Color(uiColor: .systemGroupedBackground)
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 32) {
                            // MARK: - 1. Premium Header
                            HStack(alignment: .bottom) {
                                VStack(alignment: .leading, spacing: -5) {
                                    Text("Start")
                                        .font(.system(size: 20, weight: .black))
                                        .foregroundStyle(.secondary)
                                        .tracking(2)
                                        .opacity(0.8)
                                    Text("New Message")
                                        .font(.system(size: 42, weight: .black))
                                        .foregroundStyle(
                                            LinearGradient(colors: [.primary, .primary.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing)
                                        )
                                }
                                Spacer()
                                
                                Button {
                                    dismiss()
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.system(size: 40))
                                        .foregroundStyle(.gray.opacity(0.3)) // Subtle close
                                }
                            }
                            .padding(.horizontal, 20)
                            .padding(.top, 20)
                            
                            // MARK: - 2. Search Bar (Floating Pill)
                            HStack(spacing: 12) {
                                Image(systemName: "magnifyingglass")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(.secondary)
                                
                                TextField("Search friends...", text: $searchText)
                                    .font(.system(size: 16, weight: .medium))
                                    .tint(.black)
                                
                                if !searchText.isEmpty {
                                    Button { searchText = "" } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                            .padding(16)
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 24)) // More rounded
                            .shadow(color: .black.opacity(0.04), radius: 10, x: 0, y: 5)
                            .padding(.horizontal, 20)
                            
                            // MARK: - 3. Create Group Card (Black Gradient)
                            Button {
                                showNewGroup = true
                            } label: {
                                HStack(spacing: 20) {
                                    ZStack {
                                        Circle()
                                            .fill(Color.white.opacity(0.15))
                                            .frame(width: 60, height: 60)
                                        
                                        Image(systemName: "person.2.fill")
                                            .font(.system(size: 24))
                                            .foregroundStyle(.white)
                                    }
                                    
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("CREATE GROUP")
                                            .font(.system(size: 12, weight: .heavy))
                                            .tracking(1)
                                            .foregroundStyle(.white.opacity(0.6))
                                        
                                        Text("Groups & Communities")
                                            .font(.system(size: 20, weight: .bold))
                                            .foregroundStyle(.white)
                                    }
                                    
                                    Spacer()
                                    
                                    Image(systemName: "arrow.right.circle.fill")
                                        .font(.system(size: 32))
                                        .foregroundStyle(.white)
                                }
                                .padding(24)
                                .background(
                                    LinearGradient(colors: [Color(white: 0.15), .black], startPoint: .topLeading, endPoint: .bottomTrailing)
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 32))
                                .shadow(color: Color.black.opacity(0.2), radius: 15, x: 0, y: 10)
                            }
                            .padding(.horizontal, 20)
                            .buttonStyle(ScaleButtonStyle())
                            
                            // MARK: - 4. Friends List
                            VStack(alignment: .leading, spacing: 16) {
                                Text("SUGGESTED FRIENDS")
                                    .font(.caption).fontWeight(.black).foregroundStyle(.secondary).tracking(1)
                                    .padding(.horizontal, 24)
                                
                                LazyVStack(spacing: 16) {
                                    ForEach(filteredFriends) { friend in
                                        Button {
                                            startChat(with: friend)
                                        } label: {
                                            HStack(spacing: 16) {
                                                // Avatar
                                                if let imageUrl = friend.friendImageUrl, let url = URL(string: imageUrl) {
                                                    CachedAsyncImage(url: url) { image in
                                                        image.resizable().aspectRatio(contentMode: .fill)
                                                    } placeholder: {
                                                        Circle().fill(Color.gray.opacity(0.1))
                                                            .overlay(Image(systemName: "person.fill").foregroundStyle(.gray.opacity(0.5)))
                                                    }
                                                    .frame(width: 60, height: 60)
                                                    .clipShape(Circle())
                                                } else {
                                                    Circle().fill(Color.gray.opacity(0.1))
                                                        .frame(width: 60, height: 60)
                                                        .overlay(
                                                            Text(friend.friendName.prefix(1).uppercased())
                                                                .font(.system(size: 24, weight: .bold))
                                                                .foregroundStyle(.gray)
                                                        )
                                                }
                                                
                                                // Info
                                                VStack(alignment: .leading, spacing: 4) {
                                                    Text(friend.friendName)
                                                        .font(.system(size: 18, weight: .bold))
                                                        .foregroundStyle(.primary)
                                                    
                                                    Text("Tap to message")
                                                        .font(.system(size: 14, weight: .medium))
                                                        .foregroundStyle(.secondary)
                                                }
                                                
                                                Spacer()
                                                
                                                Image(systemName: "bubble.right.fill")
                                                    .font(.system(size: 20))
                                                    .foregroundStyle(Color(.systemGray4))
                                            }
                                            .padding(16)
                                            .background(Color.white)
                                            .clipShape(RoundedRectangle(cornerRadius: 24))
                                            .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 4)
                                            .padding(.horizontal, 20)
                                        }
                                        .buttonStyle(ScaleButtonStyle())
                                    }
                                }
                            }
                            
                            Color.clear.frame(height: 40)
                        }
                        .padding(.top, 20)
                    }
                }
            }
            .navigationBarHidden(true) // Crucial: Hide system navbar
            .navigationDestination(isPresented: $showNewGroup) {
                NewGroupView(
                    friendsViewModel: friendsViewModel,
                    chatRepository: chatRepository,
                    onGroupCreated: { chatId in
                        Task {
                            // Fetch the chat to get the name
                            if let chat = try? await chatRepository.fetchChat(chatId: chatId) {
                                let groupName = chat.groupName ?? "Group Chat"
                                await MainActor.run {
                                    // Construct a 'fake' friend object for the group
                                    let groupAsFriend = Friendship(
                                        id: chatId,
                                        userId: "",
                                        friendId: "", // Empty for group
                                        friendName: groupName,
                                        friendImageUrl: chat.groupImageURL,
                                        friendCollegeId: nil
                                    )
                                    
                                    onChatSelected(chatId, groupAsFriend)
                                    dismiss()
                                }
                            }
                        }
                    }
                )
            }
        }
    }
    
    private var filteredFriends: [Friendship] {
        if searchText.isEmpty {
            return friendsViewModel.friends
        }
        return friendsViewModel.friends.filter { $0.friendName.lowercased().contains(searchText.lowercased()) }
    }
    
    private func startChat(with friend: Friendship) {
        // Logic to find/create chat
        Task {
            do {
                if let currentUserId = chatRepository.currentUserId {
                    let chatId = try await chatRepository.findOrCreateDirectChat(currentUserId: currentUserId, otherUserId: friend.friendId)
                    await MainActor.run {
                        onChatSelected(chatId, friend)
                        dismiss()
                    }
                }
            } catch {
                print("Error starting chat: \(error)")
            }
        }
    }
}
