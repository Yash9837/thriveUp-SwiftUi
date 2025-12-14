//
//  CommunityRepository.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import Foundation
import FirebaseFirestore
import Combine

class CommunityRepository: ObservableObject {
    
    private let db = Firestore.firestore()
    
    @Published var posts: [Post] = []
    
    // MARK: - Post CRUD Operations
    
    func createPost(_ post: Post) async throws -> String {
        let docRef = try await db.collection("communityPosts").addDocument(data: post.toFirestore())
        
        try await docRef.updateData(["postId": docRef.documentID])
        
        return docRef.documentID
    }
    
    func fetchPost(postId: String) async throws -> Post? {
        let document = try await db.collection("posts").document(postId).getDocument()
        return Post.fromFirestore(document)
    }
    
    func fetchAllPosts(limit: Int = 50) async throws -> [Post] {
        let snapshot = try await db.collection("communityPosts")
            .order(by: "timestamp", descending: true)
            .limit(to: limit)
            .getDocuments()
        
        return snapshot.documents.compactMap { Post.fromFirestore($0) }
    }
    
    func fetchUserPosts(userId: String, limit: Int = 50) async throws -> [Post] {
        let snapshot = try await db.collection("communityPosts")
            .whereField("userId", isEqualTo: userId)
            .order(by: "timestamp", descending: true)
            .limit(to: limit)
            .getDocuments()
        
        return snapshot.documents.compactMap { Post.fromFirestore($0) }
    }
    
    func updatePost(_ post: Post) async throws {
        try await db.collection("communityPosts").document(post.postId).updateData(post.toFirestore())
    }
    
    func deletePost(postId: String) async throws {
        // Delete all comments
        let commentsSnapshot = try await db.collection("communityPosts").document(postId)
            .collection("comments").getDocuments()
        
        let batch = db.batch()
        commentsSnapshot.documents.forEach { batch.deleteDocument($0.reference) }
        try await batch.commit()
        
        // Delete the post
        try await db.collection("communityPosts").document(postId).delete()
    }
    
    // MARK: - Like Operations
    
    func likePost(postId: String, userId: String) async throws {
        try await db.collection("communityPosts").document(postId).updateData([
            "likes": FieldValue.arrayUnion([userId]),
            "likeCount": FieldValue.increment(Int64(1))
        ])
    }
    
    func unlikePost(postId: String, userId: String) async throws {
        try await db.collection("communityPosts").document(postId).updateData([
            "likes": FieldValue.arrayRemove([userId]),
            "likeCount": FieldValue.increment(Int64(-1))
        ])
    }
    
    // MARK: - Comment Operations
    
    func addComment(postId: String, comment: Comment) async throws -> String {
        let docRef = try await db.collection("communityPosts").document(postId)
            .collection("comments").addDocument(data: comment.toFirestore())
        
        // Update post comment count
        try await db.collection("communityPosts").document(postId).updateData([
            "commentCount": FieldValue.increment(Int64(1))
        ])
        
        return docRef.documentID
    }
    
    func fetchComments(postId: String, limit: Int = 50) async throws -> [Comment] {
        let snapshot = try await db.collection("posts").document(postId)
            .collection("comments")
            .order(by: "timestamp", descending: false)
            .limit(to: limit)
            .getDocuments()
        
        return snapshot.documents.compactMap { Comment.fromFirestore($0) }
    }
    
    func deleteComment(postId: String, commentId: String) async throws {
        try await db.collection("communityPosts").document(postId)
            .collection("comments").document(commentId).delete()
        
        try await db.collection("communityPosts").document(postId).updateData([
            "commentCount": FieldValue.increment(Int64(-1))
        ])
    }
    
    // MARK: - Feed Queries
    
    func fetchFeedPosts(userInterests: [String], limit: Int = 20) async throws -> [Post] {
        guard !userInterests.isEmpty, let firstInterest = userInterests.first else {
            return try await fetchAllPosts(limit: limit)
        }
        
        let snapshot = try await db.collection("communityPosts")
            .whereField("tags", arrayContains: firstInterest)
            .order(by: "timestamp", descending: true)
            .limit(to: limit)
            .getDocuments()
        
        return snapshot.documents.compactMap { Post.fromFirestore($0) }
    }
    
    func searchPosts(query: String, limit: Int = 20) async throws -> [Post] {
        let snapshot = try await db.collection("communityPosts")
            .whereField("content", isGreaterThanOrEqualTo: query)
            .whereField("content", isLessThanOrEqualTo: query + "\u{f8ff}")
            .limit(to: limit)
            .getDocuments()
        
        return snapshot.documents.compactMap { Post.fromFirestore($0) }
    }
    
    func fetchPostsByTags(tags: [String], limit: Int = 20) async throws -> [Post] {
        guard let firstTag = tags.first else { return [] }
        
        let snapshot = try await db.collection("communityPosts")
            .whereField("tags", arrayContains: firstTag)
            .order(by: "timestamp", descending: true)
            .limit(to: limit)
            .getDocuments()
        
        let posts = snapshot.documents.compactMap { Post.fromFirestore($0) }
        
        // Filter locally for multiple tags
        if tags.count > 1 {
            return posts.filter { post in
                return tags.allSatisfy { post.tags.contains($0) }
            }
        }
        
        return posts
    }
    
    // MARK: - Real-time Listeners
    
    func observePosts(limit: Int = 50, completion: @escaping ([Post]) -> Void) -> ListenerRegistration {
        return db.collection("communityPosts")
            .order(by: "timestamp", descending: true)
            .limit(to: limit)
            .addSnapshotListener { snapshot, error in
                guard let snapshot = snapshot else {
                    completion([])
                    return
                }
                
                let posts = snapshot.documents.compactMap { Post.fromFirestore($0) }
                completion(posts)
            }
    }
    
    func observeComments(postId: String, completion: @escaping ([Comment]) -> Void) -> ListenerRegistration {
        return db.collection("communityPosts").document(postId)
            .collection("comments")
            .order(by: "timestamp", descending: false)
            .addSnapshotListener { snapshot, error in
                guard let snapshot = snapshot else {
                    completion([])
                    return
                }
                
                let comments = snapshot.documents.compactMap { Comment.fromFirestore($0) }
                completion(comments)
            }
    }
}
