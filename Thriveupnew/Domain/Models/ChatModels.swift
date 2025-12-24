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

// MARK: - Message Type Enum
enum MessageType: String, Codable {
    case text
    case image
    case video
    case file
}

struct ChatMessage: Identifiable, Equatable, Codable {
    let id: String
    let chatId: String
    let senderId: String
    let senderName: String
    let senderImageURL: String?
    var content: String // Changed from messageContent
    let timestamp: Date
    let type: MessageType
    var isRead: Bool
    let mediaUrl: String? // Changed from mediaURL
    
    // Computed property for backward compatibility
    var messageContent: String { content }
    var isSender: Bool { false } // Will be computed in view
    
    init(id: String, chatId: String, senderId: String, senderName: String, 
         senderImageURL: String? = nil, content: String, timestamp: Date, 
         type: MessageType = .text, isRead: Bool = false, mediaUrl: String? = nil) {
        self.id = id
        self.chatId = chatId
        self.senderId = senderId
        self.senderName = senderName
        self.senderImageURL = senderImageURL
        self.content = content
        self.timestamp = timestamp
        self.type = type
        self.isRead = isRead
        self.mediaUrl = mediaUrl
    }
    
    static func fromFirestore(_ document: DocumentSnapshot, currentUserId: String) -> ChatMessage? {
        guard let data = document.data() else { return nil }
        
        let senderId = data["senderId"] as? String ?? ""
        let typeString = data["type"] as? String ?? "text"
        
        return ChatMessage(
            id: document.documentID,
            chatId: data["chatId"] as? String ?? "",
            senderId: senderId,
            senderName: data["senderName"] as? String ?? "",
            senderImageURL: data["senderImageURL"] as? String,
            content: data["content"] as? String ?? data["messageContent"] as? String ?? "",
            timestamp: (data["timestamp"] as? Timestamp)?.dateValue() ?? Date(),
            type: MessageType(rawValue: typeString) ?? .text,
            isRead: data["isRead"] as? Bool ?? false,
            mediaUrl: data["mediaUrl"] as? String ?? data["mediaURL"] as? String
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
            "chatId": chatId,
            "senderId": senderId,
            "senderName": senderName,
            "content": content,
            "timestamp": Timestamp(date: timestamp),
            "type": type.rawValue,
            "isRead": isRead
        ]
        
        if let senderImageURL = senderImageURL {
            dict["senderImageURL"] = senderImageURL
        }
        if let mediaUrl = mediaUrl {
            dict["mediaUrl"] = mediaUrl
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
        print("🔍 otherParticipantName - currentUserId: \(currentUserId)")
        print("🔍 participantIds: \(participantIds)")
        print("🔍 participantNames: \(participantNames)")
        
        if let index = participantIds.firstIndex(of: currentUserId) {
            let otherIndex = index == 0 ? 1 : 0
            print("🔍 Current user index: \(index), Other user index: \(otherIndex)")
            
            if otherIndex < participantNames.count {
                let name = participantNames[otherIndex]
                print("✅ Found other participant name: \(name)")
                return name
            } else {
                print("⚠️ Other index \(otherIndex) out of bounds for participantNames array (count: \(participantNames.count))")
            }
        } else {
            print("⚠️ Current user ID not found in participantIds array")
        }
        
        print("❌ Returning 'Unknown'")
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
