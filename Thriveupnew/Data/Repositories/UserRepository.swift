//
//  UserRepository.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import Foundation
import FirebaseFirestore
import FirebaseAuth
import FirebaseStorage
import Combine

class UserRepository: ObservableObject {
    
    private let db = Firestore.firestore()
    private let storage = Storage.storage()
    
    @Published var currentUser: UserModel?
    
    // MARK: - User CRUD Operations
    
    func createUser(_ user: UserModel) async throws {
        print("💾 UserRepository.createUser - Creating user with ID: \(user.id)")
        let data = user.toFirestore()
        print("💾 Data to save: \(data)")
        
        do {
            try await db.collection("users").document(user.id).setData(data)
            print("✅ UserRepository.createUser - User document created successfully")
            self.currentUser = user
        } catch {
            print("❌ UserRepository.createUser - Error: \(error.localizedDescription)")
            throw error
        }
    }
    
    func updateUser(_ user: UserModel) async throws {
        try await db.collection("users").document(user.id).updateData(user.toFirestore())
        self.currentUser = user
    }
    
    func fetchUser(userId: String) async throws -> UserModel? {
        print("🔍 UserRepository.fetchUser - Fetching user: \(userId)")
        let document = try await db.collection("users").document(userId).getDocument()
        
        if !document.exists {
            print("❌ UserRepository.fetchUser - Document does not exist for userId: \(userId)")
            return nil
        }
        
        let user = UserModel.fromFirestore(document)
        if user != nil {
            print("✅ UserRepository.fetchUser - Successfully loaded user")
        } else {
            print("❌ UserRepository.fetchUser - Failed to parse user from document")
        }
        return user
    }
    
    func deleteUser(userId: String) async throws {
        try await db.collection("users").document(userId).delete()
    }
    
    func fetchCurrentUser() async throws -> UserModel? {
        guard let userId = Auth.auth().currentUser?.uid else {
            throw NSError(domain: "UserRepository", code: 401,
                         userInfo: [NSLocalizedDescriptionKey: "User not authenticated"])
        }
        
        let user = try await fetchUser(userId: userId)
        self.currentUser = user
        return user
    }
    
    // MARK: - Profile Operations
    
    func uploadProfileImageToStorage(userId: String, imageData: Data) async throws -> String {
        print("📤 Uploading image to Storage for user: \(userId)")
        let storageRef = storage.reference().child("profile_images/\(userId).jpg")
        
        let metadata = StorageMetadata()
        metadata.contentType = "image/jpeg"
        
        _ = try await storageRef.putDataAsync(imageData, metadata: metadata)
        let downloadURL = try await storageRef.downloadURL()
        
        print("✅ Image uploaded to Storage: \(downloadURL.absoluteString)")
        return downloadURL.absoluteString
    }
    
    func updateProfileImage(userId: String, imageData: Data) async throws -> String {
        let storageRef = storage.reference().child("profile_images/\(userId).jpg")
        
        let metadata = StorageMetadata()
        metadata.contentType = "image/jpeg"
        
        _ = try await storageRef.putDataAsync(imageData, metadata: metadata)
        let downloadURL = try await storageRef.downloadURL()
        
        try await db.collection("users").document(userId).updateData([
            "profileImageURL": downloadURL.absoluteString
        ])
        
        return downloadURL.absoluteString
    }
    
    func updateUserInterests(userId: String, interests: [String]) async throws {
        try await db.collection("users").document(userId).updateData([
            "interests": interests
        ])
    }
    
    func updateUserTechStack(userId: String, techStack: [String]) async throws {
        try await db.collection("users").document(userId).updateData([
            "techStack": techStack
        ])
    }
    
    func updateUserBio(userId: String, bio: String) async throws {
        try await db.collection("users").document(userId).updateData([
            "bio": bio
        ])
    }
    
    func uploadClubPhoto(userId: String, imageData: Data) async throws -> String {
        let storageRef = storage.reference().child("club_images/\(userId).jpg")
        
        let metadata = StorageMetadata()
        metadata.contentType = "image/jpeg"
        
        _ = try await storageRef.putDataAsync(imageData, metadata: metadata)
        let downloadURL = try await storageRef.downloadURL()
        
        return downloadURL.absoluteString
    }
    
    // MARK: - Search & Discovery
    
    func searchUsers(query: String, limit: Int = 20) async throws -> [UserModel] {
        let snapshot = try await db.collection("users")
            .whereField("name", isGreaterThanOrEqualTo: query)
            .whereField("name", isLessThanOrEqualTo: query + "\u{f8ff}")
            .limit(to: limit)
            .getDocuments()
        
        return snapshot.documents.compactMap { UserModel.fromFirestore($0) }
    }
    
    func fetchUsersByInterest(interest: String, limit: Int = 20) async throws -> [UserModel] {
        let snapshot = try await db.collection("users")
            .whereField("interests", arrayContains: interest)
            .limit(to: limit)
            .getDocuments()
        
        return snapshot.documents.compactMap { UserModel.fromFirestore($0) }
    }
    
    func fetchUsersByTechStack(tech: String, limit: Int = 20) async throws -> [UserModel] {
        let snapshot = try await db.collection("users")
            .whereField("techStack", arrayContains: tech)
            .limit(to: limit)
            .getDocuments()
        
        return snapshot.documents.compactMap { UserModel.fromFirestore($0) }
    }
    
    // MARK: - Bookmarks & Saved Items
    
    func addBookmark(userId: String, eventId: String) async throws {
        try await db.collection("users").document(userId).updateData([
            "bookmarkedEvents": FieldValue.arrayUnion([eventId])
        ])
    }
    
    func removeBookmark(userId: String, eventId: String) async throws {
        try await db.collection("users").document(userId).updateData([
            "bookmarkedEvents": FieldValue.arrayRemove([eventId])
        ])
    }
    
    func fetchBookmarkedEvents(userId: String) async throws -> [String] {
        let document = try await db.collection("users").document(userId).getDocument()
        return document.data()?["bookmarkedEvents"] as? [String] ?? []
    }
    
    // MARK: - Social Features
    
    func updateSwipePreferences(userId: String, lastSwipedEventId: String?) async throws {
        var updateData: [String: Any] = [:]
        if let eventId = lastSwipedEventId {
            updateData["lastSwipedEventId"] = eventId
        }
        try await db.collection("users").document(userId).updateData(updateData)
    }
    
    func fetchMultipleUsers(userIds: [String]) async throws -> [UserModel] {
        guard !userIds.isEmpty else { return [] }
        
        let chunks = userIds.chunked(into: 10) // Firestore 'in' query limit is 10
        var allUsers: [UserModel] = []
        
        for chunk in chunks {
            let snapshot = try await db.collection("users")
                .whereField(FieldPath.documentID(), in: chunk)
                .getDocuments()
            
            let users = snapshot.documents.compactMap { UserModel.fromFirestore($0) }
            allUsers.append(contentsOf: users)
        }
        
        return allUsers
    }
}

// MARK: - Helper Extensions

private extension Array {
    func chunked(into size: Int) -> [[Element]] {
        stride(from: 0, to: count, by: size).map {
            Array(self[$0..<Swift.min($0 + size, count)])
        }
    }
}
