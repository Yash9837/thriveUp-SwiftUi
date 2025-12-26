//
//  FriendsViewModel.swift
//  ThriveUp
//
//  Created on 12/22/25.
//

import SwiftUI
import Combine

@MainActor
class FriendsViewModel: ObservableObject {
    @Published var friends: [Friendship] = []
    @Published var pendingRequests: [FriendRequest] = []
    @Published var sentRequests: [FriendRequest] = []
    @Published var searchResults: [UserModel] = []
    @Published var suggestedFriends: [UserModel] = []
    
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var showError = false
    
    private let repository: FriendsRepository
    private var friendsListener: Task<Void, Never>?
    private var requestsListener: Task<Void, Never>?
    
    init(repository: FriendsRepository = FriendsRepository()) {
        self.repository = repository
    }
    
    // MARK: - Start/Stop Listeners
    
    func startListening(userId: String) {
        friendsListener = Task {
            for await friendsList in repository.listenToFriends(userId: userId) {
                self.friends = friendsList
            }
        }
        
        requestsListener = Task {
            for await requestsList in repository.listenToPendingRequests(userId: userId) {
                self.pendingRequests = requestsList
            }
        }
        
        // Load sent requests and suggestions
        Task {
            await loadSentRequests(userId: userId)
        }
    }
    
    func stopListening() {
        friendsListener?.cancel()
        requestsListener?.cancel()
    }
    
    // MARK: - Friend Requests
    
    func sendFriendRequest(from currentUser: UserModel, to userId: String) async {
        isLoading = true
        
        print("📤 Sending friend request from \(currentUser.name) to \(userId)")
        
        do {
            let requestId = try await repository.sendFriendRequest(
                from: currentUser.id,
                currentUserName: currentUser.name,
                currentUserImageUrl: currentUser.profileImageURL,
                currentUserCollegeId: currentUser.collegeId,
                to: userId
            )
            print("✅ Friend request sent successfully: \(requestId)")
            await loadSentRequests(userId: currentUser.id)
        } catch {
            print("❌ Error sending friend request: \(error.localizedDescription)")
            await MainActor.run {
                errorMessage = error.localizedDescription
                showError = true
            }
        }
        
        isLoading = false
    }
    
    func acceptFriendRequest(request: FriendRequest) async {
        do {
            try await repository.acceptFriendRequest(requestId: request.id, request: request)
        } catch {
            errorMessage = "Failed to accept request: \(error.localizedDescription)"
            showError = true
        }
    }
    
    func rejectFriendRequest(requestId: String) async {
        do {
            try await repository.rejectFriendRequest(requestId: requestId)
        } catch {
            errorMessage = "Failed to reject request: \(error.localizedDescription)"
            showError = true
        }
    }
    
    func cancelFriendRequest(requestId: String, currentUserId: String) async {
        do {
            try await repository.cancelFriendRequest(requestId: requestId)
            await loadSentRequests(userId: currentUserId)
        } catch {
            errorMessage = "Failed to cancel request: \(error.localizedDescription)"
            showError = true
        }
    }
    
    // MARK: - Friends Management
    
    func removeFriend(currentUserId: String, friendId: String) async {
        do {
            try await repository.removeFriend(currentUserId: currentUserId, friendId: friendId)
        } catch {
            errorMessage = "Failed to remove friend: \(error.localizedDescription)"
            showError = true
        }
    }
    
    func blockUser(currentUserId: String, userId: String) async {
        do {
            try await repository.blockUser(currentUserId: currentUserId, userId: userId)
        } catch {
            errorMessage = "Failed to block user: \(error.localizedDescription)"
            showError = true
        }
    }
    
    // MARK: - User Info
    
    func getUser(userId: String) async -> UserModel? {
        do {
            return try await repository.getUser(userId: userId)
        } catch {
            print("Failed to fetch user: \(error)")
            return nil
        }
    }
    
    // MARK: - Search
    
    func searchUsers(query: String, currentUserId: String) async {
        guard !query.isEmpty else {
            searchResults = []
            return
        }
        
        isLoading = true
        
        do {
            searchResults = try await repository.searchUsers(query: query, currentUserId: currentUserId)
        } catch {
            errorMessage = "Search failed: \(error.localizedDescription)"
            showError = true
        }
        
        isLoading = false
    }
    
    func loadRecentUsers(currentUserId: String) async {
        isLoading = true
        
        do {
            searchResults = try await repository.getRecentUsers(currentUserId: currentUserId, limit: 20)
        } catch {
            errorMessage = "Failed to load users: \(error.localizedDescription)"
            showError = true
        }
        
        isLoading = false
    }
    
    func searchUsersByCollege(collegeId: String, currentUserId: String) async {
        isLoading = true
        
        do {
            searchResults = try await repository.searchUsersByCollege(collegeId: collegeId, currentUserId: currentUserId)
        } catch {
            errorMessage = "Search failed: \(error.localizedDescription)"
            showError = true
        }
        
        isLoading = false
    }
    
    func loadSuggestedFriends(currentUserId: String, collegeId: String?) async {
        do {
            suggestedFriends = try await repository.getSuggestedFriends(currentUserId: currentUserId, collegeId: collegeId, limit: 10)
        } catch {
            print("Failed to load suggestions: \(error)")
        }
    }
    
    // MARK: - Status Check
    
    func getFriendshipStatus(currentUserId: String, otherUserId: String) async -> FriendshipStatus? {
        print("🔍 Getting friendship status between \(currentUserId) and \(otherUserId)")
        do {
            let status = try await repository.getFriendshipStatus(currentUserId: currentUserId, otherUserId: otherUserId)
            print("📊 Friendship status result: \(String(describing: status))")
            return status
        } catch {
            print("❌ Error getting friendship status: \(error.localizedDescription)")
            return nil
        }
    }
    
    func areFriends(userId1: String, userId2: String) async -> Bool {
        do {
            return try await repository.areFriends(userId1: userId1, userId2: userId2)
        } catch {
            return false
        }
    }
    
    // MARK: - Private Methods
    
    private func loadSentRequests(userId: String) async {
        do {
            sentRequests = try await repository.fetchSentRequests(userId: userId)
        } catch {
            print("Failed to load sent requests: \(error)")
        }
    }
}
