//
//  FriendsListView.swift
//  ThriveUp
//
//  Created on 12/22/25.
//

import SwiftUI

struct FriendsListView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var viewModel = FriendsViewModel()
    @StateObject private var chatRepository = ChatRepository()
    
    @State private var searchText = ""
    @State private var showProfileSheet = false
    @State private var selectedFriend: Friendship?
    @State private var showChat = false
    @State private var chatId: String?
    
    var filteredFriends: [Friendship] {
        if searchText.isEmpty {
            return viewModel.friends
        }
        return viewModel.friends.filter { $0.friendName.lowercased().contains(searchText.lowercased()) }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(uiColor: .systemGroupedBackground)
                    .ignoresSafeArea()
                
                if viewModel.friends.isEmpty {
                    EmptyFriendsView()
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
                            
                            ForEach(filteredFriends) { friend in
                                FriendRowView(
                                    friendship: friend,
                                    onMessage: {
                                        startChat(with: friend)
                                    },
                                    onProfile: {
                                        selectedFriend = friend
                                        showProfileSheet = true
                                    },
                                    onRemove: {
                                        removeFriend(friend)
                                    }
                                )
                            }
                            
                            // Bottom padding
                            Color.clear.frame(height: 100)
                        }
                    }
                }
            }
            .navigationTitle("Friends (\(viewModel.friends.count))")
            .navigationDestination(isPresented: $showChat) {
                if let chatId = chatId, let friend = selectedFriend {
                    ChatDetailView(
                        chatId: chatId,
                        otherUserId: friend.friendId,
                        otherUserName: friend.friendName,
                        otherUserAvatarUrl: friend.friendImageUrl
                    )
                }
            }
            .onAppear {
                guard let currentUserId = authViewModel.currentUser?.id else { return }
                viewModel.startListening(userId: currentUserId)
            }
            .onDisappear {
                viewModel.stopListening()
            }
        }
    }
    
    private func startChat(with friend: Friendship) {
        guard let currentUserId = authViewModel.currentUser?.id else { return }
        
        Task {
            do {
                let foundChatId = try await chatRepository.findOrCreateDirectChat(
                    currentUserId: currentUserId,
                    otherUserId: friend.friendId
                )
                
                await MainActor.run {
                    self.selectedFriend = friend
                    self.chatId = foundChatId
                    self.showChat = true
                }
            } catch {
                print("Error creating chat: \(error)")
            }
        }
    }
    
    private func removeFriend(_ friend: Friendship) {
        guard let currentUserId = authViewModel.currentUser?.id else { return }
        
        Task {
            await viewModel.removeFriend(currentUserId: currentUserId, friendId: friend.friendId)
        }
    }
}

// MARK: - Friend Row

// MARK: - Friend Row

struct FriendRowView: View {
    let friendship: Friendship
    let onMessage: () -> Void
    let onProfile: () -> Void
    let onRemove: () -> Void
    
    @State private var showActionSheet = false
    
    var body: some View {
        HStack(spacing: 16) {
            // Avatar with styling
            Button(action: onProfile) {
                ZStack {
                    Circle()
                        .fill(Color.white)
                        .frame(width: 60, height: 60)
                        .shadow(color: Color.black.opacity(0.1), radius: 4, x: 0, y: 2)
                    
                    AsyncImage(url: URL(string: friendship.friendImageUrl ?? "")) { image in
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
            }
            .buttonStyle(PlainButtonStyle())
            
            // Info
            VStack(alignment: .leading, spacing: 4) {
                Text(friendship.friendName)
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                
                if let collegeId = friendship.friendCollegeId {
                    Text(collegeId)
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            // Action Buttons
            HStack(spacing: 8) {
                Button(action: {
                    print("👆 Message button tapped for \(friendship.friendName)")
                    onMessage()
                }) {
                    Image(systemName: "bubble.left.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 36, height: 36)
                        .background(
                            Circle()
                                .fill(Color.black)
                        )
                        .shadow(color: .black.opacity(0.3), radius: 3, x: 0, y: 2)
                }
                .buttonStyle(PlainButtonStyle())
                
                Button(action: {
                    print("👆 More button tapped for \(friendship.friendName)")
                    showActionSheet = true
                }) {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.secondary)
                        .frame(width: 36, height: 36)
                        .background(
                            Circle()
                                .fill(Color.gray.opacity(0.1))
                        )
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 4)
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
        .confirmationDialog("Friend Options", isPresented: $showActionSheet) {
            Button("View Profile") {
                print("👤 View Profile selected for \(friendship.friendName)")
                onProfile()
            }
            Button("Send Message") {
                print("💬 Send Message selected for \(friendship.friendName)")
                onMessage()
            }
            Button("Unfriend", role: .destructive) {
                print("❌ Unfriend selected for \(friendship.friendName)")
                onRemove()
            }
            Button("Cancel", role: .cancel) {
                print("🚫 Dialog cancelled")
            }
        }
    }
}

// MARK: - Empty State

struct EmptyFriendsView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "person.2")
                .font(.system(size: 64))
                .foregroundColor(.gray)
            
            Text("No Friends Yet")
                .font(.system(size: 18, weight: .bold, design: .rounded))
            
            Text("Start connecting with people to build your network")
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }
}

#Preview {
    FriendsListView()
        .environmentObject(AuthViewModel())
}
