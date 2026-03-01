//
//  ChatModels.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import Foundation
import FirebaseFirestore
import SwiftUI

// MARK: - Type Aliases for Repository Compatibility
typealias ChatModel = ChatThread
typealias MessageModel = ChatMessage

enum GroupRole: Codable, Equatable {
    case admin // Organizer/Creator
    case member // Regular user
    case custom(String) // E.g., "Treasurer", "Team Lead"
    
    private enum CodingKeys: String, CodingKey {
        case admin, member, custom
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let value = try container.decode(String.self)
        switch value {
        case "admin": self = .admin
        case "member": self = .member
        default: self = .custom(value)
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .admin:
            try container.encode("admin")
        case .member:
            try container.encode("member")
        case .custom(let role):
            try container.encode(role)
        }
    }
}

enum ChatActionKind: String, Hashable, CaseIterable {
    case reply
    case react
    case copy
    case edit
    case translate
    case info
    case markRead
    case markUnread
    case mute
    case unmute
    case lock
    case unlock
    case pin
    case unpin
    case archive
    case unarchive
    case block
    case unblock
    case deleteForMe
    case deleteForEveryone
    case deleteChat
}

struct ChatActionItem: Identifiable {
    let kind: ChatActionKind
    let title: String
    let systemImage: String
    let role: ButtonRole?

    init(kind: ChatActionKind, title: String? = nil, systemImage: String? = nil, role: ButtonRole? = nil) {
        self.kind = kind
        self.title = title ?? kind.defaultTitle
        self.systemImage = systemImage ?? kind.defaultIcon
        self.role = role ?? kind.defaultRole
    }

    var id: String { kind.rawValue }
}

extension ChatActionItem: Equatable {
    static func == (lhs: ChatActionItem, rhs: ChatActionItem) -> Bool {
        return lhs.kind == rhs.kind &&
               lhs.title == rhs.title &&
               lhs.systemImage == rhs.systemImage
    }
}

extension ChatActionItem: Hashable {
    func hash(into hasher: inout Hasher) {
        hasher.combine(kind)
        hasher.combine(title)
        hasher.combine(systemImage)
    }
}

extension ChatActionKind {
    var defaultTitle: String {
        switch self {
        case .reply: return "Reply"
        case .react: return "React"
        case .copy: return "Copy"
        case .edit: return "Edit"
        case .translate: return "Translate"
        case .info: return "Info"
        case .markRead: return "Mark as Read"
        case .markUnread: return "Mark as Unread"
        case .mute: return "Mute"
        case .unmute: return "Unmute"
        case .lock: return "Lock"
        case .unlock: return "Unlock"
        case .pin: return "Pin"
        case .unpin: return "Unpin"
        case .archive: return "Archive"
        case .unarchive: return "Unarchive"
        case .block: return "Block"
        case .unblock: return "Unblock"
        case .deleteForMe: return "Delete for Me"
        case .deleteForEveryone: return "Delete for Everyone"
        case .deleteChat: return "Delete Chat"
        }
    }

    var defaultIcon: String {
        switch self {
        case .reply: return "arrowshape.turn.up.left"
        case .react: return "face.smiling"
        case .copy: return "doc.on.doc"
        case .edit: return "pencil"
        case .translate: return "character.book.closed"
        case .info: return "info.circle"
        case .markRead: return "envelope.open"
        case .markUnread: return "envelope.badge"
        case .mute: return "bell.slash"
        case .unmute: return "bell"
        case .lock: return "lock"
        case .unlock: return "lock.open"
        case .pin: return "pin"
        case .unpin: return "pin.slash"
        case .archive: return "archivebox"
        case .unarchive: return "tray.and.arrow.up"
        case .block: return "hand.raised.fill"
        case .unblock: return "person.crop.circle.badge.checkmark"
        case .deleteForMe, .deleteForEveryone, .deleteChat: return "trash"
        }
    }

    var defaultRole: ButtonRole? {
        switch self {
        case .block, .deleteForMe, .deleteForEveryone, .deleteChat:
            return .destructive
        default:
            return nil
        }
    }
}

enum ChatPresenceState: Equatable {
    case typing
    case online
    case lastSeen(Date)
    case hidden
}

enum BubblePositionInRun {
    case single
    case leading
    case middle
    case trailing

    var showsTail: Bool {
        switch self {
        case .single, .trailing:
            return true
        case .leading, .middle:
            return false
        }
    }
}

// MARK: - Message Type Enum
enum MessageType: String, Codable {
    case text
    case image
    case video
    case file
    case audio
}

enum MessageDeliveryState: String, Codable {
    case sent
    case delivered
    case read
}

enum DisappearingMode: String, Codable, CaseIterable {
    case off
    case day1 = "24h"
    case days7 = "7d"
    case days90 = "90d"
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
    var fileName: String?
    var fileSizeBytes: Int64?
    var mimeType: String?
    var locationLatitude: Double?
    var locationLongitude: Double?
    var locationAddress: String?
    var locationMapURL: String?
    var attachmentKind: String?
    var isViewOnce: Bool?
    var liveLocationDurationSec: Int?
    var liveLocationExpiresAt: Date?
    var isEdited: Bool
    var editedAt: Date?
    var replyToMessageId: String?
    var replyToSenderName: String?
    var replyToContent: String?
    var reactions: [String: String]
    var deletedForEveryone: Bool
    var deletedForUserIds: [String]
    var expiresAt: Date?
    var deliveryState: MessageDeliveryState
    var deliveredTo: [String: Date]
    var readBy: [String: Date]
    
    // Computed property for backward compatibility
    var messageContent: String { content }
    var isSender: Bool { false } // Will be computed in view
    
    init(id: String, chatId: String, senderId: String, senderName: String, 
         senderImageURL: String? = nil, content: String, timestamp: Date,
         type: MessageType = .text, isRead: Bool = false, mediaUrl: String? = nil,
         fileName: String? = nil, fileSizeBytes: Int64? = nil, mimeType: String? = nil,
         locationLatitude: Double? = nil, locationLongitude: Double? = nil,
         locationAddress: String? = nil, locationMapURL: String? = nil,
         attachmentKind: String? = nil,
         isViewOnce: Bool? = nil, liveLocationDurationSec: Int? = nil, liveLocationExpiresAt: Date? = nil,
         isEdited: Bool = false, editedAt: Date? = nil, replyToMessageId: String? = nil,
         replyToSenderName: String? = nil, replyToContent: String? = nil,
         reactions: [String: String] = [:], deletedForEveryone: Bool = false,
         deletedForUserIds: [String] = [], expiresAt: Date? = nil,
         deliveryState: MessageDeliveryState = .sent,
         deliveredTo: [String: Date] = [:],
         readBy: [String: Date] = [:]) {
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
        self.fileName = fileName
        self.fileSizeBytes = fileSizeBytes
        self.mimeType = mimeType
        self.locationLatitude = locationLatitude
        self.locationLongitude = locationLongitude
        self.locationAddress = locationAddress
        self.locationMapURL = locationMapURL
        self.attachmentKind = attachmentKind
        self.isViewOnce = isViewOnce
        self.liveLocationDurationSec = liveLocationDurationSec
        self.liveLocationExpiresAt = liveLocationExpiresAt
        self.isEdited = isEdited
        self.editedAt = editedAt
        self.replyToMessageId = replyToMessageId
        self.replyToSenderName = replyToSenderName
        self.replyToContent = replyToContent
        self.reactions = reactions
        self.deletedForEveryone = deletedForEveryone
        self.deletedForUserIds = deletedForUserIds
        self.expiresAt = expiresAt
        self.deliveryState = deliveryState
        self.deliveredTo = deliveredTo
        self.readBy = readBy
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
            mediaUrl: data["mediaUrl"] as? String ?? data["mediaURL"] as? String,
            fileName: data["fileName"] as? String,
            fileSizeBytes: ChatMessage.parseInt64(data["fileSizeBytes"]),
            mimeType: data["mimeType"] as? String,
            locationLatitude: ChatMessage.parseDouble(data["locationLatitude"]),
            locationLongitude: ChatMessage.parseDouble(data["locationLongitude"]),
            locationAddress: data["locationAddress"] as? String,
            locationMapURL: data["locationMapURL"] as? String,
            attachmentKind: data["attachmentKind"] as? String,
            isViewOnce: data["isViewOnce"] as? Bool,
            liveLocationDurationSec: ChatMessage.parseInt(data["liveLocationDurationSec"]),
            liveLocationExpiresAt: (data["liveLocationExpiresAt"] as? Timestamp)?.dateValue(),
            isEdited: data["isEdited"] as? Bool ?? false,
            editedAt: (data["editedAt"] as? Timestamp)?.dateValue(),
            replyToMessageId: data["replyToMessageId"] as? String,
            replyToSenderName: data["replyToSenderName"] as? String,
            replyToContent: data["replyToContent"] as? String,
            reactions: data["reactions"] as? [String: String] ?? [:],
            deletedForEveryone: data["deletedForEveryone"] as? Bool ?? false,
            deletedForUserIds: data["deletedForUserIds"] as? [String] ?? [],
            expiresAt: (data["expiresAt"] as? Timestamp)?.dateValue(),
            deliveryState: MessageDeliveryState(rawValue: data["deliveryState"] as? String ?? "sent") ?? .sent,
            deliveredTo: ChatMessage.parseDateMap(data["deliveredTo"]),
            readBy: ChatMessage.parseDateMap(data["readBy"])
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
            "isRead": isRead,
            "isEdited": isEdited,
            "deletedForEveryone": deletedForEveryone,
            "deletedForUserIds": deletedForUserIds,
            "reactions": reactions,
            "deliveryState": deliveryState.rawValue
        ]
        
        if let senderImageURL = senderImageURL {
            dict["senderImageURL"] = senderImageURL
        }
        if let mediaUrl = mediaUrl {
            dict["mediaUrl"] = mediaUrl
        }
        if let fileName, !fileName.isEmpty {
            dict["fileName"] = fileName
        }
        if let fileSizeBytes {
            dict["fileSizeBytes"] = fileSizeBytes
        }
        if let mimeType, !mimeType.isEmpty {
            dict["mimeType"] = mimeType
        }
        if let locationLatitude {
            dict["locationLatitude"] = locationLatitude
        }
        if let locationLongitude {
            dict["locationLongitude"] = locationLongitude
        }
        if let locationAddress, !locationAddress.isEmpty {
            dict["locationAddress"] = locationAddress
        }
        if let locationMapURL, !locationMapURL.isEmpty {
            dict["locationMapURL"] = locationMapURL
        }
        if let attachmentKind, !attachmentKind.isEmpty {
            dict["attachmentKind"] = attachmentKind
        }
        if let isViewOnce {
            dict["isViewOnce"] = isViewOnce
        }
        if let liveLocationDurationSec {
            dict["liveLocationDurationSec"] = liveLocationDurationSec
        }
        if let liveLocationExpiresAt {
            dict["liveLocationExpiresAt"] = Timestamp(date: liveLocationExpiresAt)
        }
        if let editedAt = editedAt {
            dict["editedAt"] = Timestamp(date: editedAt)
        }
        if let replyToMessageId = replyToMessageId, !replyToMessageId.isEmpty {
            dict["replyToMessageId"] = replyToMessageId
        }
        if let replyToSenderName = replyToSenderName, !replyToSenderName.isEmpty {
            dict["replyToSenderName"] = replyToSenderName
        }
        if let replyToContent = replyToContent, !replyToContent.isEmpty {
            dict["replyToContent"] = replyToContent
        }
        if let expiresAt = expiresAt {
            dict["expiresAt"] = Timestamp(date: expiresAt)
        }
        if !deliveredTo.isEmpty {
            dict["deliveredTo"] = deliveredTo.reduce(into: [String: Timestamp]()) { partialResult, entry in
                partialResult[entry.key] = Timestamp(date: entry.value)
            }
        }
        if !readBy.isEmpty {
            dict["readBy"] = readBy.reduce(into: [String: Timestamp]()) { partialResult, entry in
                partialResult[entry.key] = Timestamp(date: entry.value)
            }
        }
        
        return dict
    }

    private static func parseDateMap(_ raw: Any?) -> [String: Date] {
        guard let map = raw as? [String: Any] else { return [:] }
        var result: [String: Date] = [:]
        for (key, value) in map {
            if let timestamp = value as? Timestamp {
                result[key] = timestamp.dateValue()
            } else if let date = value as? Date {
                result[key] = date
            }
        }
        return result
    }

    private static func parseInt64(_ raw: Any?) -> Int64? {
        if let value = raw as? Int64 { return value }
        if let value = raw as? Int { return Int64(value) }
        if let value = raw as? Double { return Int64(value) }
        if let value = raw as? NSNumber { return value.int64Value }
        return nil
    }

    private static func parseInt(_ raw: Any?) -> Int? {
        if let value = raw as? Int { return value }
        if let value = raw as? Int64 { return Int(value) }
        if let value = raw as? Double { return Int(value) }
        if let value = raw as? NSNumber { return value.intValue }
        return nil
    }

    private static func parseDouble(_ raw: Any?) -> Double? {
        if let value = raw as? Double { return value }
        if let value = raw as? Int { return Double(value) }
        if let value = raw as? Int64 { return Double(value) }
        if let value = raw as? NSNumber { return value.doubleValue }
        return nil
    }
}

struct ChatThread: Identifiable, Equatable {
    let id: String
    let participantIds: [String]
    let participantNames: [String]
    var lastMessage: String?
    var lastMessageTime: Date?
    var lastMessageSenderId: String?
    var lastMessageSenderName: String?
    var unreadCount: Int
    
    // New fields for Group Chat support
    let type: String // "direct" or "group"
    var groupName: String?
    var groupImageURL: String?
    var purposeTag: String?
    var eventId: String? // Linked Event ID
    var creatorId: String? // New field
    var groupRoles: [String: GroupRole] // Added for WhatsApp-like group roles
    var onlyOrganizerMessaging: Bool // Feature restricted messaging
    var disappearingMode: DisappearingMode
    
    init(id: String, participantIds: [String], participantNames: [String],
         lastMessage: String? = nil, lastMessageTime: Date? = nil,
         lastMessageSenderId: String? = nil, lastMessageSenderName: String? = nil,
         unreadCount: Int = 0,
         type: String = "direct", groupName: String? = nil, groupImageURL: String? = nil,
         purposeTag: String? = nil, eventId: String? = nil, creatorId: String? = nil,
         groupRoles: [String: GroupRole] = [:],
         onlyOrganizerMessaging: Bool = false,
         disappearingMode: DisappearingMode = .off) {
        self.id = id
        self.participantIds = participantIds
        self.participantNames = participantNames
        self.lastMessage = lastMessage
        self.lastMessageTime = lastMessageTime
        self.lastMessageSenderId = lastMessageSenderId
        self.lastMessageSenderName = lastMessageSenderName
        self.unreadCount = unreadCount
        self.type = type
        self.groupName = groupName
        self.groupImageURL = groupImageURL
        self.purposeTag = purposeTag
        self.eventId = eventId
        self.creatorId = creatorId
        self.groupRoles = groupRoles
        self.onlyOrganizerMessaging = onlyOrganizerMessaging
        self.disappearingMode = disappearingMode
    }
    
    static func fromFirestore(_ document: DocumentSnapshot) -> ChatThread? {
        guard let data = document.data() else { return nil }
        
        var parsedRoles: [String: GroupRole] = [:]
        if let rolesDict = data["groupRoles"] as? [String: String] {
            for (userId, roleStr) in rolesDict {
                if roleStr == "admin" { parsedRoles[userId] = .admin }
                else if roleStr == "member" { parsedRoles[userId] = .member }
                else { parsedRoles[userId] = .custom(roleStr) }
            }
        }
        
        return ChatThread(
            id: document.documentID,
            participantIds: data["participants"] as? [String] ?? [],
            participantNames: data["participantNames"] as? [String] ?? [],
            lastMessage: data["lastMessage"] as? String,
            lastMessageTime: (data["lastMessageTimestamp"] as? Timestamp)?.dateValue()
                ?? (data["lastMessageTime"] as? Timestamp)?.dateValue(),
            lastMessageSenderId: data["lastMessageSenderId"] as? String,
            lastMessageSenderName: data["lastMessageSenderName"] as? String,
            unreadCount: data["unreadCount"] as? Int ?? 0,
            type: data["type"] as? String ?? "direct",
            groupName: data["groupName"] as? String,
            groupImageURL: data["groupImageURL"] as? String,
            purposeTag: (data["purposeTag"] as? String) ?? (data["purpose"] as? String),
            eventId: data["eventId"] as? String,
            creatorId: data["creatorId"] as? String,
            groupRoles: parsedRoles,
            onlyOrganizerMessaging: data["onlyOrganizerMessaging"] as? Bool ?? false,
            disappearingMode: DisappearingMode(rawValue: data["disappearingMode"] as? String ?? "off") ?? .off
        )
    }
    
    func otherParticipantName(currentUserId: String) -> String {
        // If it's a group with a name, return the group name
        if type == "group", let name = groupName, !name.isEmpty {
            return name
        }
        
        // Check standard 2-person direct chat
        if participantIds.count == 2 {
            if let index = participantIds.firstIndex(of: currentUserId) {
                let otherIndex = index == 0 ? 1 : 0
                if otherIndex < participantNames.count {
                    return participantNames[otherIndex]
                }
            }
        }
        
        // Fallback for unnamed groups or issues: Join names
        let otherNames = participantNames.enumerated().compactMap { index, name in
            if index < participantIds.count && participantIds[index] != currentUserId {
                return name
            }
            return nil
        }
        
        if !otherNames.isEmpty {
            return otherNames.joined(separator: ", ")
        }
        
        return "Unknown"
    }
    
    func toFirestore() -> [String: Any] {
        var dict: [String: Any] = [
            "participants": participantIds,
            "participantNames": participantNames,
            "unreadCount": unreadCount,
            "type": type,
            "onlyOrganizerMessaging": onlyOrganizerMessaging,
            "disappearingMode": disappearingMode.rawValue
        ]
        
        if let lastMessage = lastMessage {
            dict["lastMessage"] = lastMessage
        }
        if let lastMessageTime = lastMessageTime {
            dict["lastMessageTime"] = Timestamp(date: lastMessageTime)
            dict["lastMessageTimestamp"] = Timestamp(date: lastMessageTime)
        }
        if let groupName = groupName {
            dict["groupName"] = groupName
        }
        if let lastMessageSenderId {
            dict["lastMessageSenderId"] = lastMessageSenderId
        }
        if let lastMessageSenderName {
            dict["lastMessageSenderName"] = lastMessageSenderName
        }
        if let groupImageURL = groupImageURL {
            dict["groupImageURL"] = groupImageURL
        }
        if let purposeTag = purposeTag {
            dict["purposeTag"] = purposeTag
            dict["purpose"] = purposeTag
        }
        if let eventId = eventId {
            dict["eventId"] = eventId
        }
        if let creatorId = creatorId {
            dict["creatorId"] = creatorId
        }
        
        if !groupRoles.isEmpty {
            var rolesDict: [String: String] = [:]
            for (userId, role) in groupRoles {
                switch role {
                case .admin: rolesDict[userId] = "admin"
                case .member: rolesDict[userId] = "member"
                case .custom(let roleStr): rolesDict[userId] = roleStr
                }
            }
            dict["groupRoles"] = rolesDict
        }
        
        return dict
    }

    func isGroupAdmin(userId: String) -> Bool {
        guard type == "group", !userId.isEmpty else { return false }
        if creatorId == userId { return true }
        if let role = groupRoles[userId] {
            switch role {
            case .admin:
                return true
            case .custom(let value):
                return value.lowercased() == "admin"
            case .member:
                return false
            }
        }
        return false
    }

    func isEventGroupAdmin(userId: String) -> Bool {
        guard eventId != nil else { return false }
        return isGroupAdmin(userId: userId)
    }

    func canModerateMembers(userId: String) -> Bool {
        isGroupAdmin(userId: userId)
    }

    func canPostEventUpdates(userId: String) -> Bool {
        isEventGroupAdmin(userId: userId)
    }

    func canToggleOrganizerOnlyMessaging(userId: String) -> Bool {
        isEventGroupAdmin(userId: userId)
    }

    func isCreator(userId: String) -> Bool {
        guard !userId.isEmpty else { return false }
        return creatorId == userId
    }

    func canDeleteGroupPermanently(userId: String) -> Bool {
        isCreator(userId: userId)
    }
}
