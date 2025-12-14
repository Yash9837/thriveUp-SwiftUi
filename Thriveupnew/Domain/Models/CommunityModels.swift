//
//  CommunityModels.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import Foundation
import FirebaseFirestore

// MARK: - Type Aliases for Repository Compatibility
typealias UpdateModel = Update

struct Post: Identifiable, Codable {
    let id: String
    let userId: String
    let userName: String
    let userImageURL: String?
    let content: String
    let imageURL: String?
    let timestamp: Date
    var likeCount: Int
    var commentCount: Int
    var hasLiked: Bool
    var tags: [String]
    
    var postId: String { id }
    
    static func fromFirestore(_ document: DocumentSnapshot) -> Post? {
        guard let data = document.data() else { return nil }
        
        return Post(
            id: document.documentID,
            userId: data["userId"] as? String ?? "",
            userName: data["userName"] as? String ?? "",
            userImageURL: data["userImageURL"] as? String,
            content: data["content"] as? String ?? "",
            imageURL: data["imageURL"] as? String,
            timestamp: (data["timestamp"] as? Timestamp)?.dateValue() ?? Date(),
            likeCount: data["likeCount"] as? Int ?? 0,
            commentCount: data["commentCount"] as? Int ?? 0,
            hasLiked: data["hasLiked"] as? Bool ?? false,
            tags: data["tags"] as? [String] ?? []
        )
    }
    
    func toFirestore() -> [String: Any] {
        var dict: [String: Any] = [
            "userId": userId,
            "userName": userName,
            "content": content,
            "timestamp": Timestamp(date: timestamp),
            "likeCount": likeCount,
            "commentCount": commentCount,
            "tags": tags
        ]
        
        if let userImageURL = userImageURL {
            dict["userImageURL"] = userImageURL
        }
        if let imageURL = imageURL {
            dict["imageURL"] = imageURL
        }
        
        return dict
    }
}

struct Comment: Identifiable, Codable {
    let id: String
    let postId: String
    let userId: String
    let userName: String
    let userImageURL: String?
    let content: String
    let timestamp: Date
    var likeCount: Int
    
    static func fromFirestore(_ document: DocumentSnapshot) -> Comment? {
        guard let data = document.data() else { return nil }
        
        return Comment(
            id: document.documentID,
            postId: data["postId"] as? String ?? "",
            userId: data["userId"] as? String ?? "",
            userName: data["userName"] as? String ?? "",
            userImageURL: data["userImageURL"] as? String,
            content: data["content"] as? String ?? "",
            timestamp: (data["timestamp"] as? Timestamp)?.dateValue() ?? Date(),
            likeCount: data["likeCount"] as? Int ?? 0
        )
    }
    
    func toFirestore() -> [String: Any] {
        var dict: [String: Any] = [
            "postId": postId,
            "userId": userId,
            "userName": userName,
            "content": content,
            "timestamp": Timestamp(date: timestamp),
            "likeCount": likeCount
        ]
        
        if let userImageURL = userImageURL {
            dict["userImageURL"] = userImageURL
        }
        
        return dict
    }
}

struct Update: Identifiable, Codable {
    let id: String
    let title: String
    let content: String
    let imageURL: String?
    let timestamp: Date
    let category: String?
    
    static func fromFirestore(_ document: DocumentSnapshot) -> Update? {
        guard let data = document.data() else { return nil }
        
        return Update(
            id: document.documentID,
            title: data["title"] as? String ?? "",
            content: data["content"] as? String ?? "",
            imageURL: data["imageURL"] as? String,
            timestamp: (data["timestamp"] as? Timestamp)?.dateValue() ?? Date(),
            category: data["category"] as? String
        )
    }
    
    func toFirestore() -> [String: Any] {
        var dict: [String: Any] = [
            "title": title,
            "content": content,
            "timestamp": Timestamp(date: timestamp)
        ]
        
        if let imageURL = imageURL {
            dict["imageURL"] = imageURL
        }
        if let category = category {
            dict["category"] = category
        }
        
        return dict
    }
}
