//
//  FriendsRepository.swift
//  ThriveUp
//
//  Created on 12/22/25.
//

import Foundation
import Combine
import FirebaseFirestore
import FirebaseAuth

class FriendsRepository: ObservableObject {
    
    private let db = Firestore.firestore()
    
    @Published var friends: [Friendship] = []
    @Published var pendingRequests: [FriendRequest] = []
    @Published var sentRequests: [FriendRequest] = []
    
    // MARK: - Friend Requests
    
    /// Send a friend request
    func sendFriendRequest(from currentUserId: String, currentUserName: String, currentUserImageUrl: String?, currentUserCollegeId: String?, to targetUser: UserModel) async throws -> String {
        print("🔍 Checking for existing friend request...")
        
        // Check if request already exists
        let existing = try await db.collection("friendRequests")
            .whereField("fromUserId", isEqualTo: currentUserId)
            .whereField("toUserId", isEqualTo: targetUser.id)
            .whereField("status", isEqualTo: "pending")
            .getDocuments()
        
        if !existing.documents.isEmpty {
            print("⚠️ Friend request already exists")
            throw NSError(domain: "", code: -1, userInfo: [NSLocalizedDescriptionKey: "Friend request already sent"])
        }
        
        print("🔍 Checking if already friends...")
        
        // Check if already friends
        let alreadyFriends = try await areFriends(userId1: currentUserId, userId2: targetUser.id)
        if alreadyFriends {
            print("⚠️ Users are already friends")
            throw NSError(domain: "", code: -1, userInfo: [NSLocalizedDescriptionKey: "Already friends"])
        }
        
        print("📝 Creating friend request document with recipient details...")
        
        let request = FriendRequest(
            fromUserId: currentUserId,
            fromUserName: currentUserName,
            fromUserImageUrl: currentUserImageUrl,
            fromUserCollegeId: currentUserCollegeId,
            toUserId: targetUser.id,
            toUserName: targetUser.name,
            toUserImageUrl: targetUser.profileImageURL,
            toUserCollegeId: targetUser.college ?? targetUser.collegeId // Try both fields
        )
        
        let docRef = try await db.collection("friendRequests").addDocument(data: request.toFirestore())
        
        print("✅ Friend request document created: \(docRef.documentID)")
        print("🔔 Creating notification...")
        
        // Create notification for recipient
        try await createFriendRequestNotification(requestId: docRef.documentID, from: currentUserId, to: targetUser.id)
        
        print("✅ Notification created successfully")
        
        return docRef.documentID
    }
    
    /// Accept a friend request
    func acceptFriendRequest(requestId: String, request: FriendRequest) async throws {
        // Update request status
        try await db.collection("friendRequests").document(requestId).updateData([
            "status": FriendshipStatus.accepted.rawValue,
            "respondedAt": FieldValue.serverTimestamp()
        ])
        
        // Create friendship records for both users
        let friendship1 = Friendship(
            userId: request.toUserId,
            friendId: request.fromUserId,
            friendName: request.fromUserName,
            friendImageUrl: request.fromUserImageUrl,
            friendCollegeId: request.fromUserCollegeId
        )
        
        // Get the requester's details for friendship2
        let fromUserDoc = try await db.collection("users").document(request.fromUserId).getDocument()
        let toUserDoc = try await db.collection("users").document(request.toUserId).getDocument()
        
        let toUserName = toUserDoc.data()?["name"] as? String ?? ""
        let toUserImageUrl = toUserDoc.data()?["profileImageURL"] as? String
        // Handle multiple field name variations for collegeId
        let toUserCollegeId = toUserDoc.data()?["college"] as? String ?? 
                              toUserDoc.data()?["university"] as? String ?? 
                              toUserDoc.data()?["college_id"] as? String ?? 
                              toUserDoc.data()?["collegeId"] as? String
        
        let friendship2 = Friendship(
            userId: request.fromUserId,
            friendId: request.toUserId,
            friendName: toUserName,
            friendImageUrl: toUserImageUrl,
            friendCollegeId: toUserCollegeId
        )
        
        // Save both friendships
        try await db.collection("friendships").addDocument(data: friendship1.toFirestore())
        try await db.collection("friendships").addDocument(data: friendship2.toFirestore())
        
        // Create notification
        try await createFriendAcceptedNotification(from: request.toUserId, to: request.fromUserId)
    }
    
    /// Reject a friend request
    func rejectFriendRequest(requestId: String) async throws {
        try await db.collection("friendRequests").document(requestId).updateData([
            "status": FriendshipStatus.rejected.rawValue,
            "respondedAt": FieldValue.serverTimestamp()
        ])
    }
    
    /// Cancel a sent friend request
    func cancelFriendRequest(requestId: String) async throws {
        try await db.collection("friendRequests").document(requestId).delete()
    }
    
    // MARK: - Friends Management
    
    /// Remove a friend
    func removeFriend(currentUserId: String, friendId: String) async throws {
        // Delete both friendship records
        let snapshot1 = try await db.collection("friendships")
            .whereField("userId", isEqualTo: currentUserId)
            .whereField("friendId", isEqualTo: friendId)
            .getDocuments()
        
        let snapshot2 = try await db.collection("friendships")
            .whereField("userId", isEqualTo: friendId)
            .whereField("friendId", isEqualTo: currentUserId)
            .getDocuments()
        
        let batch = db.batch()
        snapshot1.documents.forEach { batch.deleteDocument($0.reference) }
        snapshot2.documents.forEach { batch.deleteDocument($0.reference) }
        try await batch.commit()
    }
    
    /// Block a user
    func blockUser(currentUserId: String, userId: String) async throws {
        // Remove friendship if exists
        try await removeFriend(currentUserId: currentUserId, friendId: userId)
        
        // Add to blocked list
        try await db.collection("users").document(currentUserId).updateData([
            "blockedUsers": FieldValue.arrayUnion([userId])
        ])
    }
    
    /// Unblock a user
    func unblockUser(currentUserId: String, userId: String) async throws {
        try await db.collection("users").document(currentUserId).updateData([
            "blockedUsers": FieldValue.arrayRemove([userId])
        ])
    }

    // MARK: - Report (App Store guideline 1.2)

    /// Report a user, message, story or post. Writes to /reports for moderation review.
    /// `targetType` examples: "user", "message", "story", "post".
    /// `targetId` is the Firestore doc ID of the offending object (or the userId for "user").
    func reportContent(
        reporterId: String,
        targetType: String,
        targetId: String,
        targetOwnerId: String?,
        reason: String,
        details: String?
    ) async throws {
        var data: [String: Any] = [
            "reporterId": reporterId,
            "targetType": targetType,
            "targetId": targetId,
            "reason": reason,
            "status": "pending",
            "createdAt": Timestamp(date: Date())
        ]
        if let owner = targetOwnerId { data["targetOwnerId"] = owner }
        if let details, !details.isEmpty { data["details"] = details }

        try await db.collection("reports").addDocument(data: data)
    }

    // MARK: - Fetch Operations
    
    /// Fetch all friends for a user
    func fetchFriends(userId: String) async throws -> [Friendship] {
        let snapshot = try await db.collection("friendships")
            .whereField("userId", isEqualTo: userId)
            .order(by: "createdAt", descending: true)
            .getDocuments()
        
        return snapshot.documents.compactMap { Friendship.fromFirestore($0) }
    }
    
    /// Fetch pending friend requests (received)
    func fetchPendingRequests(userId: String) async throws -> [FriendRequest] {
        let snapshot = try await db.collection("friendRequests")
            .whereField("toUserId", isEqualTo: userId)
            .whereField("status", isEqualTo: "pending")
            .order(by: "createdAt", descending: true)
            .getDocuments()
        
        return snapshot.documents.compactMap { FriendRequest.fromFirestore($0) }
    }
    
    /// Fetch sent friend requests
    func fetchSentRequests(userId: String) async throws -> [FriendRequest] {
        let snapshot = try await db.collection("friendRequests")
            .whereField("fromUserId", isEqualTo: userId)
            .whereField("status", isEqualTo: "pending")
            .order(by: "createdAt", descending: true)
            .getDocuments()
        
        return snapshot.documents.compactMap { FriendRequest.fromFirestore($0) }
    }
    
    /// Check if two users are friends
    func areFriends(userId1: String, userId2: String) async throws -> Bool {
        let snapshot = try await db.collection("friendships")
            .whereField("userId", isEqualTo: userId1)
            .whereField("friendId", isEqualTo: userId2)
            .limit(to: 1)
            .getDocuments()
        
        return !snapshot.documents.isEmpty
    }
    
    /// Get friendship status between two users
    func getFriendshipStatus(currentUserId: String, otherUserId: String) async throws -> FriendshipStatus? {
        // Check if friends
        if try await areFriends(userId1: currentUserId, userId2: otherUserId) {
            return .accepted
        }
        
        // Check for pending request (sent)
        let sentRequest = try await db.collection("friendRequests")
            .whereField("fromUserId", isEqualTo: currentUserId)
            .whereField("toUserId", isEqualTo: otherUserId)
            .whereField("status", isEqualTo: "pending")
            .limit(to: 1)
            .getDocuments()
        
        if !sentRequest.documents.isEmpty {
            return .pending
        }
        
        // Check for pending request (received)
        let receivedRequest = try await db.collection("friendRequests")
            .whereField("fromUserId", isEqualTo: otherUserId)
            .whereField("toUserId", isEqualTo: currentUserId)
            .whereField("status", isEqualTo: "pending")
            .limit(to: 1)
            .getDocuments()
        
        if !receivedRequest.documents.isEmpty {
            return .pending
        }
        
        return nil
    }
    
    // MARK: - Search Users
    
    /// Get user by ID
    func getUser(userId: String) async throws -> UserModel? {
        let document = try await db.collection("users").document(userId).getDocument()
        return UserModel.fromFirestore(document)
    }
    
    /// Search users by name
    func searchUsers(query: String, currentUserId: String, limit: Int = 20) async throws -> [UserModel] {
        guard !query.isEmpty else { return [] }
        
        let snapshot = try await db.collection("users")
            .order(by: "name")
            .limit(to: limit)
            .getDocuments()
        
        let users = snapshot.documents.compactMap { UserModel.fromFirestore($0) }
        
        // Filter by name containing query and exclude current user
        return users.filter { user in
            user.id != currentUserId &&
            user.name.lowercased().contains(query.lowercased())
        }
    }
    
    /// Get recent users (for initial load when no search query)
    func getRecentUsers(currentUserId: String, limit: Int = 20) async throws -> [UserModel] {
        let snapshot = try await db.collection("users")
            .order(by: "createdAt", descending: true)
            .limit(to: limit + 5) // Fetch extra in case some are filtered out
            .getDocuments()
        
        let users = snapshot.documents.compactMap { UserModel.fromFirestore($0) }
        
        // Exclude current user and take only the limit
        return users.filter { $0.id != currentUserId }.prefix(limit).map { $0 }
    }
    
    /// Search users by college ID
    func searchUsersByCollege(collegeId: String, currentUserId: String, limit: Int = 50) async throws -> [UserModel] {
        // Try both field name variations for backward compatibility
        let snapshot1 = try await db.collection("users")
            .whereField("college_id", isEqualTo: collegeId)
            .limit(to: limit)
            .getDocuments()
        
        let snapshot2 = try await db.collection("users")
            .whereField("collegeId", isEqualTo: collegeId)
            .limit(to: limit)
            .getDocuments()
        
        // Combine results and remove duplicates
        var usersDict: [String: UserModel] = [:]
        
        for doc in snapshot1.documents {
            if let user = UserModel.fromFirestore(doc), user.id != currentUserId {
                usersDict[user.id] = user
            }
        }
        
        for doc in snapshot2.documents {
            if let user = UserModel.fromFirestore(doc), user.id != currentUserId {
                usersDict[user.id] = user
            }
        }
        
        return Array(usersDict.values.prefix(limit))
    }
    
    /// Get suggested friends (same college, mutual friends, etc.)
    func getSuggestedFriends(currentUserId: String, collegeId: String?, limit: Int = 10) async throws -> [UserModel] {
        var users: [UserModel] = []
        
        // Get users from same college
        if let collegeId = collegeId {
            users = try await searchUsersByCollege(collegeId: collegeId, currentUserId: currentUserId, limit: limit)
        }
        
        // TODO: Add mutual friends logic
        
        return Array(users.prefix(limit))
    }
    
    // MARK: - Real-time Listeners
    
    func listenToFriends(userId: String) -> AsyncStream<[Friendship]> {
        AsyncStream { continuation in
            let listener = db.collection("friendships")
                .whereField("userId", isEqualTo: userId)
                .order(by: "createdAt", descending: true)
                .addSnapshotListener { snapshot, error in
                    guard let documents = snapshot?.documents else {
                        continuation.yield([])
                        return
                    }
                    
                    let friendships = documents.compactMap { Friendship.fromFirestore($0) }
                    continuation.yield(friendships)
                }
            
            continuation.onTermination = { _ in
                listener.remove()
            }
        }
    }
    
    func listenToPendingRequests(userId: String) -> AsyncStream<[FriendRequest]> {
        AsyncStream { continuation in
            let listener = db.collection("friendRequests")
                .whereField("toUserId", isEqualTo: userId)
                .whereField("status", isEqualTo: "pending")
                .order(by: "createdAt", descending: true)
                .addSnapshotListener { snapshot, error in
                    guard let documents = snapshot?.documents else {
                        continuation.yield([])
                        return
                    }
                    
                    let requests = documents.compactMap { FriendRequest.fromFirestore($0) }
                    continuation.yield(requests)
                }
            
            continuation.onTermination = { _ in
                listener.remove()
            }
        }
    }
    
    // MARK: - Helper Methods
    
    private func createFriendRequestNotification(requestId: String, from senderId: String, to recipientId: String) async throws {
        let notification: [String: Any] = [
            "type": "friend_request",
            "senderId": senderId,
            "recipientId": recipientId,
            "requestId": requestId,
            "timestamp": FieldValue.serverTimestamp(),
            "isRead": false
        ]
        
        try await db.collection("notifications").addDocument(data: notification)
    }
    
    private func createFriendAcceptedNotification(from senderId: String, to recipientId: String) async throws {
        let notification: [String: Any] = [
            "type": "friend_accepted",
            "senderId": senderId,
            "recipientId": recipientId,
            "timestamp": FieldValue.serverTimestamp(),
            "isRead": false
        ]
        
        try await db.collection("notifications").addDocument(data: notification)
    }
}
