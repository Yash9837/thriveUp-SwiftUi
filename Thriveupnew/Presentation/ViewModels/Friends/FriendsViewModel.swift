//
//  FriendsViewModel.swift
//  ThriveUp
//
//  Created on 12/22/25.
//

import SwiftUI
import Combine
import FirebaseAuth

@MainActor
class FriendsViewModel: ObservableObject {
    @Published var friends: [Friendship] = []
    @Published var pendingRequests: [FriendRequest] = []
    @Published var sentRequests: [FriendRequest] = []
    @Published var searchResults: [UserModel] = []
    @Published var suggestedFriends: [UserModel] = []
    
    // High-Fi Discovery
    @Published var groupedUsers: [String: [UserModel]] = [:]
    @Published var sortedCollegeSections: [String] = []
    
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
    
    func sendFriendRequest(from currentUser: UserModel, to targetUser: UserModel) async {
        // Removed isLoading = true to prevent full page refresh
        // Local state in the card handles the spinner
        
        print("📤 Sending friend request from \(currentUser.name) to \(targetUser.name)")
        
        do {
            let requestId = try await repository.sendFriendRequest(
                from: currentUser.id,
                currentUserName: currentUser.name,
                currentUserImageUrl: currentUser.profileImageURL,
                currentUserCollegeId: currentUser.collegeId,
                to: targetUser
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
        
        // Removed isLoading = false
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
    
    // Old searchUsers removed in favor of High-Fi logic below
    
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
    
    // MARK: - High-Fi Discovery Logic
    
    // Stories (Friends at Events)
    // MARK: - High-Fi Discovery Logic
    
    // Stories (Friends at Events)
    @Published var activeStories: [Story] = []
    @Published var myStories: [Story] = []
    @Published var viewedStoryIds: Set<String> = [] // Track viewed story IDs
    private let storiesRepository = StoriesRepository()
    private let chatRepository = ChatRepository()
    private var storyViewsTask: Task<Void, Never>?
    
    // Grouped stories by user (computed from activeStories)
    var groupedStories: [UserStoryGroup] {
        UserStoryGroup.groupStories(activeStories)
    }
    
    // Check if a story group has any unviewed stories
    func hasUnviewedStories(in group: UserStoryGroup) -> Bool {
        return group.stories.contains { !viewedStoryIds.contains($0.id) }
    }
    
    // Mark story as viewed
    func markStoryAsViewed(_ storyId: String) {
        viewedStoryIds.insert(storyId)
        if let uid = Auth.auth().currentUser?.uid, !uid.isEmpty {
            Task {
                try? await chatRepository.markStoryViewedRTDB(viewerUserId: uid, storyId: storyId)
            }
        }
    }
    
    // Load viewed stories from RTDB
    func loadViewedStories() {
        guard let uid = Auth.auth().currentUser?.uid, !uid.isEmpty else { return }
        storyViewsTask?.cancel()
        storyViewsTask = Task {
            for await viewed in chatRepository.listenStoryViewsRTDB(viewerUserId: uid) {
                await MainActor.run {
                    self.viewedStoryIds = viewed
                }
            }
        }
    }
    
    func loadStories(currentUserId: String) async {
        
        do {
            // 1. Get Friend IDs
            let friendsList = try await repository.fetchFriends(userId: currentUserId)
            let friendIds = friendsList.map { $0.friendId }
            
            print("[Stories] Loading stories for friendIds: \(friendIds)")
            
            // 2. Fetch Friends' Stories
            let friendStories = try await storiesRepository.fetchStories(userIds: friendIds)
            
            print("[Stories] Fetched \(friendStories.count) friend stories")
            
            // 3. Fetch My Stories (uses simpler query - no composite index needed)
            let myStoriesFetched = try await storiesRepository.fetchUserStories(userId: currentUserId)
            
            print("[Stories] Fetched \(myStoriesFetched.count) my stories")
            
            // Update UI
            await MainActor.run {
                self.activeStories = friendStories
                self.myStories = myStoriesFetched
            }
            
        } catch {
            print("[Stories] Failed to load stories: \(error)")
        }
    }
    
    // Delete own story
    func deleteStory(_ story: Story) async {
        do {
            try await storiesRepository.deleteStory(storyId: story.id)
            await MainActor.run {
                myStories.removeAll { $0.id == story.id }
            }
        } catch {
            print("[Stories] Failed to delete story: \(error)")
        }
    }
    
    private let storageRepository = StorageRepository()
    private let registrationRepository = RegistrationRepository()
    private let eventRepository = EventRepository()
    
    @Published var confirmedEvents: [EventModel] = []
    
    func fetchConfirmedEvents(userId: String) async {
        do {
            // 1. Get confirmed registrations
            let registrations = try await registrationRepository.fetchUserRegistrations(userId: userId)
            let confirmedRegs = registrations.filter { $0.status == "confirmed" }
            let eventIds = Set(confirmedRegs.map { $0.eventId })
            
            // 2. Fetch Event Details
            var fetchedEvents: [EventModel] = []
            
            // Using TaskGroup for concurrent fetching
            try await withThrowingTaskGroup(of: EventModel?.self) { group in
                for eventId in eventIds {
                    group.addTask {
                        return try await self.eventRepository.fetchEvent(eventId: eventId)
                    }
                }
                
                for try await event in group {
                    if let event = event {
                        fetchedEvents.append(event)
                    }
                }
            }
            
            // 3. Update UI
            await MainActor.run {
                self.confirmedEvents = fetchedEvents.sorted(by: { $0.date > $1.date }) // Sort by date
            }
            
        } catch {
            print("Failed to fetch confirmed events: \(error)")
        }
    }
    
    func postStory(user: UserModel, image: UIImage?, eventId: String? = nil, eventName: String? = nil) async {
        guard let image = image, let imageData = image.jpegData(compressionQuality: 0.7) else {
            print("❌ Invalid image data")
            return
        }
        
        do {
            // 1. Upload to Firebase Storage
            let downloadUrl = try await storageRepository.uploadImage(data: imageData, folder: "stories")
            print("✅ Story Image Uploaded: \(downloadUrl)")
            
            // 2. Create Story Record
            let newStory = Story(
                userId: user.id,
                userName: user.name,
                userImage: user.profileImageURL,
                mediaUrl: downloadUrl,
                eventId: eventId,
                eventName: eventName // nil for skip/just vibing
            )
            
            // 3. Save to Firestore
            try await storiesRepository.addStory(story: newStory)
            
            // 4. Refresh UI
            await loadStories(currentUserId: user.id)
            
        } catch {
            print("❌ Failed to post story: \(error.localizedDescription)")
            await MainActor.run {
                self.errorMessage = "Failed to upload story."
                self.showError = true
            }
        }
    }
    
    func loadGroupedDiscovery(currentUserId: String) async {
        isLoading = true
        do {
            // 1. Get ALL recent users (Limit 100 to avoid endless scroll)
            let allUsers = try await repository.getRecentUsers(currentUserId: currentUserId, limit: 100)
            
            // 2. Get Current Friends IDs to EXCLUDE them
            let friendsList = try await repository.fetchFriends(userId: currentUserId)
            let friendIds = Set(friendsList.map { $0.friendId })
            
            // 3. Filter: Exclude Self and Friends
            let unknownUsers = allUsers.filter { user in
                user.id != currentUserId && !friendIds.contains(user.id)
            }
            
            // 4. Update Search Results (Main Directory) -> Limit to 50
            self.searchResults = Array(unknownUsers.prefix(50))
            
            // 5. Suggestions (Spotlight) can be same pool or algorithmic
            self.suggestedFriends = Array(unknownUsers.shuffled().prefix(10))
            
        } catch {
            errorMessage = "Failed to load explore feed: \(error.localizedDescription)"
        }
        isLoading = false
    }
    
    func searchUsers(query: String, currentUserId: String) async {
        guard !query.isEmpty else {
            await loadGroupedDiscovery(currentUserId: currentUserId)
            return
        }
        
        isLoading = true
        do {
            // Unfiltered search including friends? Or Excluding?
            // User asked for "unknowns" in explore. So we should probably fetch results and filter friends.
            let results = try await repository.searchUsers(query: query, currentUserId: currentUserId)
            
            // Filter out friends
            let friendsList = try await repository.fetchFriends(userId: currentUserId)
            let friendIds = Set(friendsList.map { $0.friendId })
            
            self.searchResults = results.filter { $0.id != currentUserId && !friendIds.contains($0.id) }
            
        } catch {
            errorMessage = "Search failed: \(error.localizedDescription)"
        }
        isLoading = false
    }

    // MARK: - Status Check

    func getFriendshipStatus(currentUserId: String, otherUserId: String) async -> FriendshipStatus? {
        // Don't show a friendship UI for yourself.
        guard currentUserId != otherUserId else { return nil }

        // 1. Check the locally-cached friend list first (fast path).
        if friends.contains(where: { $0.friendId == otherUserId }) {
            return .accepted
        }

        // 2. Check locally-cached pending requests (both directions).
        let isOutgoingPending = sentRequests.contains { ($0.toUserId == otherUserId) && ($0.status == .pending) }
        let isIncomingPending = pendingRequests.contains { ($0.fromUserId == otherUserId) && ($0.status == .pending) }
        if isOutgoingPending || isIncomingPending {
            return .pending
        }

        // 3. Fall back to a fresh repository lookup so profiles opened from
        //    discovery/search (where caches may be empty) still show the
        //    correct status.
        do {
            return try await repository.getFriendshipStatus(currentUserId: currentUserId, otherUserId: otherUserId)
        } catch {
            print("getFriendshipStatus failed: \(error)")
            return nil
        }
    }

    func areFriends(userId1: String, userId2: String) async -> Bool {
        // Cache-first
        if friends.contains(where: { $0.friendId == userId2 || $0.userId == userId2 }) {
            return true
        }
        do {
            return try await repository.areFriends(userId1: userId1, userId2: userId2)
        } catch {
            print("areFriends failed: \(error)")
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
