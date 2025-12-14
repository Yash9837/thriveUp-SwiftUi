//
//  ChatModels.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import Foundation
import FirebaseFirestore

// MARK: - Type Aliases for Repository Compatibility
typealias ChatModel = ChatThread
typealias MessageModel = ChatMessage

struct ChatMessage: Identifiable, Equatable {
    let id: String
    let senderId: String
    let senderName: String
    let senderImageURL: String?
    let messageContent: String
    let timestamp: Date
    let isSender: Bool
    let mediaURL: String?
    
    init(id: String, senderId: String, senderName: String, senderImageURL: String? = nil,
         messageContent: String, timestamp: Date, isSender: Bool, mediaURL: String? = nil) {
        self.id = id
        self.senderId = senderId
        self.senderName = senderName
        self.senderImageURL = senderImageURL
        self.messageContent = messageContent
        self.timestamp = timestamp
        self.isSender = isSender
        self.mediaURL = mediaURL
    }
    
    static func fromFirestore(_ document: DocumentSnapshot, currentUserId: String) -> ChatMessage? {
        guard let data = document.data() else { return nil }
        
        let senderId = data["senderId"] as? String ?? ""
        return ChatMessage(
            id: document.documentID,
            senderId: senderId,
            senderName: data["senderName"] as? String ?? "",
            senderImageURL: data["senderImageURL"] as? String,
            messageContent: data["messageContent"] as? String ?? "",
            timestamp: (data["timestamp"] as? Timestamp)?.dateValue() ?? Date(),
            isSender: senderId == currentUserId,
            mediaURL: data["mediaURL"] as? String
        )
    }
    
    func formattedTime() -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .none
        formatter.timeStyle = .short
        return formatter.string(from: timestamp)
    }
    
    func toFirestore() -> [String: Any] {
        var dict: [String: Any] = [
            "senderId": senderId,
            "senderName": senderName,
            "messageContent": messageContent,
            "timestamp": Timestamp(date: timestamp)
        ]
        
        if let senderImageURL = senderImageURL {
            dict["senderImageURL"] = senderImageURL
        }
        if let mediaURL = mediaURL {
            dict["mediaURL"] = mediaURL
        }
        
        return dict
    }
}

struct ChatThread: Identifiable, Equatable {
    let id: String
    let participantIds: [String]
    let participantNames: [String]
    var lastMessage: String?
    var lastMessageTime: Date?
    var unreadCount: Int
    
    init(id: String, participantIds: [String], participantNames: [String],
         lastMessage: String? = nil, lastMessageTime: Date? = nil, unreadCount: Int = 0) {
        self.id = id
        self.participantIds = participantIds
        self.participantNames = participantNames
        self.lastMessage = lastMessage
        self.lastMessageTime = lastMessageTime
        self.unreadCount = unreadCount
    }
    
    static func fromFirestore(_ document: DocumentSnapshot) -> ChatThread? {
        guard let data = document.data() else { return nil }
        
        return ChatThread(
            id: document.documentID,
            participantIds: data["participants"] as? [String] ?? [],
            participantNames: data["participantNames"] as? [String] ?? [],
            lastMessage: data["lastMessage"] as? String,
            lastMessageTime: (data["lastMessageTime"] as? Timestamp)?.dateValue(),
            unreadCount: data["unreadCount"] as? Int ?? 0
        )
    }
    
    func otherParticipantName(currentUserId: String) -> String {
        if let index = participantIds.firstIndex(of: currentUserId) {
            let otherIndex = index == 0 ? 1 : 0
            if otherIndex < participantNames.count {
                return participantNames[otherIndex]
            }
        }
        return "Unknown"
    }
    
    func toFirestore() -> [String: Any] {
        var dict: [String: Any] = [
            "participants": participantIds,
            "participantNames": participantNames,
            "unreadCount": unreadCount
        ]
        
        if let lastMessage = lastMessage {
            dict["lastMessage"] = lastMessage
        }
        if let lastMessageTime = lastMessageTime {
            dict["lastMessageTimestamp"] = Timestamp(date: lastMessageTime)
        }
        
        return dict
    }
}
