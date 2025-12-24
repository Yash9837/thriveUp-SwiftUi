//
//  SocialModels.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import Foundation
import FirebaseFirestore

// MARK: - Type Aliases for Repository Compatibility
typealias FlickPostModel = Post

// Legacy model - kept for backward compatibility
struct LegacyFriendRequest: Identifiable, Codable {
    let id: String
    let fromUserID: String
    let toUserID: String
    let fromUserName: String?
    let toUserName: String?
    let timestamp: Date?
    
    static func fromFirestore(_ document: DocumentSnapshot) -> LegacyFriendRequest? {
        guard let data = document.data() else { return nil }
        
        return LegacyFriendRequest(
            id: document.documentID,
            fromUserID: data["fromUserID"] as? String ?? "",
            toUserID: data["toUserID"] as? String ?? "",
            fromUserName: data["fromUserName"] as? String,
            toUserName: data["toUserName"] as? String,
            timestamp: (data["timestamp"] as? Timestamp)?.dateValue()
        )
    }
}

struct Friend: Identifiable, Codable {
    let id: String
    let userID: String
    let friendID: String
    let friendName: String?
    let friendImageURL: String?
    let timestamp: Date?
    
    static func fromFirestore(_ document: DocumentSnapshot) -> Friend? {
        guard let data = document.data() else { return nil }
        
        return Friend(
            id: document.documentID,
            userID: data["userID"] as? String ?? "",
            friendID: data["friendID"] as? String ?? "",
            friendName: data["friendName"] as? String,
            friendImageURL: data["friendImageURL"] as? String,
            timestamp: (data["timestamp"] as? Timestamp)?.dateValue()
        )
    }
}
