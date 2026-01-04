//
//  FriendsListView.swift
//  ThriveUp
//
//  Created on 12/22/25.
//

import SwiftUI
import FirebaseFirestore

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
        ZStack {
            // MARK: - Canvas Background
            Color(uiColor: .systemGroupedBackground)
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Fixed Header
                HStack(alignment: .bottom) {
                    Text("Friends")
                        .font(.system(size: 34, weight: .black))
                        .foregroundStyle(Color.primary)
                    Spacer()
                    Text("\(viewModel.friends.count)")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.white)
                        .clipShape(Capsule())
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 10)
                .background(Color(uiColor: .systemGroupedBackground))
                
                if viewModel.friends.isEmpty {
                    Spacer()
                    EmptyFriendsView()
                    Spacer()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            // Search Bar (Premium)
                            HStack(spacing: 12) {
                                Image(systemName: "magnifyingglass")
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundColor(.thriveOrange)
                                
                                TextField("Search friends...", text: $searchText)
                                    .font(.system(size: 16, weight: .medium))
                                
                                if !searchText.isEmpty {
                                    Button { searchText = "" } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .foregroundColor(.secondary)
                                    }
                                    .buttonStyle(ScaleButtonStyle())
                                }
                            }
                            .padding(16)
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                            .shadow(color: Color.black.opacity(0.06), radius: 10, x: 0, y: 4)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 16)
                            
                            // MARK: - Friends Grid
                            let columns = [
                                GridItem(.flexible(), spacing: 16),
                                GridItem(.flexible(), spacing: 16)
                            ]
                            
                            LazyVGrid(columns: columns, spacing: 16) {
                                ForEach(filteredFriends) { friend in
                                    FriendGridCard(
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
                            }
                            .padding(.horizontal, 20)
                            .padding(.top, 10)
                            
                            // Bottom padding
                            Color.clear.frame(height: 100)
                        }
                    }
                }
            }
            .navigationBarHidden(true)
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
            .sheet(isPresented: $showProfileSheet) {
                if let friend = selectedFriend {
                    FriendProfileSheetView(friendId: friend.friendId, viewModel: viewModel)
                        .environmentObject(authViewModel)
                }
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

// MARK: - Friend Grid Card (Premium ThriveUp Style)
struct FriendGridCard: View {
    let friendship: Friendship
    let onMessage: () -> Void
    let onProfile: () -> Void
    let onRemove: () -> Void
    
    @State private var showRemoveConfirmation = false
    
    private var cardWidth: CGFloat {
        (UIScreen.main.bounds.width - 40 - 16) / 2
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Image with Gradient Overlay & Actions
            ZStack(alignment: .bottom) {
                // Profile Image
                Button(action: onProfile) {
                    if let urlString = friendship.friendImageUrl, let url = URL(string: urlString) {
                        CachedAsyncImage(url: url) { image in
                            image.resizable().aspectRatio(contentMode: .fill)
                        } placeholder: {
                            Rectangle().fill(Color(.systemGray6))
                                .overlay(
                                    Text(friendship.friendName.prefix(1).uppercased())
                                        .font(.system(size: 32, weight: .black))
                                        .foregroundStyle(Color.thriveOrange.opacity(0.4))
                                )
                        }
                        .frame(width: cardWidth, height: cardWidth * 1.15)
                        .clipped()
                    } else {
                        Rectangle().fill(Color(.systemGray6))
                            .frame(width: cardWidth, height: cardWidth * 1.15)
                            .overlay(
                                Text(friendship.friendName.prefix(1).uppercased())
                                    .font(.system(size: 32, weight: .black))
                                    .foregroundStyle(Color.thriveOrange.opacity(0.4))
                            )
                    }
                }
                .buttonStyle(ScaleButtonStyle())
                
                // Gradient overlay for better button visibility
                LinearGradient(
                    colors: [.black.opacity(0.5), .clear],
                    startPoint: .bottom,
                    endPoint: .center
                )
                .frame(height: 80)
                
                // Action Buttons Overlay (Bottom Right)
                HStack(spacing: 10) {
                    Spacer()
                    
                    // Message Button
                    Button {
                        let generator = UIImpactFeedbackGenerator(style: .medium)
                        generator.impactOccurred()
                        onMessage()
                    } label: {
                        Image(systemName: "bubble.left.fill")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 38, height: 38)
                            .background(Color.thriveOrange)
                            .clipShape(Circle())
                            .shadow(color: Color.thriveOrange.opacity(0.4), radius: 6, y: 3)
                    }
                    .buttonStyle(ScaleButtonStyle())
                    
                    // Remove Friend Button
                    Button {
                        showRemoveConfirmation = true
                    } label: {
                        Image(systemName: "person.fill.xmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 38, height: 38)
                            .background(Color.red)
                            .clipShape(Circle())
                            .shadow(color: Color.red.opacity(0.4), radius: 6, y: 3)
                    }
                    .buttonStyle(ScaleButtonStyle())
                }
                .padding(12)
            }
            
            // Footer
            VStack(alignment: .leading, spacing: 6) {
                Text((friendship.friendCollegeId ?? "STUDENT").uppercased())
                    .font(.system(size: 9, weight: .heavy))
                    .foregroundStyle(Color.thriveOrange)
                    .lineLimit(1)
                
                Text(friendship.friendName)
                    .font(.system(size: 16, weight: .black))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                
                HStack {
                    Text("View Profile")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Image(systemName: "arrow.right.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(Color.gray.opacity(0.4))
                }
                .padding(.top, 2)
            }
            .padding(14)
            .frame(width: cardWidth, alignment: .leading)
            .background(Color.white)
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: Color.black.opacity(0.08), radius: 12, x: 0, y: 6)
        .alert("Remove Friend?", isPresented: $showRemoveConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Remove", role: .destructive) { onRemove() }
        } message: {
            Text("Are you sure you want to remove \(friendship.friendName) from your friends?")
        }
    }
}

// MARK: - Empty State (Premium)

struct EmptyFriendsView: View {
    var body: some View {
        VStack(spacing: 24) {
            ZStack {
                Circle()
                    .fill(Color.thriveOrange.opacity(0.1))
                    .frame(width: 120, height: 120)
                Image(systemName: "person.2.fill")
                    .font(.system(size: 50))
                    .foregroundStyle(Color.thriveOrange)
            }
            
            VStack(spacing: 8) {
                Text("No Friends Yet")
                    .font(.system(size: 22, weight: .black))
                    .foregroundStyle(.primary)
                
                Text("Start connecting with people to build your network")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(40)
    }
}

// MARK: - Friend Profile Sheet View
struct FriendProfileSheetView: View {
    let friendId: String
    let viewModel: FriendsViewModel
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var user: UserModel?
    @State private var isLoading = true
    
    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView("Loading...")
                } else if let user = user {
                    UserProfileView(user: user)
                        .environmentObject(authViewModel)
                        .environmentObject(viewModel)
                } else {
                    Text("User not found")
                        .foregroundStyle(.secondary)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
        }
        .task {
            await loadUser()
        }
    }
    
    private func loadUser() async {
        isLoading = true
        do {
            let db = Firestore.firestore()
            let doc = try await db.collection("users").document(friendId).getDocument()
            if let loadedUser = UserModel.fromFirestore(doc) {
                await MainActor.run {
                    self.user = loadedUser
                    self.isLoading = false
                }
            } else {
                await MainActor.run {
                    self.isLoading = false
                }
            }
        } catch {
            print("Error loading user: \(error)")
            await MainActor.run {
                self.isLoading = false
            }
        }
    }
}

#Preview {
    FriendsListView()
        .environmentObject(AuthViewModel())
}
