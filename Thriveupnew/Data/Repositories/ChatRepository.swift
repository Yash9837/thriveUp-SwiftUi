//
//  ChatRepository.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import Foundation
import FirebaseFirestore
import FirebaseAuth
import FirebaseDatabase
import Combine

private final class RTDBListenerRegistration: NSObject, ListenerRegistration {
    private let onRemove: () -> Void
    private var removed = false

    init(onRemove: @escaping () -> Void) {
        self.onRemove = onRemove
    }

    func remove() {
        guard !removed else { return }
        removed = true
        onRemove()
    }
}

enum NotificationMode: String, Codable, CaseIterable {
    case all
    case mentions
    case muted
}

struct ChatPreferences {
    let isMuted: Bool
    let notificationsMode: NotificationMode
}

struct UserChatListState {
    let isPinned: Bool
    let isArchived: Bool
    let isMarkedUnread: Bool
    let isLocked: Bool
    let isMuted: Bool
    let notificationsMode: NotificationMode

    init(
        isPinned: Bool = false,
        isArchived: Bool = false,
        isMarkedUnread: Bool = false,
        isLocked: Bool = false,
        isMuted: Bool = false,
        notificationsMode: NotificationMode = .all
    ) {
        self.isPinned = isPinned
        self.isArchived = isArchived
        self.isMarkedUnread = isMarkedUnread
        self.isLocked = isLocked
        self.isMuted = isMuted
        self.notificationsMode = notificationsMode
    }

    static func fromData(_ data: [String: Any]) -> UserChatListState {
        let isMuted = data["isMuted"] as? Bool ?? false
        let modeRaw = data["notificationsMode"] as? String
            ?? (isMuted ? NotificationMode.muted.rawValue : NotificationMode.all.rawValue)
        return UserChatListState(
            isPinned: data["isPinned"] as? Bool ?? false,
            isArchived: data["isArchived"] as? Bool ?? false,
            isMarkedUnread: data["isMarkedUnread"] as? Bool ?? false,
            isLocked: data["isLocked"] as? Bool ?? false,
            isMuted: isMuted,
            notificationsMode: NotificationMode(rawValue: modeRaw) ?? (isMuted ? .muted : .all)
        )
    }

    func toRTDBDictionary() -> [String: Any] {
        [
            "isPinned": isPinned,
            "isArchived": isArchived,
            "isMarkedUnread": isMarkedUnread,
            "isLocked": isLocked,
            "isMuted": isMuted,
            "notificationsMode": notificationsMode.rawValue,
            "updatedAt": ServerValue.timestamp()
        ]
    }

    func applyingPatch(_ patch: ChatListStatePatch) -> UserChatListState {
        UserChatListState(
            isPinned: patch.isPinned ?? isPinned,
            isArchived: patch.isArchived ?? isArchived,
            isMarkedUnread: patch.isMarkedUnread ?? isMarkedUnread,
            isLocked: patch.isLocked ?? isLocked,
            isMuted: patch.isMuted ?? isMuted,
            notificationsMode: patch.notificationsMode ?? notificationsMode
        )
    }
}

struct ChatListStatePatch {
    var isPinned: Bool?
    var isArchived: Bool?
    var isMarkedUnread: Bool?
    var isLocked: Bool?
    var isMuted: Bool?
    var notificationsMode: NotificationMode?
}

struct ChatSummaryRealtimeState: Equatable {
    let chatId: String
    let lastMessage: String
    let lastMessageSenderId: String
    let lastMessageSenderName: String
    let lastMessageTimestampMs: TimeInterval
}

struct ChatUploadProgressState: Identifiable, Equatable {
    let id: String
    let stage: String
    let progress: Double
    let attachmentKind: String
    let fileName: String?
    let error: String?
    let updatedAtMs: TimeInterval
}

struct ChatDraftState: Equatable {
    var text: String
    var replyToMessageId: String?
    var replySenderName: String?
    var replyPreviewText: String?
    var attachmentIntent: String?
    var selectionStart: Int?
    var selectionEnd: Int?
    var deviceId: String
    var updatedAtMs: TimeInterval
    var expiresAtMs: TimeInterval
}

struct UserChatList: Identifiable, Hashable {
    let id: String
    var name: String
    var chatIds: [String]
    var order: Int
    var createdAt: Date
    var updatedAt: Date
}

struct UserChatListEntry: Identifiable, Hashable {
    let id: String
    let listId: String
    let chatId: String
    let createdAt: Date
}

struct EventUpdatePreview {
    let title: String
    let content: String
    let timestamp: Date?
}

private struct EventUpdateRealtimeState {
    var latestByEventId: [String: TimeInterval] = [:]
    var lastReadByEventId: [String: TimeInterval] = [:]
}

struct EngageThreadBundle {
    let personalDirect: [ChatModel]
    let personalGroups: [ChatModel]
    let eventThreads: [ChatModel]
    
    static let empty = EngageThreadBundle(personalDirect: [], personalGroups: [], eventThreads: [])
}

struct RepairResult {
    let totalRegistrationsChecked: Int
    let membershipsAdded: Int
    let chatsCreated: Int
}

struct ThreadCard: Identifiable, Hashable {
    let id: String
    let chatId: String
    var type: String
    var title: String
    var subtitle: String?
    var metadata: [String: String]
    var isPinned: Bool
    var updatedAt: Date
    
    static func fromFirestore(_ document: DocumentSnapshot, chatId: String) -> ThreadCard? {
        guard let data = document.data() else { return nil }
        return ThreadCard(
            id: document.documentID,
            chatId: chatId,
            type: data["type"] as? String ?? "info",
            title: data["title"] as? String ?? "",
            subtitle: data["subtitle"] as? String,
            metadata: data["metadata"] as? [String: String] ?? [:],
            isPinned: data["isPinned"] as? Bool ?? true,
            updatedAt: (data["updatedAt"] as? Timestamp)?.dateValue() ?? Date()
        )
    }
    
    func toFirestore() -> [String: Any] {
        [
            "type": type,
            "title": title,
            "subtitle": subtitle as Any,
            "metadata": metadata,
            "isPinned": isPinned,
            "updatedAt": Timestamp(date: updatedAt)
        ]
    }
}

struct CollabItem: Identifiable, Hashable {
    let id: String
    let chatId: String
    var type: String
    var title: String
    var status: String
    var options: [String]
    var selectedBy: [String]
    var createdAt: Date
    var updatedAt: Date
    
    static func fromFirestore(_ document: DocumentSnapshot, chatId: String) -> CollabItem? {
        guard let data = document.data() else { return nil }
        return CollabItem(
            id: document.documentID,
            chatId: chatId,
            type: data["type"] as? String ?? "checklist",
            title: data["title"] as? String ?? "",
            status: data["status"] as? String ?? "open",
            options: data["options"] as? [String] ?? [],
            selectedBy: data["selectedBy"] as? [String] ?? [],
            createdAt: (data["createdAt"] as? Timestamp)?.dateValue() ?? Date(),
            updatedAt: (data["updatedAt"] as? Timestamp)?.dateValue() ?? Date()
        )
    }
    
    func toFirestore() -> [String: Any] {
        [
            "type": type,
            "title": title,
            "status": status,
            "options": options,
            "selectedBy": selectedBy,
            "createdAt": Timestamp(date: createdAt),
            "updatedAt": Timestamp(date: updatedAt)
        ]
    }
}

class ChatRepository: ObservableObject {
    struct GroupParticipantRole: Identifiable {
        let id: String
        let name: String
        let imageURL: String?
        let role: GroupRole
    }
    
    let db = Firestore.firestore()
    private let rtdb = Database.database().reference()
    
    @Published var chats: [ChatModel] = []
    @Published var messages: [String: [MessageModel]] = [:] // chatId: [messages]
    
    var currentUserId: String? {
        Auth.auth().currentUser?.uid
    }
    
    // MARK: - Chat CRUD Operations
    
    func createChat(_ chat: ChatModel) async throws -> String {
        let docRef = try await db.collection("chats").addDocument(data: chat.toFirestore())
        
        try await docRef.updateData(["chatId": docRef.documentID])
        
        return docRef.documentID
    }
    
    func fetchChat(chatId: String) async throws -> ChatModel? {
        let document = try await db.collection("chats").document(chatId).getDocument()
        return ChatModel.fromFirestore(document)
    }
    
    func fetchUserChats(userId: String) async throws -> [ChatModel] {
        do {
            let snapshot = try await db.collection("chats")
                .whereField("participants", arrayContains: userId)
                .order(by: "lastMessageTimestamp", descending: true)
                .getDocuments()
            
            return snapshot.documents.compactMap { ChatModel.fromFirestore($0) }
        } catch {
            // Fallback for legacy documents that might not support indexed ordering
            let snapshot = try await db.collection("chats")
                .whereField("participants", arrayContains: userId)
                .getDocuments()
            
            return snapshot.documents
                .compactMap { ChatModel.fromFirestore($0) }
                .sorted { resolvedLastMessageDate(for: $0) > resolvedLastMessageDate(for: $1) }
        }
    }
    
    func deleteChat(chatId: String) async throws {
        // Delete all messages in the chat
        let messagesSnapshot = try await db.collection("chats").document(chatId)
            .collection("messages").getDocuments()
        
        let batch = db.batch()
        messagesSnapshot.documents.forEach { batch.deleteDocument($0.reference) }
        try await batch.commit()
        
        // Delete the chat document
        try await db.collection("chats").document(chatId).delete()
    }
    
    // MARK: - Message Operations
    
    func sendMessage(
        chatId: String,
        senderId: String,
        content: String,
        type: MessageType,
        mediaUrl: String? = nil,
        replyToMessageId: String? = nil,
        fileName: String? = nil,
        fileSizeBytes: Int64? = nil,
        mimeType: String? = nil,
        locationLatitude: Double? = nil,
        locationLongitude: Double? = nil,
        locationAddress: String? = nil,
        locationMapURL: String? = nil,
        attachmentKind: String? = nil,
        isViewOnce: Bool? = nil,
        liveLocationDurationSec: Int? = nil,
        liveLocationExpiresAt: Date? = nil
    ) async throws -> String {
        let currentChat = try? await fetchChat(chatId: chatId)

        // Block behavior for direct chats:
        // - If sender has blocked recipient: sender cannot message.
        // - If recipient has blocked sender: allow send, but recipient client can suppress/ignore.
        if let chat = currentChat, chat.type == "direct" {
            let otherUserId = chat.participantIds.first(where: { $0 != senderId }) ?? ""
            if !otherUserId.isEmpty {
                let senderBlocked = (try? await fetchBlockedUsers(userId: senderId)) ?? []
                if senderBlocked.contains(otherUserId) {
                    throw NSError(
                        domain: "ChatRepository",
                        code: 403,
                        userInfo: [NSLocalizedDescriptionKey: "Messaging is unavailable because this contact is blocked."]
                    )
                }
            }
        }

        let chatMode = currentChat?.disappearingMode ?? .off
        let expiresAt: Date?
        switch chatMode {
        case .off:
            expiresAt = nil
        case .day1:
            expiresAt = Date().addingTimeInterval(24 * 60 * 60)
        case .days7:
            expiresAt = Date().addingTimeInterval(7 * 24 * 60 * 60)
        case .days90:
            expiresAt = Date().addingTimeInterval(90 * 24 * 60 * 60)
        }

        let senderDoc = try? await db.collection("users").document(senderId).getDocument()
        let senderName = (senderDoc?.data()?["name"] as? String) ?? "User"
        let senderImageURL = senderDoc?.data()?["profileImageURL"] as? String
        let replyContext = try? await fetchReplyContext(chatId: chatId, messageId: replyToMessageId)

        let message = ChatMessage(
            id: "",
            chatId: chatId,
            senderId: senderId,
            senderName: senderName,
            senderImageURL: senderImageURL,
            content: content,
            timestamp: Date(),
            type: type,
            isRead: false,
            mediaUrl: mediaUrl,
            fileName: fileName,
            fileSizeBytes: fileSizeBytes,
            mimeType: mimeType,
            locationLatitude: locationLatitude,
            locationLongitude: locationLongitude,
            locationAddress: locationAddress,
            locationMapURL: locationMapURL,
            attachmentKind: attachmentKind,
            isViewOnce: isViewOnce,
            liveLocationDurationSec: liveLocationDurationSec,
            liveLocationExpiresAt: liveLocationExpiresAt,
            replyToMessageId: replyToMessageId,
            replyToSenderName: replyContext?.senderName,
            replyToContent: replyContext?.previewText,
            expiresAt: expiresAt,
            deliveryState: .sent,
            deliveredTo: [senderId: Date()],
            readBy: [senderId: Date()]
        )
        
        let messageData = message.toFirestore()
        let docRef = try await db.collection("chats").document(chatId)
            .collection("messages").addDocument(data: messageData)

        try? await updateRealtimeReceipt(
            chatId: chatId,
            messageId: docRef.documentID,
            userId: senderId,
            delivered: true,
            read: true
        )
        
        // Update chat's last message info
        let displayContent: String
        switch type {
        case .text:
            if (attachmentKind ?? "").lowercased() == "location" {
                displayContent = "Shared location"
            } else {
                displayContent = content
            }
        case .image:
            displayContent = "Sent an image"
        case .video:
            displayContent = "Sent a video"
        case .file:
            let candidate = (fileName ?? content).trimmingCharacters(in: .whitespacesAndNewlines)
            displayContent = candidate.isEmpty ? "Document" : candidate
        case .audio:
            displayContent = "Sent an audio message"
        }
        
        let now = Date()
        try await db.collection("chats").document(chatId).updateData([
            "lastMessage": displayContent,
            "lastMessageTimestamp": Timestamp(date: now),
            "lastMessageTime": Timestamp(date: now),
            "lastMessageSenderId": senderId,
            "lastMessageSenderName": senderName
        ])

        var chatForSummary = currentChat
        if chatForSummary == nil {
            chatForSummary = try? await fetchChat(chatId: chatId)
        }
        if let chat = chatForSummary {
            try? await fanoutChatSummaryRTDB(
                chat: chat,
                displayContent: displayContent,
                senderId: senderId,
                senderName: senderName,
                timestamp: now
            )
        }
        try? await incrementRealtimeUnreadCounters(chatId: chatId, senderId: senderId, cachedChat: currentChat)
        
        return docRef.documentID
    }

    private func fetchReplyContext(chatId: String, messageId: String?) async throws -> (senderName: String, previewText: String)? {
        guard let messageId, !messageId.isEmpty else { return nil }
        let doc = try await db.collection("chats").document(chatId)
            .collection("messages").document(messageId).getDocument()
        guard let replied = ChatMessage.fromFirestore(doc, currentUserId: "") else {
            return nil
        }
        let cleaned = replied.senderName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleaned.isEmpty,
           cleaned.caseInsensitiveCompare("unknown") != .orderedSame,
           cleaned.caseInsensitiveCompare("unknown sender") != .orderedSame {
            return (cleaned, replyPreview(for: replied))
        }

        if !replied.senderId.isEmpty,
           let userDoc = try? await db.collection("users").document(replied.senderId).getDocument(),
           let userName = userDoc.data()?["name"] as? String {
            let resolved = userName.trimmingCharacters(in: .whitespacesAndNewlines)
            if !resolved.isEmpty {
                return (resolved, replyPreview(for: replied))
            }
        }

        if let chat = try? await fetchChat(chatId: chatId),
           let index = chat.participantIds.firstIndex(of: replied.senderId),
           index < chat.participantNames.count {
            let fromChat = chat.participantNames[index].trimmingCharacters(in: .whitespacesAndNewlines)
            if !fromChat.isEmpty {
                return (fromChat, replyPreview(for: replied))
            }
        }

        return ("User", replyPreview(for: replied))
    }

    private func replyPreview(for message: ChatMessage) -> String {
        if message.deletedForEveryone {
            return "This message was deleted"
        }
        switch message.type {
        case .text:
            return message.content.isEmpty ? "Message" : message.content
        case .image:
            return "Photo"
        case .video:
            return "Video"
        case .file:
            return "Document"
        case .audio:
            return "Audio message"
        }
    }

    func markViewOnceConsumed(chatId: String, messageId: String, userId: String) async throws {
        let messageRef = db.collection("chats").document(chatId).collection("messages").document(messageId)
        try await messageRef.setData([
            "viewOnceConsumedBy": FieldValue.arrayUnion([userId]),
            "viewOnceConsumedAt": Timestamp(date: Date())
        ], merge: true)
    }

    func stopLiveLocationSharing(chatId: String, messageId: String, actorUserId: String) async throws {
        let messageRef = db.collection("chats").document(chatId).collection("messages").document(messageId)
        let doc = try await messageRef.getDocument()
        guard let data = doc.data() else { return }
        let senderId = data["senderId"] as? String ?? ""
        guard senderId == actorUserId else {
            throw NSError(
                domain: "ChatRepository",
                code: 403,
                userInfo: [NSLocalizedDescriptionKey: "Only sender can stop live location."]
            )
        }

        try await messageRef.setData([
            "liveLocationStoppedAt": Timestamp(date: Date()),
            "liveLocationExpiresAt": Timestamp(date: Date())
        ], merge: true)
    }
    
    func sendMessage(_ message: MessageModel, chatId: String) async throws -> String {
        return try await sendMessage(
            chatId: chatId,
            senderId: message.senderId,
            content: message.content,
            type: message.type,
            mediaUrl: message.mediaUrl,
            replyToMessageId: message.replyToMessageId,
            fileName: message.fileName,
            fileSizeBytes: message.fileSizeBytes,
            mimeType: message.mimeType
        )
    }
    
    func fetchMessages(chatId: String, limit: Int = 50, currentUserId: String) async throws -> [MessageModel] {
        let snapshot = try await db.collection("chats").document(chatId)
            .collection("messages")
            .order(by: "timestamp", descending: true)
            .limit(to: limit)
            .getDocuments()
        
        return snapshot.documents.compactMap { MessageModel.fromFirestore($0, currentUserId: currentUserId) }.reversed()
    }
    
    func fetchMessages(chatId: String, limit: Int = 50, before: Date) async throws -> [MessageModel] {
        let currentUserId = Auth.auth().currentUser?.uid ?? ""
        
        let snapshot = try await db.collection("chats").document(chatId)
            .collection("messages")
            .order(by: "timestamp", descending: true)
            .whereField("timestamp", isLessThan: Timestamp(date: before))
            .limit(to: limit)
            .getDocuments()
        
        return snapshot.documents.compactMap { MessageModel.fromFirestore($0, currentUserId: currentUserId) }.reversed()
    }
    
    func deleteMessage(chatId: String, messageId: String) async throws {
        try await db.collection("chats").document(chatId)
            .collection("messages").document(messageId).delete()
        try await refreshChatSummaryAfterMessageMutation(chatId: chatId)
    }
    
    func updateMessage(chatId: String, messageId: String, newContent: String) async throws {
        try await db.collection("chats").document(chatId)
            .collection("messages").document(messageId).updateData([
                "content": newContent,
                "isEdited": true,
                "editedAt": FieldValue.serverTimestamp()
            ])
        try await refreshChatSummaryAfterMessageMutation(chatId: chatId)
    }

    func setMessageReaction(
        chatId: String,
        messageId: String,
        userId: String,
        emoji: String?
    ) async throws {
        let ref = db.collection("chats").document(chatId)
            .collection("messages").document(messageId)
        if let emoji, !emoji.isEmpty {
            try await ref.updateData(["reactions.\(userId)": emoji])
        } else {
            try await ref.updateData(["reactions.\(userId)": FieldValue.delete()])
        }
    }

    func deleteMessageForCurrentUser(chatId: String, messageId: String, userId: String) async throws {
        try await db.collection("chats").document(chatId)
            .collection("messages").document(messageId).updateData([
                "deletedForUserIds": FieldValue.arrayUnion([userId])
            ])
        try await refreshChatSummaryAfterMessageMutation(chatId: chatId)
    }

    func deleteMessageForEveryone(chatId: String, messageId: String) async throws {
        try await db.collection("chats").document(chatId)
            .collection("messages").document(messageId).updateData([
                "deletedForEveryone": true,
                "content": "This message was deleted",
                "mediaUrl": FieldValue.delete(),
                "mediaURL": FieldValue.delete()
            ])
        try await refreshChatSummaryAfterMessageMutation(chatId: chatId)
    }
    
    func markMessageAsRead(chatId: String, messageId: String) async throws {
        let currentUserId = Auth.auth().currentUser?.uid ?? ""
        guard !currentUserId.isEmpty else { return }
        try await db.collection("chats").document(chatId)
            .collection("messages").document(messageId).updateData([
                "isRead": true,
                "deliveryState": MessageDeliveryState.read.rawValue,
                "readBy.\(currentUserId)": FieldValue.serverTimestamp()
            ])
    }

    func markMessageDelivered(chatId: String, messageId: String, userId: String) async throws {
        guard !userId.isEmpty else { return }
        try? await updateRealtimeReceipt(
            chatId: chatId,
            messageId: messageId,
            userId: userId,
            delivered: true,
            read: false
        )
        try await db.collection("chats").document(chatId)
            .collection("messages").document(messageId).updateData([
                "deliveryState": MessageDeliveryState.delivered.rawValue,
                "deliveredTo.\(userId)": FieldValue.serverTimestamp()
            ])
    }

    func markMessageRead(chatId: String, messageId: String, userId: String) async throws {
        guard !userId.isEmpty else { return }
        try? await updateRealtimeReceipt(
            chatId: chatId,
            messageId: messageId,
            userId: userId,
            delivered: true,
            read: true
        )
        try await db.collection("chats").document(chatId)
            .collection("messages").document(messageId).updateData([
                "isRead": true,
                "deliveryState": MessageDeliveryState.read.rawValue,
                "readBy.\(userId)": FieldValue.serverTimestamp()
            ])
    }

    func fetchMessageReceiptInfo(chatId: String, messageId: String) async throws -> (deliveryState: MessageDeliveryState, deliveredTo: [String: Date], readBy: [String: Date]) {
        let snapshot = try await db.collection("chats").document(chatId)
            .collection("messages").document(messageId).getDocument()
        let data = snapshot.data() ?? [:]
        let state = MessageDeliveryState(rawValue: data["deliveryState"] as? String ?? "sent") ?? .sent
        let delivered = parseTimestampMap(data["deliveredTo"])
        let read = parseTimestampMap(data["readBy"])
        return (state, delivered, read)
    }

    func listenToRealtimeReceipts(chatId: String, currentUserId: String) -> AsyncStream<[String: MessageDeliveryState]> {
        AsyncStream { continuation in
            let ref = rtdb.child("chat_receipts").child(chatId)
            let handle = ref.observe(.value) { snapshot in
                guard let payload = snapshot.value as? [String: Any] else {
                    continuation.yield([:])
                    return
                }

                var stateByMessageId: [String: MessageDeliveryState] = [:]
                for (messageId, rawMessageReceipts) in payload {
                    guard let userReceipts = rawMessageReceipts as? [String: Any] else { continue }
                    var hasDelivered = false
                    var hasRead = false

                    for (uid, rawReceipt) in userReceipts where uid != currentUserId {
                        guard let receipt = rawReceipt as? [String: Any] else { continue }
                        if receipt["readAt"] != nil {
                            hasRead = true
                        }
                        if receipt["deliveredAt"] != nil {
                            hasDelivered = true
                        }
                    }

                    if hasRead {
                        stateByMessageId[messageId] = .read
                    } else if hasDelivered {
                        stateByMessageId[messageId] = .delivered
                    } else {
                        stateByMessageId[messageId] = .sent
                    }
                }

                continuation.yield(stateByMessageId)
            }

            continuation.onTermination = { _ in
                ref.removeObserver(withHandle: handle)
            }
        }
    }

    func listenToRealtimeReceiptDetails(chatId: String) -> AsyncStream<[String: (deliveredTo: [String: Date], readBy: [String: Date])]> {
        AsyncStream { continuation in
            let ref = rtdb.child("chat_receipts").child(chatId)
            let handle = ref.observe(.value) { snapshot in
                guard let payload = snapshot.value as? [String: Any] else {
                    continuation.yield([:])
                    return
                }
                var out: [String: (deliveredTo: [String: Date], readBy: [String: Date])] = [:]
                for (messageId, rawMessageReceipts) in payload {
                    guard let userReceipts = rawMessageReceipts as? [String: Any] else { continue }
                    var deliveredTo: [String: Date] = [:]
                    var readBy: [String: Date] = [:]
                    for (uid, rawReceipt) in userReceipts {
                        guard let receipt = rawReceipt as? [String: Any] else { continue }
                        if let deliveredAt = self.parseRTDBMillis(receipt["deliveredAt"]) {
                            deliveredTo[uid] = deliveredAt
                        }
                        if let readAt = self.parseRTDBMillis(receipt["readAt"]) {
                            readBy[uid] = readAt
                        }
                    }
                    out[messageId] = (deliveredTo, readBy)
                }
                continuation.yield(out)
            }
            continuation.onTermination = { _ in
                ref.removeObserver(withHandle: handle)
            }
        }
    }

    private func updateRealtimeReceipt(
        chatId: String,
        messageId: String,
        userId: String,
        delivered: Bool,
        read: Bool
    ) async throws {
        guard !chatId.isEmpty, !messageId.isEmpty, !userId.isEmpty else { return }
        let ref = rtdb
            .child("chat_receipts")
            .child(chatId)
            .child(messageId)
            .child(userId)

        var payload: [String: Any] = ["updatedAt": ServerValue.timestamp()]
        if delivered {
            payload["deliveredAt"] = ServerValue.timestamp()
        }
        if read {
            payload["readAt"] = ServerValue.timestamp()
        }

        try await ref.updateChildValues(payload)
    }
    
    // MARK: - Typing Indicators
    
    func updateTypingIndicator(chatId: String, userId: String, isTyping: Bool) async throws {
        guard !chatId.isEmpty, !userId.isEmpty else {
            print("⚠️ Cannot update typing indicator: chatId or userId is empty")
            return
        }

        let typingData: [String: Any] = [
            "isTyping": isTyping,
            "updatedAt": ServerValue.timestamp()
        ]

        try await rtdb
            .child("chat_typing")
            .child(chatId)
            .child(userId)
            .updateChildValues(typingData)
    }
    
    // MARK: - Unread Count Management
    
    func updateUnreadCount(chatId: String, userId: String, count: Int) async throws {
        try await setRealtimeUnreadCount(chatId: chatId, userId: userId, count: count)
    }

    func setRealtimeUnreadCount(chatId: String, userId: String, count: Int) async throws {
        guard !chatId.isEmpty, !userId.isEmpty else { return }
        let clamped = max(0, count)
        try await rtdb
            .child("chat_unread")
            .child(userId)
            .child(chatId)
            .setValue([
                "count": clamped,
                "updatedAt": ServerValue.timestamp()
            ])
    }

    func listenToRealtimeUnreadCounts(userId: String) -> AsyncStream<[String: Int]> {
        AsyncStream { continuation in
            guard !userId.isEmpty else {
                continuation.yield([:])
                continuation.finish()
                return
            }

            let ref = rtdb.child("chat_unread").child(userId)
            let handle = ref.observe(.value) { snapshot in
                guard let payload = snapshot.value as? [String: Any] else {
                    continuation.yield([:])
                    return
                }

                let counts = payload.reduce(into: [String: Int]()) { partial, entry in
                    let chatId = entry.key
                    guard let node = entry.value as? [String: Any] else { return }
                    if let count = node["count"] as? Int {
                        partial[chatId] = max(0, count)
                    } else if let count = node["count"] as? Double {
                        partial[chatId] = max(0, Int(count))
                    } else if let count = node["count"] as? NSNumber {
                        partial[chatId] = max(0, count.intValue)
                    }
                }
                continuation.yield(counts)
            }

            continuation.onTermination = { _ in
                ref.removeObserver(withHandle: handle)
            }
        }
    }
    
    func markChatAsRead(chatId: String, userId: String) async throws {
        try await setRealtimeUnreadCount(chatId: chatId, userId: userId, count: 0)
    }
    
    func fetchUnreadCount(chatId: String, userId: String) async throws -> Int {
        let snapshot = try await rtdb.child("chat_unread").child(userId).child(chatId).getData()
        guard let data = snapshot.value as? [String: Any] else { return 0 }
        if let count = data["count"] as? Int { return max(0, count) }
        if let count = data["count"] as? Double { return max(0, Int(count)) }
        if let count = data["count"] as? NSNumber { return max(0, count.intValue) }
        return 0
    }

    private func incrementRealtimeUnreadCounters(chatId: String, senderId: String, cachedChat: ChatModel?) async throws {
        guard !chatId.isEmpty, !senderId.isEmpty else { return }
        let chat: ChatModel?
        if let cachedChat {
            chat = cachedChat
        } else {
            chat = try await fetchChat(chatId: chatId)
        }
        guard let chat else { return }

        let recipients = chat.participantIds.filter { $0 != senderId }
        guard !recipients.isEmpty else { return }

        for uid in recipients where !uid.isEmpty {
            try? await rtdb
                .child("chat_unread")
                .child(uid)
                .child(chatId)
                .updateChildValues([
                    "count": ServerValue.increment(1),
                    "updatedAt": ServerValue.timestamp()
                ])
        }
    }
    
    // MARK: - Real-time Listeners
    
    func listenToMessages(chatId: String) -> AsyncStream<[ChatMessage]> {
        let currentUserId = Auth.auth().currentUser?.uid ?? ""
        
        return AsyncStream { continuation in
            let listener = db.collection("chats").document(chatId)
                .collection("messages")
                .order(by: "timestamp", descending: false)
                .addSnapshotListener { snapshot, error in
                    guard let snapshot = snapshot else {
                        continuation.yield([])
                        return
                    }
                    
                    let messages = snapshot.documents.compactMap {
                        ChatMessage.fromFirestore($0, currentUserId: currentUserId)
                    }.filter { message in
                        if message.deletedForUserIds.contains(currentUserId) {
                            return false
                        }
                        if let expiresAt = message.expiresAt, expiresAt <= Date() {
                            return false
                        }
                        return true
                    }
                    continuation.yield(messages)
                }
            
            continuation.onTermination = { _ in
                listener.remove()
            }
        }
    }
    
    func listenToTypingIndicator(chatId: String) -> AsyncStream<[String]> {
        return AsyncStream { continuation in
            let ref = rtdb.child("chat_typing").child(chatId)
            let listener = ref.observe(.value) { snapshot in
                guard let payload = snapshot.value as? [String: Any] else {
                    continuation.yield([])
                    return
                }

                let typingUserIds = payload.compactMap { (key, rawValue) -> String? in
                    guard let value = rawValue as? [String: Any] else { return nil }
                    let isTyping = value["isTyping"] as? Bool ?? false
                    return isTyping ? key : nil
                }
                continuation.yield(typingUserIds)
            }

            continuation.onTermination = { _ in
                ref.removeObserver(withHandle: listener)
            }
        }
    }

    func listenToUserPresence(userId: String) -> AsyncStream<(isOnline: Bool, lastSeen: Date?)> {
        AsyncStream { continuation in
            guard !userId.isEmpty else {
                continuation.yield((false, nil))
                continuation.finish()
                return
            }

            let ref = rtdb.child("presence").child(userId)
            let handle = ref.observe(.value) { snapshot in
                guard let payload = snapshot.value as? [String: Any] else {
                    continuation.yield((false, nil))
                    return
                }

                let isOnline = payload["isOnline"] as? Bool ?? false
                let lastSeen: Date?
                if let millis = payload["lastSeen"] as? Double {
                    lastSeen = Date(timeIntervalSince1970: millis / 1000)
                } else if let millis = payload["lastSeen"] as? Int {
                    lastSeen = Date(timeIntervalSince1970: Double(millis) / 1000)
                } else if let millis = payload["lastSeen"] as? NSNumber {
                    lastSeen = Date(timeIntervalSince1970: millis.doubleValue / 1000)
                } else {
                    lastSeen = nil
                }

                continuation.yield((isOnline, lastSeen))
            }

            continuation.onTermination = { _ in
                ref.removeObserver(withHandle: handle)
            }
        }
    }
    
    func observeMessages(chatId: String, currentUserId: String, completion: @escaping ([MessageModel]) -> Void) -> ListenerRegistration {
        return db.collection("chats").document(chatId)
            .collection("messages")
            .order(by: "timestamp", descending: false)
            .addSnapshotListener { snapshot, error in
                guard let snapshot = snapshot else {
                    completion([])
                    return
                }
                
                let messages = snapshot.documents.compactMap { MessageModel.fromFirestore($0, currentUserId: currentUserId) }
                completion(messages)
            }
    }
    
    func observeChats(userId: String, completion: @escaping ([ChatModel]) -> Void) -> ListenerRegistration {
        return db.collection("chats")
            .whereField("participants", arrayContains: userId)
            .addSnapshotListener { [self] snapshot, _ in
                guard let snapshot = snapshot else {
                    completion([])
                    return
                }

                let chats = snapshot.documents
                    .compactMap { ChatModel.fromFirestore($0) }
                    .sorted { (resolvedLastMessageDate(for: $0)) > (resolvedLastMessageDate(for: $1)) }
                completion(chats)
            }
    }
    
    // MARK: - Chat Utilities
    
    func findOrCreateDirectChat(currentUserId: String, otherUserId: String) async throws -> String {
        print("🔍 ========== findOrCreateDirectChat ==========")
        print("   Current User: \(currentUserId)")
        print("   Other User: \(otherUserId)")
        
        // Check if chat already exists - query by current user first
        let snapshot = try await db.collection("chats")
            .whereField("participants", arrayContains: currentUserId)
            .getDocuments()
        
        print("📊 Found \(snapshot.documents.count) total chats containing current user")
        
        // Find all matching chats
        var matchingChats: [(id: String, timestamp: Date?, participants: [String])] = []
        
        for document in snapshot.documents {
            let data = document.data()
            let chatType = data["type"] as? String ?? "direct" // Default to direct if missing
            
            if let participants = data["participants"] as? [String] {
                // Check if this is a direct chat with exactly these two users AND it is of type 'direct'
                let participantSet = Set(participants)
                let targetSet = Set([currentUserId, otherUserId])
                
                if participantSet == targetSet && participants.count == 2 && chatType == "direct" {
                    print("   ✅ MATCH FOUND!")
                    
                    // Get timestamp for sorting
                    let timestamp = (data["lastMessageTimestamp"] as? Timestamp)?.dateValue()
                        ?? (data["lastMessageTime"] as? Timestamp)?.dateValue()
                    matchingChats.append((
                        id: document.documentID,
                        timestamp: timestamp,
                        participants: participants
                    ))
                }
            }
        }
        
        print("\n📊 Total matching chats found: \(matchingChats.count)")
        
        // If multiple chats found, return the most recent one and clean up duplicates
        if matchingChats.count > 1 {
            // ... (cleanup logic same as before)
            // Sort by timestamp (most recent first, nil timestamps last)
            let sortedChats = matchingChats.sorted { chat1, chat2 in
                guard let time1 = chat1.timestamp else { return false }
                guard let time2 = chat2.timestamp else { return true }
                return time1 > time2
            }
            return sortedChats[0].id
        } else if matchingChats.count == 1 {
            return matchingChats[0].id
        }
        
        // Create NEW chat
        // Fetch user names from Firestore
        let currentUserDoc = try await db.collection("users").document(currentUserId).getDocument()
        let otherUserDoc = try await db.collection("users").document(otherUserId).getDocument()
        
        let currentUserName = currentUserDoc.data()?["name"] as? String ?? "Unknown"
        let otherUserName = otherUserDoc.data()?["name"] as? String ?? "Unknown"
        
        // Create new chat if none exists
        let newChat = ChatModel(
            id: "",
            participantIds: [currentUserId, otherUserId],
            participantNames: [currentUserName, otherUserName],
            lastMessage: nil,
            lastMessageTime: nil,
            unreadCount: 0,
            type: "direct"
        )
        
        let chatId = try await createChat(newChat)
        return chatId
    }
    
    func createGroupChat(
        creatorId: String,
        participantIds: [String],
        groupName: String,
        groupImage: String? = nil,
        eventId: String? = nil,
        purposeTag: String? = nil
    ) async throws -> String {
        print("👥 Creating Group Chat: \(groupName)")

        if let eventId, !eventId.isEmpty {
            let existing = try await db.collection("chats")
                .whereField("eventId", isEqualTo: eventId)
                .whereField("type", isEqualTo: "group")
                .limit(to: 1)
                .getDocuments()
            if let existingChat = existing.documents.first {
                return existingChat.documentID
            }
        }
        
        // Fetch names
        var allParticipantIds = participantIds
        if !allParticipantIds.contains(creatorId) {
            allParticipantIds.append(creatorId)
        }
        
        var participantNames: [String] = []
        for uid in allParticipantIds {
            let doc = try await db.collection("users").document(uid).getDocument()
            let name = doc.data()?["name"] as? String ?? "Unknown"
            participantNames.append(name)
        }
        
        let newChat = ChatModel(
            id: "",
            participantIds: allParticipantIds,
            participantNames: participantNames,
            lastMessage: "Group created",
            lastMessageTime: Date(),
            unreadCount: 0,
            type: "group",
            groupName: groupName,
            groupImageURL: groupImage,
            purposeTag: purposeTag ?? (eventId != nil ? "Event Coordination" : "General"),
            eventId: eventId,
            creatorId: creatorId
        )
        
        let chatId = try await createChat(newChat)

        if let eventId, !eventId.isEmpty {
            try? await db.collection("eventGroups").document(eventId).setData([
                "chatId": chatId,
                "eventId": eventId,
                "name": groupName,
                "organizerId": creatorId,
                "updatedAt": FieldValue.serverTimestamp()
            ], merge: true)
        }
        
        // Send initial system message
        _ = try await sendMessage(
            chatId: chatId,
            senderId: creatorId,
            content: "Welcome to \(groupName)!",
            type: .text
        )
        
        return chatId
    }
    
    // MARK: - Migration Helpers
    
    /// Clean up duplicate chats between two users
    func cleanupDuplicateChats(userId1: String, userId2: String) async throws {
        print("🧹 Cleaning up duplicate chats between \(userId1) and \(userId2)")
        
        let snapshot = try await db.collection("chats")
            .whereField("participants", arrayContains: userId1)
            .whereField("type", isEqualTo: "direct")
            .getDocuments()
        
        var matchingChats: [(id: String, timestamp: Date?, messageCount: Int)] = []
        
        for document in snapshot.documents {
            if let participants = document.data()["participants"] as? [String] {
                let participantSet = Set(participants)
                let targetSet = Set([userId1, userId2])
                
                if participantSet == targetSet && participants.count == 2 {
                    let timestamp = (document.data()["lastMessageTimestamp"] as? Timestamp)?.dateValue()
                        ?? (document.data()["lastMessageTime"] as? Timestamp)?.dateValue()
                    
                    // Count messages in this chat
                    let messagesSnapshot = try await db.collection("chats")
                        .document(document.documentID)
                        .collection("messages")
                        .getDocuments()
                    
                    matchingChats.append((
                        id: document.documentID,
                        timestamp: timestamp,
                        messageCount: messagesSnapshot.documents.count
                    ))
                }
            }
        }
        
        if matchingChats.count > 1 {
            print("⚠️ Found \(matchingChats.count) duplicate chats")
            
            // Keep the chat with most messages, or most recent if tied
            let sortedChats = matchingChats.sorted { chat1, chat2 in
                if chat1.messageCount != chat2.messageCount {
                    return chat1.messageCount > chat2.messageCount
                }
                guard let time1 = chat1.timestamp else { return false }
                guard let time2 = chat2.timestamp else { return true }
                return time1 > time2
            }
            
            let keepChatId = sortedChats[0].id
            print("✅ Keeping chat \(keepChatId) with \(sortedChats[0].messageCount) messages")
            
            for duplicate in sortedChats.dropFirst() {
                try await db.collection("chats").document(duplicate.id).delete()
                print("🗑️ Deleted duplicate chat \(duplicate.id)")
            }
        } else {
            print("✅ No duplicates found")
        }
    }
    
    /// Update existing chat with participant names if missing
    func updateChatWithParticipantNames(chatId: String) async throws {
        let chatDoc = try await db.collection("chats").document(chatId).getDocument()
        
        guard let data = chatDoc.data(),
              let participantIds = data["participants"] as? [String],
              let participantNames = data["participantNames"] as? [String],
              participantNames.isEmpty,
              participantIds.count >= 2 else {
            return // Already has names or invalid data
        }
        
        print("🔧 Updating chat \(chatId) with participant names...")
        
        // Fetch names for all participants
        var names: [String] = []
        for userId in participantIds {
            let userDoc = try await db.collection("users").document(userId).getDocument()
            let userName = userDoc.data()?["name"] as? String ?? "Unknown"
            names.append(userName)
        }
        
        // Update chat document
        try await db.collection("chats").document(chatId).updateData([
            "participantNames": names
        ])
        
        print("✅ Updated chat \(chatId) with names: \(names)")
    }
    
    func muteChat(chatId: String, userId: String, isMuted: Bool) async throws {
        try await setUserChatListStateRTDB(
            chatId: chatId,
            userId: userId,
            patch: ChatListStatePatch(
                isMuted: isMuted,
                notificationsMode: isMuted ? .muted : .all
            )
        )
    }

    func fetchChatPreferences(chatId: String, userId: String) async throws -> ChatPreferences {
        let snapshot = try await rtdb.child("chat_list_state").child(userId).child(chatId).getData()
        let data = snapshot.value as? [String: Any] ?? [:]
        let isMuted = data["isMuted"] as? Bool ?? false
        let modeRaw = data["notificationsMode"] as? String ?? (isMuted ? NotificationMode.muted.rawValue : NotificationMode.all.rawValue)
        let mode = NotificationMode(rawValue: modeRaw) ?? (isMuted ? .muted : .all)
        return ChatPreferences(isMuted: isMuted, notificationsMode: mode)
    }
    
    func updateChatPreferences(chatId: String, userId: String, isMuted: Bool, notificationsMode: NotificationMode) async throws {
        try await setUserChatListStateRTDB(
            chatId: chatId,
            userId: userId,
            patch: ChatListStatePatch(
                isMuted: isMuted,
                notificationsMode: notificationsMode
            )
        )
    }

    func fetchUserChatListState(userId: String) async throws -> [String: UserChatListState] {
        let snapshot = try await rtdb.child("chat_list_state").child(userId).getData()
        var stateByChatId: [String: UserChatListState] = [:]
        guard let payload = snapshot.value as? [String: Any] else { return stateByChatId }
        for (chatId, rawValue) in payload {
            guard let data = rawValue as? [String: Any] else { continue }
            stateByChatId[chatId] = UserChatListState.fromData(data)
        }
        return stateByChatId
    }

    func observeUserChatListState(
        userId: String,
        completion: @escaping ([String: UserChatListState]) -> Void
    ) -> ListenerRegistration {
        let ref = rtdb.child("chat_list_state").child(userId)
        let handle = ref.observe(.value) { snapshot in
            var stateByChatId: [String: UserChatListState] = [:]
            if let payload = snapshot.value as? [String: Any] {
                for (chatId, rawValue) in payload {
                    guard let data = rawValue as? [String: Any] else { continue }
                    stateByChatId[chatId] = UserChatListState.fromData(data)
                }
            }
            completion(stateByChatId)
        }
        return RTDBListenerRegistration {
            ref.removeObserver(withHandle: handle)
        }
    }

    func listenToUserChatListStateRTDB(userId: String) -> AsyncStream<[String: UserChatListState]> {
        AsyncStream { continuation in
            guard !userId.isEmpty else {
                continuation.yield([:])
                continuation.finish()
                return
            }

            let ref = rtdb.child("chat_list_state").child(userId)
            let handle = ref.observe(.value) { snapshot in
                var stateByChatId: [String: UserChatListState] = [:]
                if let payload = snapshot.value as? [String: Any] {
                    for (chatId, rawValue) in payload {
                        guard let data = rawValue as? [String: Any] else { continue }
                        stateByChatId[chatId] = UserChatListState.fromData(data)
                    }
                }
                continuation.yield(stateByChatId)
            }

            continuation.onTermination = { _ in
                ref.removeObserver(withHandle: handle)
            }
        }
    }

    func setUserChatListStateRTDB(chatId: String, userId: String, patch: ChatListStatePatch) async throws {
        guard !chatId.isEmpty, !userId.isEmpty else { return }
        let ref = rtdb.child("chat_list_state").child(userId).child(chatId)
        let currentSnapshot = try await ref.getData()
        let currentData = currentSnapshot.value as? [String: Any] ?? [:]
        let next = UserChatListState.fromData(currentData).applyingPatch(patch)
        try await ref.updateChildValues(next.toRTDBDictionary())
    }

    func updateChatListState(
        chatId: String,
        userId: String,
        isPinned: Bool? = nil,
        isArchived: Bool? = nil,
        isMarkedUnread: Bool? = nil,
        isLocked: Bool? = nil
    ) async throws {
        try await setUserChatListStateRTDB(
            chatId: chatId,
            userId: userId,
            patch: ChatListStatePatch(
                isPinned: isPinned,
                isArchived: isArchived,
                isMarkedUnread: isMarkedUnread,
                isLocked: isLocked
            )
        )
    }

    func searchMessages(chatId: String, query: String, limit: Int = 120) async throws -> [ChatMessage] {
        let normalizedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !normalizedQuery.isEmpty else { return [] }

        let currentUserId = Auth.auth().currentUser?.uid ?? ""
        let snapshot = try await db.collection("chats")
            .document(chatId)
            .collection("messages")
            .order(by: "timestamp", descending: true)
            .limit(to: limit)
            .getDocuments()

        return snapshot.documents
            .compactMap { ChatMessage.fromFirestore($0, currentUserId: currentUserId) }
            .filter { $0.content.lowercased().contains(normalizedQuery) }
            .sorted { $0.timestamp < $1.timestamp }
    }

    func fetchLatestEventUpdate(eventId: String) async -> EventUpdatePreview? {
        guard !eventId.isEmpty else { return nil }
        do {
            let snapshot = try await db.collection("updates")
                .whereField("eventId", isEqualTo: eventId)
                .order(by: "timestamp", descending: true)
                .limit(to: 1)
                .getDocuments()

            guard let doc = snapshot.documents.first else { return nil }
            let data = doc.data()
            return EventUpdatePreview(
                title: data["title"] as? String ?? "Organizer Update",
                content: data["content"] as? String ?? "",
                timestamp: (data["timestamp"] as? Timestamp)?.dateValue()
            )
        } catch {
            return nil
        }
    }

    func fetchEventUpdates(eventId: String, limit: Int = 30) async throws -> [UpdateModel] {
        let snapshot = try await db.collection("updates")
            .whereField("eventId", isEqualTo: eventId)
            .order(by: "timestamp", descending: true)
            .limit(to: limit)
            .getDocuments()
        return snapshot.documents.compactMap { UpdateModel.fromFirestore($0) }
    }

    func createEventUpdate(
        eventId: String,
        actorUserId: String,
        title: String,
        content: String,
        category: String = "chat"
    ) async throws {
        let chatId = try await resolveEventChatId(eventId: eventId)
        _ = try await assertCanManageEventUpdates(chatId: chatId, actorUserId: actorUserId)
        let payload = UpdateModel(
            id: UUID().uuidString,
            eventId: eventId,
            chatId: chatId,
            authorId: actorUserId,
            title: title,
            content: content,
            imageURL: nil,
            timestamp: Date(),
            category: category
        )
        let _ = try await db.collection("updates").addDocument(data: payload.toFirestore())
        try? await rtdb.child("event_updates").child(eventId).child("latest").updateChildValues([
            "title": title,
            "content": content,
            "category": category,
            "timestamp": ServerValue.timestamp(),
            "chatId": chatId,
            "authorId": actorUserId
        ])
    }

    func updateEventUpdate(
        updateId: String,
        actorUserId: String,
        title: String,
        content: String,
        category: String = "chat"
    ) async throws {
        let updateDoc = try await db.collection("updates").document(updateId).getDocument()
        guard let data = updateDoc.data() else {
            throw NSError(domain: "ChatRepository", code: 404, userInfo: [NSLocalizedDescriptionKey: "Update not found"])
        }
        let eventId = (data["eventId"] as? String) ?? ""
        guard !eventId.isEmpty else {
            throw NSError(domain: "ChatRepository", code: 400, userInfo: [NSLocalizedDescriptionKey: "Update event is missing"])
        }
        var chatId = (data["chatId"] as? String) ?? ""
        if chatId.isEmpty {
            chatId = try await resolveEventChatId(eventId: eventId)
        }
        _ = try await assertCanManageEventUpdates(chatId: chatId, actorUserId: actorUserId)
        try await db.collection("updates").document(updateId).updateData([
            "title": title,
            "content": content,
            "category": category,
            "timestamp": FieldValue.serverTimestamp(),
            "chatId": chatId,
            "authorId": actorUserId
        ])
    }

    func deleteEventUpdate(updateId: String, actorUserId: String) async throws {
        let updateDoc = try await db.collection("updates").document(updateId).getDocument()
        guard let data = updateDoc.data() else {
            throw NSError(domain: "ChatRepository", code: 404, userInfo: [NSLocalizedDescriptionKey: "Update not found"])
        }
        let eventId = (data["eventId"] as? String) ?? ""
        guard !eventId.isEmpty else {
            throw NSError(domain: "ChatRepository", code: 400, userInfo: [NSLocalizedDescriptionKey: "Update event is missing"])
        }
        var chatId = (data["chatId"] as? String) ?? ""
        if chatId.isEmpty {
            chatId = try await resolveEventChatId(eventId: eventId)
        }
        _ = try await assertCanManageEventUpdates(chatId: chatId, actorUserId: actorUserId)
        try await db.collection("updates").document(updateId).delete()
    }

    func assertCanManageGroup(chatId: String, actorUserId: String) async throws -> ChatModel {
        guard !chatId.isEmpty, !actorUserId.isEmpty else {
            throw NSError(domain: "ChatRepository", code: 400, userInfo: [NSLocalizedDescriptionKey: "Invalid chat or actor"])
        }
        guard let chat = try await fetchChat(chatId: chatId) else {
            throw NSError(domain: "ChatRepository", code: 404, userInfo: [NSLocalizedDescriptionKey: "Chat not found"])
        }
        guard chat.type == "group" else {
            throw NSError(domain: "ChatRepository", code: 403, userInfo: [NSLocalizedDescriptionKey: "Group permission required"])
        }
        guard chat.canModerateMembers(userId: actorUserId) else {
            throw NSError(domain: "ChatRepository", code: 403, userInfo: [NSLocalizedDescriptionKey: "Admin permission required"])
        }
        try? await normalizeCreatorAdminRoleIfNeeded(chat: chat)
        return chat
    }

    func assertCanManageEventUpdates(chatId: String, actorUserId: String) async throws -> ChatModel {
        let chat = try await assertCanManageGroup(chatId: chatId, actorUserId: actorUserId)
        guard chat.canPostEventUpdates(userId: actorUserId) else {
            throw NSError(domain: "ChatRepository", code: 403, userInfo: [NSLocalizedDescriptionKey: "Event admin permission required"])
        }
        return chat
    }

    func setOrganizerOnlyMessaging(chatId: String, actorUserId: String, enabled: Bool) async throws {
        let chat = try await assertCanManageEventUpdates(chatId: chatId, actorUserId: actorUserId)
        guard chat.eventId != nil else {
            throw NSError(domain: "ChatRepository", code: 403, userInfo: [NSLocalizedDescriptionKey: "Only event groups support this setting"])
        }
        try await db.collection("chats").document(chatId).updateData([
            "onlyOrganizerMessaging": enabled
        ])
    }

    func removeGroupMember(chatId: String, actorUserId: String, targetUserId: String) async throws {
        let chat = try await assertCanManageGroup(chatId: chatId, actorUserId: actorUserId)
        guard !targetUserId.isEmpty else {
            throw NSError(domain: "ChatRepository", code: 400, userInfo: [NSLocalizedDescriptionKey: "Target member is missing"])
        }
        guard targetUserId != actorUserId else {
            throw NSError(domain: "ChatRepository", code: 403, userInfo: [NSLocalizedDescriptionKey: "Use leave group to remove yourself"])
        }
        guard !chat.isCreator(userId: targetUserId) else {
            throw NSError(domain: "ChatRepository", code: 403, userInfo: [NSLocalizedDescriptionKey: "Creator cannot be removed"])
        }
        if chat.isGroupAdmin(userId: targetUserId), !chat.isCreator(userId: actorUserId) {
            throw NSError(domain: "ChatRepository", code: 403, userInfo: [NSLocalizedDescriptionKey: "Only creator can remove another admin"])
        }

        var payload: [String: Any] = [
            "participants": FieldValue.arrayRemove([targetUserId]),
            "groupRoles.\(targetUserId)": FieldValue.delete()
        ]

        if let index = chat.participantIds.firstIndex(of: targetUserId),
           index < chat.participantNames.count {
            let name = chat.participantNames[index]
            if !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                payload["participantNames"] = FieldValue.arrayRemove([name])
            }
        }

        try await db.collection("chats").document(chatId).updateData(payload)
    }

    func promoteGroupMemberToAdmin(chatId: String, actorUserId: String, targetUserId: String) async throws {
        let chat = try await assertCanManageGroup(chatId: chatId, actorUserId: actorUserId)
        guard !targetUserId.isEmpty else {
            throw NSError(domain: "ChatRepository", code: 400, userInfo: [NSLocalizedDescriptionKey: "Target member is missing"])
        }
        guard targetUserId != chat.creatorId else { return }
        guard chat.participantIds.contains(targetUserId) else {
            throw NSError(domain: "ChatRepository", code: 404, userInfo: [NSLocalizedDescriptionKey: "Target member not in group"])
        }
        try await db.collection("chats").document(chatId).updateData([
            "groupRoles.\(targetUserId)": "admin"
        ])
    }

    func demoteGroupAdmin(chatId: String, actorUserId: String, targetUserId: String) async throws {
        let chat = try await assertCanManageGroup(chatId: chatId, actorUserId: actorUserId)
        guard !targetUserId.isEmpty else {
            throw NSError(domain: "ChatRepository", code: 400, userInfo: [NSLocalizedDescriptionKey: "Target member is missing"])
        }
        guard !chat.isCreator(userId: targetUserId) else {
            throw NSError(domain: "ChatRepository", code: 403, userInfo: [NSLocalizedDescriptionKey: "Creator cannot be demoted"])
        }
        if chat.isGroupAdmin(userId: targetUserId), !chat.isCreator(userId: actorUserId) {
            throw NSError(domain: "ChatRepository", code: 403, userInfo: [NSLocalizedDescriptionKey: "Only creator can demote another admin"])
        }
        try await db.collection("chats").document(chatId).updateData([
            "groupRoles.\(targetUserId)": "member"
        ])
    }

    func updateGroupIdentity(chatId: String, actorUserId: String, name: String?, imageURL: String?) async throws {
        _ = try await assertCanManageGroup(chatId: chatId, actorUserId: actorUserId)
        var payload: [String: Any] = [:]
        if let name {
            let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
            if !clean.isEmpty {
                payload["groupName"] = clean
            }
        }
        if let imageURL {
            let clean = imageURL.trimmingCharacters(in: .whitespacesAndNewlines)
            payload["groupImageURL"] = clean
        }
        guard !payload.isEmpty else { return }
        try await db.collection("chats").document(chatId).updateData(payload)
    }

    func fetchGroupParticipantsWithRoles(chatId: String) async throws -> [GroupParticipantRole] {
        guard let chat = try await fetchChat(chatId: chatId) else { return [] }
        guard chat.type == "group" else { return [] }
        var output: [GroupParticipantRole] = []
        for uid in chat.participantIds {
            let doc = try? await db.collection("users").document(uid).getDocument()
            let data = doc?.data() ?? [:]
            let trimmedName = (data["name"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
            let displayName = (trimmedName?.isEmpty == false ? trimmedName : nil) ?? "User"
            let role: GroupRole
            if uid == chat.creatorId {
                role = .admin
            } else {
                role = chat.groupRoles[uid] ?? .member
            }
            output.append(
                GroupParticipantRole(
                    id: uid,
                    name: displayName,
                    imageURL: data["profileImageURL"] as? String,
                    role: role
                )
            )
        }
        return output
    }

    func markEventUpdatesRead(eventId: String, userId: String) async throws {
        guard !eventId.isEmpty, !userId.isEmpty else { return }
        try await rtdb
            .child("event_update_reads")
            .child(userId)
            .child(eventId)
            .updateChildValues(["lastReadAt": ServerValue.timestamp()])
    }

    func listenToEventUnreadByChatRTDB(
        eventIdByChatId: [String: String],
        userId: String
    ) -> AsyncStream<Set<String>> {
        listenToUnreadEventUpdateChatIds(eventIdByChatId: eventIdByChatId, userId: userId)
    }

    func listenToChatSummaryRTDB(userId: String) -> AsyncStream<[String: ChatSummaryRealtimeState]> {
        AsyncStream { continuation in
            guard !userId.isEmpty else {
                continuation.yield([:])
                continuation.finish()
                return
            }
            let ref = rtdb.child("chat_summary").child(userId)
            let handle = ref.observe(.value) { snapshot in
                var output: [String: ChatSummaryRealtimeState] = [:]
                if let payload = snapshot.value as? [String: Any] {
                    for (chatId, rawValue) in payload {
                        guard let node = rawValue as? [String: Any] else { continue }
                        let message = node["lastMessage"] as? String ?? ""
                        let senderId = node["lastMessageSenderId"] as? String ?? ""
                        let senderName = node["lastMessageSenderName"] as? String ?? ""
                        let ts: TimeInterval
                        if let ms = node["lastMessageTimestamp"] as? Double {
                            ts = ms
                        } else if let ms = node["lastMessageTimestamp"] as? Int {
                            ts = Double(ms)
                        } else if let ms = node["lastMessageTimestamp"] as? NSNumber {
                            ts = ms.doubleValue
                        } else {
                            ts = 0
                        }
                        output[chatId] = ChatSummaryRealtimeState(
                            chatId: chatId,
                            lastMessage: message,
                            lastMessageSenderId: senderId,
                            lastMessageSenderName: senderName,
                            lastMessageTimestampMs: ts
                        )
                    }
                }
                continuation.yield(output)
            }
            continuation.onTermination = { _ in
                ref.removeObserver(withHandle: handle)
            }
        }
    }

    func fanoutChatSummaryRTDB(
        chat: ChatModel,
        displayContent: String,
        senderId: String,
        senderName: String,
        timestamp: Date
    ) async throws {
        let millis = Int64(timestamp.timeIntervalSince1970 * 1000)
        for uid in chat.participantIds where !uid.isEmpty {
            try await rtdb
                .child("chat_summary")
                .child(uid)
                .child(chat.id)
                .updateChildValues([
                    "lastMessage": displayContent,
                    "lastMessageSenderId": senderId,
                    "lastMessageSenderName": senderName,
                    "lastMessageTimestamp": millis,
                    "updatedAt": ServerValue.timestamp()
                ])
        }
    }

    func upsertDraft(chatId: String, userId: String, state: ChatDraftState) async throws {
        guard !chatId.isEmpty, !userId.isEmpty else { return }
        try await rtdb.child("chat_drafts").child(userId).child(chatId).setValue([
            "text": state.text,
            "replyToMessageId": state.replyToMessageId as Any,
            "replySenderName": state.replySenderName as Any,
            "replyPreviewText": state.replyPreviewText as Any,
            "attachmentIntent": state.attachmentIntent as Any,
            "selectionStart": state.selectionStart as Any,
            "selectionEnd": state.selectionEnd as Any,
            "deviceId": state.deviceId,
            "updatedAt": ServerValue.timestamp(),
            "expiresAt": Int64(state.expiresAtMs)
        ])
    }

    func listenToDraft(chatId: String, userId: String) -> AsyncStream<ChatDraftState?> {
        AsyncStream { continuation in
            guard !chatId.isEmpty, !userId.isEmpty else {
                continuation.yield(nil)
                continuation.finish()
                return
            }
            let ref = rtdb.child("chat_drafts").child(userId).child(chatId)
            let handle = ref.observe(.value) { snapshot in
                guard let payload = snapshot.value as? [String: Any] else {
                    continuation.yield(nil)
                    return
                }
                let nowMs = Date().timeIntervalSince1970 * 1000
                let expiresRaw = (payload["expiresAt"] as? NSNumber)?.doubleValue
                    ?? (payload["expiresAt"] as? Double)
                    ?? Double(payload["expiresAt"] as? Int ?? 0)
                if expiresRaw > 0, expiresRaw < nowMs {
                    continuation.yield(nil)
                    return
                }
                let updated = (payload["updatedAt"] as? NSNumber)?.doubleValue
                    ?? (payload["updatedAt"] as? Double)
                    ?? Double(payload["updatedAt"] as? Int ?? 0)
                continuation.yield(
                    ChatDraftState(
                        text: payload["text"] as? String ?? "",
                        replyToMessageId: payload["replyToMessageId"] as? String,
                        replySenderName: payload["replySenderName"] as? String,
                        replyPreviewText: payload["replyPreviewText"] as? String,
                        attachmentIntent: payload["attachmentIntent"] as? String,
                        selectionStart: payload["selectionStart"] as? Int,
                        selectionEnd: payload["selectionEnd"] as? Int,
                        deviceId: payload["deviceId"] as? String ?? "",
                        updatedAtMs: updated,
                        expiresAtMs: expiresRaw
                    )
                )
            }
            continuation.onTermination = { _ in
                ref.removeObserver(withHandle: handle)
            }
        }
    }

    func clearDraft(chatId: String, userId: String) async throws {
        guard !chatId.isEmpty, !userId.isEmpty else { return }
        try await rtdb.child("chat_drafts").child(userId).child(chatId).removeValue()
    }

    func setUploadProgress(
        chatId: String,
        senderId: String,
        clientMessageId: String,
        state: ChatUploadProgressState
    ) async throws {
        guard !chatId.isEmpty, !senderId.isEmpty, !clientMessageId.isEmpty else { return }
        try await rtdb.child("chat_uploads")
            .child(chatId)
            .child(senderId)
            .child(clientMessageId)
            .updateChildValues([
                "stage": state.stage,
                "progress": state.progress,
                "attachmentKind": state.attachmentKind,
                "fileName": state.fileName as Any,
                "error": state.error as Any,
                "updatedAt": ServerValue.timestamp()
            ])
    }

    func clearUploadProgress(chatId: String, senderId: String, clientMessageId: String) async throws {
        guard !chatId.isEmpty, !senderId.isEmpty, !clientMessageId.isEmpty else { return }
        try await rtdb.child("chat_uploads")
            .child(chatId)
            .child(senderId)
            .child(clientMessageId)
            .removeValue()
    }

    func listenUploadProgress(chatId: String, senderId: String) -> AsyncStream<[String: ChatUploadProgressState]> {
        AsyncStream { continuation in
            guard !chatId.isEmpty, !senderId.isEmpty else {
                continuation.yield([:])
                continuation.finish()
                return
            }
            let ref = rtdb.child("chat_uploads").child(chatId).child(senderId)
            let handle = ref.observe(.value) { snapshot in
                var mapped: [String: ChatUploadProgressState] = [:]
                if let payload = snapshot.value as? [String: Any] {
                    for (id, raw) in payload {
                        guard let node = raw as? [String: Any] else { continue }
                        let stage = node["stage"] as? String ?? "queued"
                        let progress = (node["progress"] as? NSNumber)?.doubleValue
                            ?? (node["progress"] as? Double)
                            ?? Double(node["progress"] as? Int ?? 0)
                        let updatedAt = (node["updatedAt"] as? NSNumber)?.doubleValue
                            ?? (node["updatedAt"] as? Double)
                            ?? Double(node["updatedAt"] as? Int ?? 0)
                        mapped[id] = ChatUploadProgressState(
                            id: id,
                            stage: stage,
                            progress: min(max(progress, 0), 1),
                            attachmentKind: node["attachmentKind"] as? String ?? "file",
                            fileName: node["fileName"] as? String,
                            error: node["error"] as? String,
                            updatedAtMs: updatedAt
                        )
                    }
                }
                continuation.yield(mapped)
            }
            continuation.onTermination = { _ in
                ref.removeObserver(withHandle: handle)
            }
        }
    }

    func markStoryViewedRTDB(viewerUserId: String, storyId: String) async throws {
        guard !viewerUserId.isEmpty, !storyId.isEmpty else { return }
        try await rtdb.child("story_views")
            .child(viewerUserId)
            .child(storyId)
            .setValue(["viewedAt": ServerValue.timestamp()])
    }

    func listenStoryViewsRTDB(viewerUserId: String) -> AsyncStream<Set<String>> {
        AsyncStream { continuation in
            guard !viewerUserId.isEmpty else {
                continuation.yield([])
                continuation.finish()
                return
            }
            let ref = rtdb.child("story_views").child(viewerUserId)
            let handle = ref.observe(.value) { snapshot in
                guard let payload = snapshot.value as? [String: Any] else {
                    continuation.yield([])
                    return
                }
                continuation.yield(Set(payload.keys))
            }
            continuation.onTermination = { _ in
                ref.removeObserver(withHandle: handle)
            }
        }
    }

    func listenToUnreadEventUpdateChatIds(
        eventIdByChatId: [String: String],
        userId: String
    ) -> AsyncStream<Set<String>> {
        AsyncStream { continuation in
            guard !userId.isEmpty else {
                continuation.yield([])
                continuation.finish()
                return
            }

            var state = EventUpdateRealtimeState()

            func publish() {
                let unread = Set(eventIdByChatId.compactMap { chatId, eventId -> String? in
                    let latest = state.latestByEventId[eventId] ?? 0
                    let lastRead = state.lastReadByEventId[eventId] ?? 0
                    return latest > lastRead ? chatId : nil
                })
                continuation.yield(unread)
            }

            let updatesRef = rtdb.child("event_updates")
            let readsRef = rtdb.child("event_update_reads").child(userId)

            let updatesHandle = updatesRef.observe(.value) { snapshot in
                var latestByEventId: [String: TimeInterval] = [:]
                if let root = snapshot.value as? [String: Any] {
                    for (eventId, rawValue) in root {
                        guard let payload = rawValue as? [String: Any] else { continue }
                        let latest = (payload["latest"] as? [String: Any]) ?? payload
                        if let millis = latest["timestamp"] as? Double {
                            latestByEventId[eventId] = millis
                        } else if let millis = latest["timestamp"] as? Int {
                            latestByEventId[eventId] = Double(millis)
                        }
                    }
                }
                state.latestByEventId = latestByEventId
                publish()
            }

            let readsHandle = readsRef.observe(.value) { snapshot in
                var lastReadByEventId: [String: TimeInterval] = [:]
                if let root = snapshot.value as? [String: Any] {
                    for (eventId, rawValue) in root {
                        guard let payload = rawValue as? [String: Any] else { continue }
                        if let millis = payload["lastReadAt"] as? Double {
                            lastReadByEventId[eventId] = millis
                        } else if let millis = payload["lastReadAt"] as? Int {
                            lastReadByEventId[eventId] = Double(millis)
                        }
                    }
                }
                state.lastReadByEventId = lastReadByEventId
                publish()
            }

            continuation.onTermination = { _ in
                updatesRef.removeObserver(withHandle: updatesHandle)
                readsRef.removeObserver(withHandle: readsHandle)
            }
        }
    }
    
    func blockUser(currentUserId: String, blockedUserId: String) async throws {
        // Add to current user's blocked list
        try await db.collection("users").document(currentUserId).updateData([
            "blockedUsers": FieldValue.arrayUnion([blockedUserId])
        ])
    }

    func fetchBlockedUsers(userId: String) async throws -> [String] {
        let document = try await db.collection("users").document(userId).getDocument()
        return document.data()?["blockedUsers"] as? [String] ?? []
    }

    func isUserBlockedPair(currentUserId: String, otherUserId: String) async throws -> Bool {
        let blockedUsers = try await fetchBlockedUsers(userId: currentUserId)
        return blockedUsers.contains(otherUserId)
    }
    
    func reportThread(currentUserId: String, chatId: String, reason: String, notes: String? = nil) async throws {
        try await db.collection("moderationReports").addDocument(data: [
            "reporterId": currentUserId,
            "chatId": chatId,
            "reason": reason,
            "notes": notes as Any,
            "status": "open",
            "createdAt": FieldValue.serverTimestamp()
        ])
    }
    
    func unblockUser(currentUserId: String, unblockedUserId: String) async throws {
        try await db.collection("users").document(currentUserId).updateData([
            "blockedUsers": FieldValue.arrayRemove([unblockedUserId])
        ])
    }

    func leaveGroupChat(chatId: String, userId: String) async throws {
        let chatRef = db.collection("chats").document(chatId)
        let snapshot = try await chatRef.getDocument()
        guard var data = snapshot.data(),
              let type = data["type"] as? String,
              type == "group" else {
            return
        }

        var participantIds = data["participants"] as? [String] ?? []
        var participantNames = data["participantNames"] as? [String] ?? []
        if let leavingIndex = participantIds.firstIndex(of: userId) {
            participantIds.remove(at: leavingIndex)
            if leavingIndex < participantNames.count {
                participantNames.remove(at: leavingIndex)
            }
        }

        if participantIds.isEmpty {
            try await deleteChat(chatId: chatId)
            return
        }

        data["participants"] = participantIds
        data["participantNames"] = participantNames
        try await chatRef.updateData([
            "participants": participantIds,
            "participantNames": participantNames
        ])
    }
    
    func fetchThreadCards(chatId: String, limit: Int = 12) async throws -> [ThreadCard] {
        let snapshot = try await db.collection("chats")
            .document(chatId)
            .collection("cards")
            .order(by: "updatedAt", descending: true)
            .limit(to: limit)
            .getDocuments()
        
        return snapshot.documents.compactMap { ThreadCard.fromFirestore($0, chatId: chatId) }
    }
    
    func upsertThreadCard(chatId: String, card: ThreadCard) async throws {
        let ref = db.collection("chats").document(chatId).collection("cards").document(card.id)
        try await ref.setData(card.toFirestore(), merge: true)
    }
    
    func fetchCollabItems(chatId: String, limit: Int = 20) async throws -> [CollabItem] {
        let snapshot = try await db.collection("chats")
            .document(chatId)
            .collection("collab_items")
            .order(by: "updatedAt", descending: true)
            .limit(to: limit)
            .getDocuments()
        
        return snapshot.documents.compactMap { CollabItem.fromFirestore($0, chatId: chatId) }
    }
    
    func upsertCollabItem(chatId: String, item: CollabItem) async throws {
        let ref = db.collection("chats").document(chatId).collection("collab_items").document(item.id)
        try await ref.setData(item.toFirestore(), merge: true)
    }

    func fetchChatLists(userId: String) async throws -> [UserChatList] {
        let snapshot = try await db.collection("users")
            .document(userId)
            .collection("chatLists")
            .order(by: "order", descending: false)
            .getDocuments()

        return snapshot.documents.map { doc in
            let data = doc.data()
            return UserChatList(
                id: doc.documentID,
                name: data["name"] as? String ?? "List",
                chatIds: data["chatIds"] as? [String] ?? [],
                order: data["order"] as? Int ?? 0,
                createdAt: (data["createdAt"] as? Timestamp)?.dateValue() ?? Date(),
                updatedAt: (data["updatedAt"] as? Timestamp)?.dateValue() ?? Date()
            )
        }
    }

    func createChatList(userId: String, name: String, chatIds: [String]) async throws -> String {
        let ref = db.collection("users").document(userId).collection("chatLists").document()
        let payload: [String: Any] = [
            "name": name,
            "chatIds": chatIds,
            "order": Int(Date().timeIntervalSince1970),
            "createdAt": FieldValue.serverTimestamp(),
            "updatedAt": FieldValue.serverTimestamp()
        ]
        try await ref.setData(payload)
        return ref.documentID
    }

    func updateChatList(userId: String, listId: String, name: String? = nil, chatIds: [String]? = nil, order: Int? = nil) async throws {
        var payload: [String: Any] = ["updatedAt": FieldValue.serverTimestamp()]
        if let name {
            payload["name"] = name
        }
        if let chatIds {
            payload["chatIds"] = chatIds
        }
        if let order {
            payload["order"] = order
        }
        try await db.collection("users").document(userId).collection("chatLists").document(listId).setData(payload, merge: true)
    }

    func deleteChatList(userId: String, listId: String) async throws {
        try await db.collection("users").document(userId).collection("chatLists").document(listId).delete()
    }
    
    func fetchEngageThreads(userId: String, includeLegacyRecovery: Bool = true) async throws -> EngageThreadBundle {
        _ = includeLegacyRecovery // Compatibility parameter; full classification always runs.
        var chatThreads = try await fetchUserChats(userId: userId)
        
        var eventDocs: [QueryDocumentSnapshot] = []
        // Merge event memberships from eventGroups (legacy + active pathways)
        if let snapshot = try? await db.collection("eventGroups")
            .whereField("members", arrayContains: userId)
            .getDocuments() {
            eventDocs.append(contentsOf: snapshot.documents)
        }
        if let snapshot = try? await db.collection("eventGroups")
            .whereField("memberIds", arrayContains: userId)
            .getDocuments() {
            eventDocs.append(contentsOf: snapshot.documents)
        }
        if let snapshot = try? await db.collection("eventGroups")
            .whereField("participants", arrayContains: userId)
            .getDocuments() {
            eventDocs.append(contentsOf: snapshot.documents)
        }

        // Blocked direct chats should remain visible in the list.
        
        var seenEventGroup = Set<String>()
        var eventChatIdSet = Set<String>()
        var eventIdByChatId: [String: String] = [:]
        var eventImageByChatId: [String: String] = [:]
        var eventImageByEventId: [String: String] = [:]
        for doc in eventDocs where !seenEventGroup.contains(doc.documentID) {
            seenEventGroup.insert(doc.documentID)
            let data = doc.data()
            let resolvedEventId = ((data["eventId"] as? String) ?? doc.documentID).trimmingCharacters(in: .whitespacesAndNewlines)
            let resolvedEventImage = (
                (data["thumbnailURL"] as? String)
                ?? (data["imageURL"] as? String)
                ?? (data["eventImageURL"] as? String)
                ?? (data["imageName"] as? String)
                ?? (data["groupImageURL"] as? String)
                ?? ""
            )
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if let linkedChatId = (data["chatId"] as? String) ?? (data["groupChatId"] as? String), !linkedChatId.isEmpty {
                eventChatIdSet.insert(linkedChatId)
                if !resolvedEventId.isEmpty {
                    eventIdByChatId[linkedChatId] = resolvedEventId
                }
                if !resolvedEventImage.isEmpty {
                    eventImageByChatId[linkedChatId] = resolvedEventImage
                }
            }
            if !resolvedEventId.isEmpty, !resolvedEventImage.isEmpty {
                eventImageByEventId[resolvedEventId] = resolvedEventImage
            }
            if let recovered = try await ensureChatForEventGroup(eventGroupDoc: doc) {
                eventChatIdSet.insert(recovered.id)
                if !chatThreads.contains(where: { $0.id == recovered.id }) {
                    chatThreads.append(recovered)
                }
            }
        }
        
        // Do not auto-repair on every read; this is expensive and can race-create duplicates.
        // Repair remains available as an explicit action from the Engage UI.

        // Build robust event identity set so personal groups never leak into event actions.
        let registrationsSnapshot: QuerySnapshot? = try? await db.collection("registrations")
            .whereField("uid", isEqualTo: userId)
            .getDocuments()
        let registeredEventIds = Set((registrationsSnapshot?.documents ?? []).compactMap { doc in
            doc.data()["eventId"] as? String
        })

        let eventGroupEventIds = Set(eventDocs.compactMap { doc -> String? in
            let data = doc.data()
            return (data["eventId"] as? String) ?? doc.documentID
        })
        let eventGroupNameOwnerPairs = Set(eventDocs.compactMap { doc -> String? in
            let data = doc.data()
            let groupName = ((data["eventName"] as? String) ?? (data["name"] as? String) ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .lowercased()
            let organizer = ((data["organizerId"] as? String)
                             ?? (data["createdBy"] as? String)
                             ?? (data["userId"] as? String)
                             ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .lowercased()
            guard !groupName.isEmpty else { return nil }
            return "\(groupName)|\(organizer)"
        })

        // Legacy key to catch older groups where only name/organizer linkage exists.
        let eventGroupLegacyKeys = Set(eventDocs.compactMap { doc -> String? in
            let data = doc.data()
            let eventId = (data["eventId"] as? String) ?? doc.documentID
            let groupName = ((data["eventName"] as? String)
                             ?? (data["name"] as? String)
                             ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .lowercased()
            let organizer = ((data["organizerId"] as? String)
                             ?? (data["createdBy"] as? String)
                             ?? (data["userId"] as? String)
                             ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .lowercased()
            guard !eventId.isEmpty else { return nil }
            return "\(eventId)|\(groupName)|\(organizer)"
        })

        let eventIdentifierSet = registeredEventIds.union(eventGroupEventIds)

        var eventThreads = chatThreads
            .filter { chat in
                guard chat.type == "group" else { return false }
                if eventChatIdSet.contains(chat.id) {
                    return true
                }
                if let eventId = chat.eventId, !eventId.isEmpty {
                    return true
                }
                if let eventId = chat.eventId, eventIdentifierSet.contains(eventId) {
                    return true
                }

                let name = (chat.groupName ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                let owner = (chat.creatorId ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                if eventGroupNameOwnerPairs.contains("\(name)|\(owner)") {
                    return true
                }

                guard let eventId = chat.eventId else { return false }
                let key = "\(eventId)|\(name)|\(owner)"
                return eventGroupLegacyKeys.contains(key)
            }
            .sorted { resolvedLastMessageDate(for: $0) > resolvedLastMessageDate(for: $1) }

        // Hydrate event identity + image for legacy rows that are classified as event threads
        for index in eventThreads.indices {
            if (eventThreads[index].eventId ?? "").isEmpty, let mappedEventId = eventIdByChatId[eventThreads[index].id], !mappedEventId.isEmpty {
                eventThreads[index].eventId = mappedEventId
            }

            let currentImage = (eventThreads[index].groupImageURL ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if currentImage.isEmpty {
                if let mappedByChat = eventImageByChatId[eventThreads[index].id], !mappedByChat.isEmpty {
                    eventThreads[index].groupImageURL = mappedByChat
                } else if let eventId = eventThreads[index].eventId, let mappedByEvent = eventImageByEventId[eventId], !mappedByEvent.isEmpty {
                    eventThreads[index].groupImageURL = mappedByEvent
                }
            }
        }

        let dedupedEventThreads = dedupeEventThreads(eventThreads)
        var hydratedEventThreads = dedupedEventThreads

        // Final fallback from events collection for any remaining missing images.
        for index in hydratedEventThreads.indices {
            let image = (hydratedEventThreads[index].groupImageURL ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard image.isEmpty, let eventId = hydratedEventThreads[index].eventId, !eventId.isEmpty else { continue }
            if let resolved = try? await fetchEventImageForEventId(eventId), !resolved.isEmpty {
                hydratedEventThreads[index].groupImageURL = resolved
            }
        }
        
        let personalDirect = chatThreads
            .filter { $0.type != "group" }
            .sorted { resolvedLastMessageDate(for: $0) > resolvedLastMessageDate(for: $1) }
        let dedupedDirect = dedupeDirectThreads(personalDirect)
        
        let eventThreadIdSet = Set(hydratedEventThreads.map(\.id))
        let personalGroups = chatThreads
            .filter { chat in
                guard chat.type == "group", chat.eventId == nil, !eventThreadIdSet.contains(chat.id), !eventChatIdSet.contains(chat.id) else { return false }
                let name = (chat.groupName ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                let owner = (chat.creatorId ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                return !eventGroupNameOwnerPairs.contains("\(name)|\(owner)")
            }
            .sorted { resolvedLastMessageDate(for: $0) > resolvedLastMessageDate(for: $1) }
        let dedupedGroups = dedupeNamedGroups(personalGroups)
        
        return EngageThreadBundle(
            personalDirect: dedupedDirect,
            personalGroups: dedupedGroups,
            eventThreads: hydratedEventThreads
        )
    }

    private func fetchEventImageForEventId(_ eventId: String) async throws -> String? {
        guard !eventId.isEmpty else { return nil }

        let byDocId = try? await db.collection("events").document(eventId).getDocument()
        if let data = byDocId?.data() {
            let image = (
                (data["thumbnailURL"] as? String)
                ?? (data["imageURL"] as? String)
                ?? (data["eventImageURL"] as? String)
                ?? (data["imageName"] as? String)
            )?.trimmingCharacters(in: .whitespacesAndNewlines)
            if let image, !image.isEmpty { return image }
        }

        let byField = try? await db.collection("events")
            .whereField("eventId", isEqualTo: eventId)
            .limit(to: 1)
            .getDocuments()
        if let data = byField?.documents.first?.data() {
            let image = (
                (data["thumbnailURL"] as? String)
                ?? (data["imageURL"] as? String)
                ?? (data["eventImageURL"] as? String)
                ?? (data["imageName"] as? String)
            )?.trimmingCharacters(in: .whitespacesAndNewlines)
            if let image, !image.isEmpty { return image }
        }
        return nil
    }

    func fetchOrganizerEventThreads(organizerId: String) async throws -> [ChatModel] {
        guard !organizerId.isEmpty else { return [] }

        var organizerEventIds = Set<String>()
        var organizerEventTitlesById: [String: String] = [:]

        if let byUserId = try? await db.collection("events").whereField("userId", isEqualTo: organizerId).getDocuments() {
            for doc in byUserId.documents {
                let eventId = (doc.data()["eventId"] as? String) ?? doc.documentID
                organizerEventIds.insert(eventId)
                organizerEventTitlesById[eventId] = doc.data()["title"] as? String ?? ""
            }
        }
        if let byOrganizerUid = try? await db.collection("events").whereField("organizerUid", isEqualTo: organizerId).getDocuments() {
            for doc in byOrganizerUid.documents {
                let eventId = (doc.data()["eventId"] as? String) ?? doc.documentID
                organizerEventIds.insert(eventId)
                organizerEventTitlesById[eventId] = doc.data()["title"] as? String ?? ""
            }
        }

        if organizerEventIds.isEmpty {
            return []
        }

        let allThreads = try await fetchEngageThreads(userId: organizerId)
        var candidates = allThreads.eventThreads.filter { chat in
            guard let eventId = chat.eventId else { return false }
            return organizerEventIds.contains(eventId)
        }

        // Ensure organizer-owned events with missing participant linkage are still visible.
        for eventId in organizerEventIds {
            if candidates.contains(where: { $0.eventId == eventId }) { continue }

            let snapshot = try await db.collection("chats")
                .whereField("eventId", isEqualTo: eventId)
                .whereField("type", isEqualTo: "group")
                .limit(to: 1)
                .getDocuments()
            if let doc = snapshot.documents.first, let chat = ChatModel.fromFirestore(doc) {
                if !chat.participantIds.contains(organizerId) {
                    let organizerDoc = try? await db.collection("users").document(organizerId).getDocument()
                    let organizerName = organizerDoc?.data()?["name"] as? String ?? "Organizer"
                    try? await db.collection("chats").document(chat.id).updateData([
                        "participants": FieldValue.arrayUnion([organizerId]),
                        "participantNames": FieldValue.arrayUnion([organizerName])
                    ])
                }
                candidates.append(chat)
            }

            // Legacy fallback: chat without eventId but with matching organizer/name.
            if let title = organizerEventTitlesById[eventId], !title.isEmpty {
                let legacy = try await db.collection("chats")
                    .whereField("type", isEqualTo: "group")
                    .whereField("creatorId", isEqualTo: organizerId)
                    .whereField("groupName", isEqualTo: title)
                    .limit(to: 1)
                    .getDocuments()
                if let doc = legacy.documents.first, var chat = ChatModel.fromFirestore(doc) {
                    if chat.eventId == nil {
                        try? await db.collection("chats").document(chat.id).updateData(["eventId": eventId])
                        chat.eventId = eventId
                    }
                    candidates.append(chat)
                }
            }

            if !candidates.contains(where: { $0.eventId == eventId }) {
                let eventDoc = try await db.collection("events").document(eventId).getDocument()
                let data = eventDoc.data() ?? [:]
                let title = data["title"] as? String ?? "Event Group"
                let image = (data["thumbnailURL"] as? String)
                    ?? (data["imageURL"] as? String)
                    ?? (data["eventImageURL"] as? String)
                    ?? (data["imageName"] as? String)
                let createdId = try await createGroupChat(
                    creatorId: organizerId,
                    participantIds: [],
                    groupName: title,
                    groupImage: image,
                    eventId: eventId,
                    purposeTag: "Event Coordination"
                )
                if let created = try await fetchChat(chatId: createdId) {
                    candidates.append(created)
                }
            }
        }

        let deduped = dedupeEventThreads(candidates.filter { $0.type == "group" && ($0.eventId != nil) })
        return deduped.sorted { resolvedLastMessageDate(for: $0) > resolvedLastMessageDate(for: $1) }
    }
    
    func repairEventChatMembership(userId: String) async throws -> RepairResult {
        let registrationsSnapshot = try await db.collection("registrations")
            .whereField("uid", isEqualTo: userId)
            .getDocuments()
        
        var membershipsAdded = 0
        var chatsCreated = 0
        
        for registration in registrationsSnapshot.documents {
            guard let eventId = registration.data()["eventId"] as? String else { continue }
            let query = try await db.collection("chats")
                .whereField("eventId", isEqualTo: eventId)
                .whereField("type", isEqualTo: "group")
                .limit(to: 1)
                .getDocuments()
            
            var targetChatId: String
            if let existing = query.documents.first {
                targetChatId = existing.documentID
            } else {
                // Create a recovery chat for this event if missing
                let eventDoc = try await db.collection("events").document(eventId).getDocument()
                let title = eventDoc.data()?["title"] as? String ?? "Event Group"
                let organizerId = eventDoc.data()?["userId"] as? String ?? userId
                let eventImage = (eventDoc.data()?["thumbnailURL"] as? String)
                    ?? (eventDoc.data()?["imageURL"] as? String)
                    ?? (eventDoc.data()?["eventImageURL"] as? String)
                    ?? (eventDoc.data()?["imageName"] as? String)
                targetChatId = try await createGroupChat(
                    creatorId: organizerId,
                    participantIds: [],
                    groupName: title,
                    groupImage: eventImage,
                    eventId: eventId,
                    purposeTag: "Event Coordination"
                )
                chatsCreated += 1
            }
            
            let userDoc = try await db.collection("users").document(userId).getDocument()
            let userName = userDoc.data()?["name"] as? String ?? "Unknown"
            let chatDoc = try await db.collection("chats").document(targetChatId).getDocument()
            let participants = chatDoc.data()?["participants"] as? [String] ?? []
            if !participants.contains(userId) {
                try await db.collection("chats").document(targetChatId).updateData([
                    "participants": FieldValue.arrayUnion([userId]),
                    "participantNames": FieldValue.arrayUnion([userName])
                ])
                membershipsAdded += 1
            }
        }
        
        return RepairResult(
            totalRegistrationsChecked: registrationsSnapshot.documents.count,
            membershipsAdded: membershipsAdded,
            chatsCreated: chatsCreated
        )
    }
    
    /// Deletes a chat or removes a user from a group
    func deleteChat(chatId: String, userId: String) async throws {
        let chatDoc = try await db.collection("chats").document(chatId).getDocument()
        guard let data = chatDoc.data(), let type = data["type"] as? String else { return }
        
        if type == "group" {
            // Remove user from participants
            try await db.collection("chats").document(chatId).updateData([
                "participants": FieldValue.arrayRemove([userId])
            ])
            
            // Should also remove from participantNames if possible, but that requires index finding
            // Ideally we'd store participants as a map or struct in array, but simple array logic for now:
            // verification will just remove ID for access control.
            
        } else {
            // Direct chat: Delete the chat document and subcollections (messages)
            // Note: In a real app, maybe just hide it for this user, but here we delete for both as "Delete Chat"
            try await deleteChat(chatId: chatId)
        }
    }
    
    // MARK: - Private Helpers

    private func resolveEventChatId(eventId: String) async throws -> String {
        guard !eventId.isEmpty else {
            throw NSError(domain: "ChatRepository", code: 400, userInfo: [NSLocalizedDescriptionKey: "Missing event id"])
        }

        let snapshot = try await db.collection("chats")
            .whereField("eventId", isEqualTo: eventId)
            .whereField("type", isEqualTo: "group")
            .limit(to: 1)
            .getDocuments()
        guard let doc = snapshot.documents.first else {
            throw NSError(domain: "ChatRepository", code: 404, userInfo: [NSLocalizedDescriptionKey: "Event group chat not found"])
        }
        return doc.documentID
    }

    private func normalizeCreatorAdminRoleIfNeeded(chat: ChatModel) async throws {
        guard let creatorId = chat.creatorId, !creatorId.isEmpty else { return }
        if chat.groupRoles[creatorId] == .admin { return }
        try await db.collection("chats").document(chat.id).updateData([
            "groupRoles.\(creatorId)": "admin"
        ])
    }

    private func resolvedLastMessageDate(for chat: ChatModel) -> Date {
        chat.lastMessageTime ?? .distantPast
    }

    private func dedupeEventThreads(_ chats: [ChatModel]) -> [ChatModel] {
        var bestByKey: [String: ChatModel] = [:]
        for chat in chats {
            let key = eventIdentityKey(for: chat)
            if let existing = bestByKey[key] {
                if resolvedLastMessageDate(for: chat) > resolvedLastMessageDate(for: existing) {
                    bestByKey[key] = chat
                }
            } else {
                bestByKey[key] = chat
            }
        }
        return bestByKey.values.sorted { resolvedLastMessageDate(for: $0) > resolvedLastMessageDate(for: $1) }
    }

    private func dedupeDirectThreads(_ chats: [ChatModel]) -> [ChatModel] {
        var bestByPair: [String: ChatModel] = [:]
        for chat in chats {
            let pair = chat.participantIds.sorted().joined(separator: "|")
            if let existing = bestByPair[pair] {
                if resolvedLastMessageDate(for: chat) > resolvedLastMessageDate(for: existing) {
                    bestByPair[pair] = chat
                }
            } else {
                bestByPair[pair] = chat
            }
        }
        return bestByPair.values.sorted { resolvedLastMessageDate(for: $0) > resolvedLastMessageDate(for: $1) }
    }

    private func dedupeNamedGroups(_ chats: [ChatModel]) -> [ChatModel] {
        var bestByKey: [String: ChatModel] = [:]
        for chat in chats {
            let name = (chat.groupName ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let owner = (chat.creatorId ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let participants = chat.participantIds.sorted().joined(separator: "|")
            let key = [name, owner, participants].joined(separator: "::")
            if let existing = bestByKey[key] {
                if resolvedLastMessageDate(for: chat) > resolvedLastMessageDate(for: existing) {
                    bestByKey[key] = chat
                }
            } else {
                bestByKey[key] = chat
            }
        }
        return bestByKey.values.sorted { resolvedLastMessageDate(for: $0) > resolvedLastMessageDate(for: $1) }
    }

    private func eventIdentityKey(for chat: ChatModel) -> String {
        let event = (chat.eventId ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !event.isEmpty {
            return event
        }
        let name = (chat.groupName ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let owner = (chat.creatorId ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return [event, name, owner].joined(separator: "::")
    }
    
    private func ensureChatForEventGroup(eventGroupDoc: QueryDocumentSnapshot) async throws -> ChatModel? {
        let data = eventGroupDoc.data()
        let eventId = (data["eventId"] as? String) ?? eventGroupDoc.documentID
        
        let existing = try await db.collection("chats")
            .whereField("eventId", isEqualTo: eventId)
            .whereField("type", isEqualTo: "group")
            .limit(to: 1)
            .getDocuments()
        
        if let chatDoc = existing.documents.first {
            return ChatModel.fromFirestore(chatDoc)
        }
        
        let groupName = (data["eventName"] as? String)
            ?? (data["name"] as? String)
            ?? "Event Group"
        let eventImage = (data["imageURL"] as? String)
            ?? (data["thumbnailURL"] as? String)
            ?? (data["eventImageURL"] as? String)
            ?? (data["imageName"] as? String)
        let organizerId = (data["organizerId"] as? String)
            ?? (data["createdBy"] as? String)
            ?? (data["userId"] as? String)
            ?? currentUserId
            ?? ""
        let memberIds = (data["members"] as? [String])
            ?? (data["memberIds"] as? [String])
            ?? []
        let memberNames = (data["memberNames"] as? [String]) ?? []
        
        let chat = ChatModel(
            id: "",
            participantIds: Array(Set(memberIds + [organizerId]).filter { !$0.isEmpty }),
            participantNames: memberNames,
            lastMessage: "Welcome to \(groupName)",
            lastMessageTime: Date(),
            unreadCount: 0,
            type: "group",
            groupName: groupName,
            groupImageURL: eventImage,
            purposeTag: "Event Coordination",
            eventId: eventId,
            creatorId: organizerId
        )
        
        let createdId = try await createChat(chat)
        let createdDoc = try await db.collection("chats").document(createdId).getDocument()
        return ChatModel.fromFirestore(createdDoc)
    }

    func refreshChatSummaryAfterMessageMutation(chatId: String) async throws {
        let currentUserId = Auth.auth().currentUser?.uid ?? ""
        let chatDoc = try await db.collection("chats").document(chatId).getDocument()
        guard chatDoc.exists else { return }
        guard let chat = ChatModel.fromFirestore(chatDoc) else { return }

        let messagesSnapshot = try await db.collection("chats").document(chatId)
            .collection("messages")
            .order(by: "timestamp", descending: true)
            .limit(to: 100)
            .getDocuments()

        let visible = messagesSnapshot.documents
            .compactMap { ChatMessage.fromFirestore($0, currentUserId: currentUserId) }
            .first { message in
                !message.deletedForUserIds.contains(currentUserId)
                && (message.expiresAt == nil || message.expiresAt! > Date())
            }

        if let visible {
            let preview: String
            switch visible.type {
            case .text:
                preview = visible.deletedForEveryone ? "This message was deleted" : visible.content
            case .image:
                preview = "Sent an image"
            case .video:
                preview = "Sent a video"
            case .file:
                preview = "Sent a file"
            case .audio:
                preview = "Sent an audio message"
            }
            try await db.collection("chats").document(chatId).updateData([
                "lastMessage": preview,
                "lastMessageTimestamp": Timestamp(date: visible.timestamp),
                "lastMessageTime": Timestamp(date: visible.timestamp),
                "lastMessageSenderId": visible.senderId,
                "lastMessageSenderName": visible.senderName
            ])
            try? await fanoutChatSummaryRTDB(
                chat: chat,
                displayContent: preview,
                senderId: visible.senderId,
                senderName: visible.senderName,
                timestamp: visible.timestamp
            )
        } else {
            try await db.collection("chats").document(chatId).updateData([
                "lastMessage": FieldValue.delete(),
                "lastMessageTimestamp": FieldValue.delete(),
                "lastMessageTime": FieldValue.delete(),
                "lastMessageSenderId": FieldValue.delete(),
                "lastMessageSenderName": FieldValue.delete()
            ])
            for uid in chat.participantIds where !uid.isEmpty {
                try? await rtdb.child("chat_summary").child(uid).child(chatId).removeValue()
            }
        }
    }

    private func parseTimestampMap(_ raw: Any?) -> [String: Date] {
        guard let map = raw as? [String: Any] else { return [:] }
        var parsed: [String: Date] = [:]
        for (key, value) in map {
            if let ts = value as? Timestamp {
                parsed[key] = ts.dateValue()
            } else if let date = value as? Date {
                parsed[key] = date
            }
        }
        return parsed
    }

    private func parseRTDBMillis(_ raw: Any?) -> Date? {
        if let value = raw as? Double {
            return Date(timeIntervalSince1970: value / 1000)
        }
        if let value = raw as? Int {
            return Date(timeIntervalSince1970: Double(value) / 1000)
        }
        if let value = raw as? NSNumber {
            return Date(timeIntervalSince1970: value.doubleValue / 1000)
        }
        return nil
    }
}
