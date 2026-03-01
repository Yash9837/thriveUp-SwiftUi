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
        let base = searchText.isEmpty
            ? viewModel.friends
            : viewModel.friends.filter { $0.friendName.lowercased().contains(searchText.lowercased()) }
        // Sort: friends with profile images first
        return base.sorted { a, b in
            let aHasImage = (a.friendImageUrl != nil && !(a.friendImageUrl?.isEmpty ?? true))
            let bHasImage = (b.friendImageUrl != nil && !(b.friendImageUrl?.isEmpty ?? true))
            if aHasImage != bHasImage { return aHasImage }
            return false
        }
    }
    
    var body: some View {
        ZStack {
            // MARK: - Canvas Background
            Color(uiColor: .systemGroupedBackground)
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                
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
                    ChatDetailScreenV2(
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

// MARK: - Friend Grid Card — Netflix Style
struct FriendGridCard: View {
    let friendship: Friendship
    let onMessage: () -> Void
    let onProfile: () -> Void
    let onRemove: () -> Void
    
    @State private var showRemoveConfirmation = false
    
    private var cardWidth: CGFloat {
        (UIScreen.main.bounds.width - 40 - 16) / 2
    }
    
    /// Show collegeId; truncate long names
    private var collegeLabel: String {
        let raw = (friendship.friendCollegeId ?? "").trimmingCharacters(in: .whitespaces)
        if raw.isEmpty { return "STUDENT" }
        if raw.count > 14 {
            // Build an abbreviation from existing uppercase letters, if any
            let abbr = raw.filter { ch in
                ch.unicodeScalars.contains { scalar in
                    CharacterSet.uppercaseLetters.contains(scalar)
                }
            }
            return (abbr.count >= 2 ? String(abbr) : String(raw.prefix(6))).uppercased()
        }
        return raw.uppercased()
    }
    
    var body: some View {
        ZStack(alignment: .bottom) {
            // Full-bleed profile image (tappable for profile)
            Button(action: onProfile) {
                ZStack {
                    if let urlString = friendship.friendImageUrl, let url = URL(string: urlString) {
                        CachedAsyncImage(url: url) { image in
                            image.resizable().aspectRatio(contentMode: .fill)
                        } placeholder: {
                            Rectangle().fill(Color(uiColor: .systemGray5))
                                .overlay(
                                    Image(systemName: "person.fill")
                                        .font(.system(size: 60))
                                        .foregroundStyle(Color.thriveOrange.opacity(0.35))
                                )
                        }
                        .frame(width: cardWidth, height: cardWidth * 1.4)
                        .clipped()
                    } else {
                        Rectangle().fill(Color(uiColor: .systemGray5))
                            .frame(width: cardWidth, height: cardWidth * 1.4)
                            .overlay(
                                Image(systemName: "person.fill")
                                    .font(.system(size: 60))
                                    .foregroundStyle(Color.thriveOrange.opacity(0.35))
                            )
                    }
                }
            }
            .buttonStyle(ScaleButtonStyle())
            
            // Gradient overlay
            LinearGradient(
                colors: [.black.opacity(0.85), .black.opacity(0.3), .clear],
                startPoint: .bottom,
                endPoint: .top
            )
            .frame(height: cardWidth * 0.7)
            
            // Bottom content: Labels left, Actions right
            HStack(alignment: .bottom, spacing: 8) {
                // Name & College
                VStack(alignment: .leading, spacing: 6) {
                    Text(collegeLabel)
                        .font(.system(size: 9, weight: .heavy))
                        .tracking(0.8)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.thriveOrange)
                        .clipShape(Capsule())
                    
                    Text(friendship.friendName)
                        .font(.system(size: 15, weight: .black))
                        .foregroundStyle(.white)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .shadow(color: .black.opacity(0.5), radius: 4, x: 0, y: 2)
                }
                
                Spacer(minLength: 4)
                
                // Action buttons
                VStack(spacing: 8) {
                    Button {
                        let generator = UIImpactFeedbackGenerator(style: .medium)
                        generator.impactOccurred()
                        onMessage()
                    } label: {
                        Image(systemName: "bubble.left.fill")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                            .background(Color.thriveOrange)
                            .clipShape(Circle())
                            .shadow(color: Color.thriveOrange.opacity(0.5), radius: 4, y: 2)
                    }
                    .buttonStyle(ScaleButtonStyle())
                    
                    Button {
                        showRemoveConfirmation = true
                    } label: {
                        Image(systemName: "person.fill.xmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                            .background(Color.red.opacity(0.85))
                            .clipShape(Circle())
                            .shadow(color: Color.red.opacity(0.4), radius: 4, y: 2)
                    }
                    .buttonStyle(ScaleButtonStyle())
                }
            }
            .padding(12)
        }
        .frame(width: cardWidth, height: cardWidth * 1.4)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: Color.black.opacity(0.12), radius: 10, x: 0, y: 5)
        .contentShape(Rectangle())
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
