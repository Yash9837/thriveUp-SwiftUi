//
//  GroupModels.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import Foundation
import FirebaseFirestore

// MARK: - Type Aliases for Repository Compatibility
typealias EventGroupModel = EventGroup
typealias UserGroupModel = UserGroup
typealias GroupMemberModel = GroupMessage

// MARK: - Event Group

struct EventGroup: Identifiable, Codable {
    let id: String
    let eventId: String
    let eventName: String
    let name: String
    let description: String?
    let createdBy: String
    let createdByName: String
    let memberIds: [String]
    let memberNames: [String]
    let imageURL: String?
    let createdAt: Date
    
    static func fromFirestore(_ document: DocumentSnapshot) -> EventGroup? {
        guard let data = document.data() else { return nil }
        
        return EventGroup(
            id: document.documentID,
            eventId: data["eventId"] as? String ?? "",
            eventName: data["eventName"] as? String ?? "",
            name: data["name"] as? String ?? "",
            description: data["description"] as? String,
            createdBy: data["createdBy"] as? String ?? "",
            createdByName: data["createdByName"] as? String ?? "",
            memberIds: data["memberIds"] as? [String] ?? [],
            memberNames: data["memberNames"] as? [String] ?? [],
            imageURL: data["imageURL"] as? String,
            createdAt: (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
        )
    }
    
    func toFirestore() -> [String: Any] {
        return [
            "eventId": eventId,
            "eventName": eventName,
            "name": name,
            "description": description as Any,
            "createdBy": createdBy,
            "createdByName": createdByName,
            "memberIds": memberIds,
            "memberNames": memberNames,
            "imageURL": imageURL as Any,
            "createdAt": FieldValue.serverTimestamp()
        ]
    }
}

// MARK: - User Group

struct UserGroup: Identifiable, Codable {
    let id: String
    let name: String
    let description: String?
    let createdBy: String
    let createdByName: String
    let memberIds: [String]
    let memberNames: [String]
    let imageURL: String?
    let createdAt: Date
    
    static func fromFirestore(_ document: DocumentSnapshot) -> UserGroup? {
        guard let data = document.data() else { return nil }
        
        return UserGroup(
            id: document.documentID,
            name: data["name"] as? String ?? "",
            description: data["description"] as? String,
            createdBy: data["createdBy"] as? String ?? "",
            createdByName: data["createdByName"] as? String ?? "",
            memberIds: data["memberIds"] as? [String] ?? [],
            memberNames: data["memberNames"] as? [String] ?? [],
            imageURL: data["imageURL"] as? String,
            createdAt: (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
        )
    }
    
    func toFirestore() -> [String: Any] {
        return [
            "name": name,
            "description": description as Any,
            "createdBy": createdBy,
            "createdByName": createdByName,
            "memberIds": memberIds,
            "memberNames": memberNames,
            "imageURL": imageURL as Any,
            "createdAt": FieldValue.serverTimestamp()
        ]
    }
}

// MARK: - Group Message

struct GroupMessage: Identifiable, Equatable {
    let id: String
    let groupId: String
    let senderId: String
    let senderName: String
    let senderImageURL: String?
    let text: String?
    let imageURL: String?
    let timestamp: Date
    let isSender: Bool
    
    static func fromFirestore(_ document: DocumentSnapshot, currentUserId: String) -> GroupMessage? {
        guard let data = document.data() else { return nil }
        
        let senderId = data["senderId"] as? String ?? ""
        return GroupMessage(
            id: document.documentID,
            groupId: data["groupId"] as? String ?? "",
            senderId: senderId,
            senderName: data["senderName"] as? String ?? "",
            senderImageURL: data["senderImageURL"] as? String,
            text: data["text"] as? String,
            imageURL: data["imageURL"] as? String,
            timestamp: (data["timestamp"] as? Timestamp)?.dateValue() ?? Date(),
            isSender: senderId == currentUserId
        )
    }
    
    func toFirestore() -> [String: Any] {
        var dict: [String: Any] = [
            "groupId": groupId,
            "senderId": senderId,
            "senderName": senderName,
            "timestamp": Timestamp(date: timestamp)
        ]
        
        if let senderImageURL = senderImageURL {
            dict["senderImageURL"] = senderImageURL
        }
        if let text = text {
            dict["text"] = text
        }
        if let imageURL = imageURL {
            dict["imageURL"] = imageURL
        }
        
        return dict
    }
}
