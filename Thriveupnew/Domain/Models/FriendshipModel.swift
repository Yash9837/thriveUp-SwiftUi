//
//  FriendshipModel.swift
//  ThriveUp
//
//  Created on 12/22/25.
//

import Foundation
import FirebaseFirestore

enum FriendshipStatus: String, Codable {
    case pending = "pending"
    case accepted = "accepted"
    case rejected = "rejected"
    case blocked = "blocked"
}

struct FriendRequest: Identifiable, Codable, Equatable {
    let id: String
    let fromUserId: String
    let fromUserName: String
    let fromUserImageUrl: String?
    let fromUserCollegeId: String?
    let toUserId: String
    // Recipient Details (Added for Sent Request UI)
    let toUserName: String?
    let toUserImageUrl: String?
    let toUserCollegeId: String?
    
    var status: FriendshipStatus
    let createdAt: Date
    var respondedAt: Date?
    
    init(id: String = UUID().uuidString,
         fromUserId: String,
         fromUserName: String,
         fromUserImageUrl: String? = nil,
         fromUserCollegeId: String? = nil,
         toUserId: String,
         toUserName: String? = nil,
         toUserImageUrl: String? = nil,
         toUserCollegeId: String? = nil,
         status: FriendshipStatus = .pending,
         createdAt: Date = Date(),
         respondedAt: Date? = nil) {
        self.id = id
        self.fromUserId = fromUserId
        self.fromUserName = fromUserName
        self.fromUserImageUrl = fromUserImageUrl
        self.fromUserCollegeId = fromUserCollegeId
        self.toUserId = toUserId
        self.toUserName = toUserName
        self.toUserImageUrl = toUserImageUrl
        self.toUserCollegeId = toUserCollegeId
        self.status = status
        self.createdAt = createdAt
        self.respondedAt = respondedAt
    }
    
    static func fromFirestore(_ document: DocumentSnapshot) -> FriendRequest? {
        guard let data = document.data() else { return nil }
        
        let statusString = data["status"] as? String ?? "pending"
        
        return FriendRequest(
            id: document.documentID,
            fromUserId: data["fromUserId"] as? String ?? "",
            fromUserName: data["fromUserName"] as? String ?? "",
            fromUserImageUrl: data["fromUserImageUrl"] as? String,
            fromUserCollegeId: data["fromUserCollegeId"] as? String,
            toUserId: data["toUserId"] as? String ?? "",
            toUserName: data["toUserName"] as? String,
            toUserImageUrl: data["toUserImageUrl"] as? String,
            toUserCollegeId: data["toUserCollegeId"] as? String,
            status: FriendshipStatus(rawValue: statusString) ?? .pending,
            createdAt: (data["createdAt"] as? Timestamp)?.dateValue() ?? Date(),
            respondedAt: (data["respondedAt"] as? Timestamp)?.dateValue()
        )
    }
    
    func toFirestore() -> [String: Any] {
        var dict: [String: Any] = [
            "fromUserId": fromUserId,
            "fromUserName": fromUserName,
            "toUserId": toUserId,
            "status": status.rawValue,
            "createdAt": Timestamp(date: createdAt)
        ]
        
        if let fromUserImageUrl = fromUserImageUrl {
            dict["fromUserImageUrl"] = fromUserImageUrl
        }
        if let fromUserCollegeId = fromUserCollegeId {
            dict["fromUserCollegeId"] = fromUserCollegeId
        }
        
        // Save recipient details if available
        if let toUserName = toUserName {
            dict["toUserName"] = toUserName
        }
        if let toUserImageUrl = toUserImageUrl {
            dict["toUserImageUrl"] = toUserImageUrl
        }
        if let toUserCollegeId = toUserCollegeId {
            dict["toUserCollegeId"] = toUserCollegeId
        }
        
        if let respondedAt = respondedAt {
            dict["respondedAt"] = Timestamp(date: respondedAt)
        }
        
        return dict
    }
}

struct Friendship: Identifiable, Codable, Equatable {
    let id: String
    let userId: String
    let friendId: String
    let friendName: String
    let friendImageUrl: String?
    let friendCollegeId: String?
    let createdAt: Date
    
    init(id: String = UUID().uuidString,
         userId: String,
         friendId: String,
         friendName: String,
         friendImageUrl: String? = nil,
         friendCollegeId: String? = nil,
         createdAt: Date = Date()) {
        self.id = id
        self.userId = userId
        self.friendId = friendId
        self.friendName = friendName
        self.friendImageUrl = friendImageUrl
        self.friendCollegeId = friendCollegeId
        self.createdAt = createdAt
    }
    
    static func fromFirestore(_ document: DocumentSnapshot) -> Friendship? {
        guard let data = document.data() else { return nil }
        
        return Friendship(
            id: document.documentID,
            userId: data["userId"] as? String ?? "",
            friendId: data["friendId"] as? String ?? "",
            friendName: data["friendName"] as? String ?? "",
            friendImageUrl: data["friendImageUrl"] as? String,
            friendCollegeId: data["friendCollegeId"] as? String,
            createdAt: (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
        )
    }
    
    func toFirestore() -> [String: Any] {
        var dict: [String: Any] = [
            "userId": userId,
            "friendId": friendId,
            "friendName": friendName,
            "createdAt": Timestamp(date: createdAt)
        ]
        
        if let friendImageUrl = friendImageUrl {
            dict["friendImageUrl"] = friendImageUrl
        }
        if let friendCollegeId = friendCollegeId {
            dict["friendCollegeId"] = friendCollegeId
        }
        
        return dict
    }
}
