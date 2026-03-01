//
//  SocialRepository.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import Foundation
import FirebaseFirestore
import FirebaseStorage
import Combine

class SocialRepository: ObservableObject {
    
    private let db = Firestore.firestore()
    private let storage = Storage.storage()
    
    @Published var flickPosts: [FlickPostModel] = []
    
    // MARK: - Flick Post CRUD Operations
    
    func createFlickPost(_ post: FlickPostModel) async throws -> String {
        let docRef = try await db.collection("flickPosts").addDocument(data: post.toFirestore())
        
        try await docRef.updateData(["flickId": docRef.documentID])
        
        return docRef.documentID
    }
    
    func fetchFlickPost(flickId: String) async throws -> FlickPostModel? {
        let document = try await db.collection("flickPosts").document(flickId).getDocument()
        return FlickPostModel.fromFirestore(document)
    }
    
    func fetchAllFlickPosts(limit: Int = 50) async throws -> [FlickPostModel] {
        let snapshot = try await db.collection("flickPosts")
            .order(by: "timestamp", descending: true)
            .limit(to: limit)
            .getDocuments()
        
        return snapshot.documents.compactMap { FlickPostModel.fromFirestore($0) }
    }
    
    func fetchUserFlickPosts(userId: String, limit: Int = 50) async throws -> [FlickPostModel] {
        let snapshot = try await db.collection("flickPosts")
            .whereField("userId", isEqualTo: userId)
            .order(by: "timestamp", descending: true)
            .limit(to: limit)
            .getDocuments()
        
        return snapshot.documents.compactMap { FlickPostModel.fromFirestore($0) }
    }
    
    func deleteFlickPost(flickId: String) async throws {
        // Get the post to delete media
        if let post = try await fetchFlickPost(flickId: flickId),
           let imageURL = post.imageURL {
            // Delete from storage
            let storageRef = storage.reference(forURL: imageURL)
            try? await storageRef.delete()
        }
        
        try await db.collection("flickPosts").document(flickId).delete()
    }
    
    // MARK: - Like Operations
    
    func likeFlickPost(flickId: String, userId: String) async throws {
        try await db.collection("flickPosts").document(flickId).updateData([
            "likes": FieldValue.arrayUnion([userId]),
            "likeCount": FieldValue.increment(Int64(1))
        ])
    }
    
    func unlikeFlickPost(flickId: String, userId: String) async throws {
        try await db.collection("flickPosts").document(flickId).updateData([
            "likes": FieldValue.arrayRemove([userId]),
            "likeCount": FieldValue.increment(Int64(-1))
        ])
    }
    
    // MARK: - View Count
    
    func incrementViewCount(flickId: String) async throws {
        try await db.collection("flickPosts").document(flickId).updateData([
            "viewCount": FieldValue.increment(Int64(1))
        ])
    }
    
    // MARK: - Media Upload
    
    func uploadFlickMedia(userId: String, mediaData: Data, isVideo: Bool) async throws -> String {
        let fileExtension = isVideo ? "mp4" : "jpg"
        let fileName = "\(UUID().uuidString).\(fileExtension)"
        let storageRef = storage.reference().child("flick_media/\(userId)/\(fileName)")
        
        let metadata = StorageMetadata()
        metadata.contentType = isVideo ? "video/mp4" : "image/jpeg"
        
        _ = try await storageRef.putDataAsync(mediaData, metadata: metadata)
        let downloadURL = try await storageRef.downloadURL()
        
        return downloadURL.absoluteString
    }
    
    // MARK: - Feed Operations
    
    func fetchFlickFeed(excludeUserId: String? = nil, limit: Int = 20) async throws -> [FlickPostModel] {
        var query = db.collection("flickPosts")
            .order(by: "timestamp", descending: true)
            .limit(to: limit)
        
        let snapshot = try await query.getDocuments()
        var posts = snapshot.documents.compactMap { FlickPostModel.fromFirestore($0) }
        
        // Filter out user's own posts if needed
        if let userId = excludeUserId {
            posts = posts.filter { $0.userId != userId }
        }
        
        return posts
    }
    
    // MARK: - Update Operations
    
    func createUpdate(_ update: UpdateModel) async throws -> String {
        let docRef = try await db.collection("updates").addDocument(data: update.toFirestore())
        
        try await docRef.updateData(["updateId": docRef.documentID])
        
        return docRef.documentID
    }
    
    func fetchUpdates(eventId: String, limit: Int = 50) async throws -> [UpdateModel] {
        let snapshot = try await db.collection("updates")
            .whereField("eventId", isEqualTo: eventId)
            .order(by: "timestamp", descending: true)
            .limit(to: limit)
            .getDocuments()
        
        return snapshot.documents.compactMap { UpdateModel.fromFirestore($0) }
    }
    
    func deleteUpdate(updateId: String) async throws {
        try await db.collection("updates").document(updateId).delete()
    }

    func updateUpdate(updateId: String, title: String, content: String, category: String?) async throws {
        var payload: [String: Any] = [
            "title": title,
            "content": content,
            "timestamp": FieldValue.serverTimestamp()
        ]
        if let category, !category.isEmpty {
            payload["category"] = category
        }
        try await db.collection("updates").document(updateId).updateData(payload)
    }
    
    // MARK: - Real-time Listeners
    
    func observeFlickPosts(limit: Int = 50, completion: @escaping ([FlickPostModel]) -> Void) -> ListenerRegistration {
        return db.collection("flickPosts")
            .order(by: "timestamp", descending: true)
            .limit(to: limit)
            .addSnapshotListener { snapshot, error in
                guard let snapshot = snapshot else {
                    completion([])
                    return
                }
                
                let posts = snapshot.documents.compactMap { FlickPostModel.fromFirestore($0) }
                completion(posts)
            }
    }
    
    func observeUpdates(eventId: String, completion: @escaping ([UpdateModel]) -> Void) -> ListenerRegistration {
        return db.collection("updates")
            .whereField("eventId", isEqualTo: eventId)
            .order(by: "timestamp", descending: true)
            .addSnapshotListener { snapshot, error in
                guard let snapshot = snapshot else {
                    completion([])
                    return
                }
                
                let updates = snapshot.documents.compactMap { UpdateModel.fromFirestore($0) }
                completion(updates)
            }
    }
}
