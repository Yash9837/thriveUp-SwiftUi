//
//  ChatRepository.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import Foundation
import FirebaseFirestore
import FirebaseAuth
import Combine

class ChatRepository: ObservableObject {
    
    let db = Firestore.firestore()
    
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
        let snapshot = try await db.collection("chats")
            .whereField("participants", arrayContains: userId)
            .order(by: "lastMessageTimestamp", descending: true)
            .getDocuments()
        
        return snapshot.documents.compactMap { ChatModel.fromFirestore($0) }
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
    
    func sendMessage(chatId: String, senderId: String, content: String, type: MessageType, mediaUrl: String? = nil) async throws -> String {
        let message = ChatMessage(
            id: "",
            chatId: chatId,
            senderId: senderId,
            senderName: "", // Should be fetched from user profile
            content: content,
            timestamp: Date(),
            type: type,
            isRead: false,
            mediaUrl: mediaUrl
        )
        
        let messageData = message.toFirestore()
        let docRef = try await db.collection("chats").document(chatId)
            .collection("messages").addDocument(data: messageData)
        
        // Update chat's last message info
        let displayContent = type == .text ? content : (type == .image ? "Sent an image" : "Sent a video")
        
        try await db.collection("chats").document(chatId).updateData([
            "lastMessage": displayContent,
            "lastMessageTimestamp": Timestamp(date: Date()),
            "lastMessageSenderId": senderId
        ])
        
        return docRef.documentID
    }
    
    func sendMessage(_ message: MessageModel, chatId: String) async throws -> String {
        return try await sendMessage(
            chatId: chatId,
            senderId: message.senderId,
            content: message.content,
            type: message.type,
            mediaUrl: message.mediaUrl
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
    }
    
    func updateMessage(chatId: String, messageId: String, newContent: String) async throws {
        try await db.collection("chats").document(chatId)
            .collection("messages").document(messageId).updateData([
                "content": newContent,
                "isEdited": true
            ])
    }
    
    func markMessageAsRead(chatId: String, messageId: String) async throws {
        try await db.collection("chats").document(chatId)
            .collection("messages").document(messageId).updateData([
                "isRead": true
            ])
    }
    
    // MARK: - Typing Indicators
    
    func updateTypingIndicator(chatId: String, userId: String, isTyping: Bool) async throws {
        guard !chatId.isEmpty, !userId.isEmpty else {
            print("⚠️ Cannot update typing indicator: chatId or userId is empty")
            return
        }
        
        let typingData: [String: Any] = [
            "userId": userId,
            "isTyping": isTyping,
            "timestamp": FieldValue.serverTimestamp()
        ]
        
        try await db.collection("chats").document(chatId)
            .collection("typing").document(userId).setData(typingData)
    }
    
    func observeTypingStatus(chatId: String, completion: @escaping ([String]) -> Void) -> ListenerRegistration {
        return db.collection("chats").document(chatId)
            .collection("typing")
            .whereField("isTyping", isEqualTo: true)
            .addSnapshotListener { snapshot, error in
                guard let snapshot = snapshot else {
                    completion([])
                    return
                }
                
                let typingUserIds = snapshot.documents.compactMap { $0.data()["userId"] as? String }
                completion(typingUserIds)
            }
    }
    
    // MARK: - Unread Count Management
    
    func updateUnreadCount(chatId: String, userId: String, count: Int) async throws {
        try await db.collection("users").document(userId)
            .collection("chats").document(chatId).setData([
                "unreadCount": count,
                "lastUpdated": FieldValue.serverTimestamp()
            ], merge: true)
    }
    
    func markChatAsRead(chatId: String, userId: String) async throws {
        try await updateUnreadCount(chatId: chatId, userId: userId, count: 0)
    }
    
    func fetchUnreadCount(chatId: String, userId: String) async throws -> Int {
        let document = try await db.collection("users").document(userId)
            .collection("chats").document(chatId).getDocument()
        
        return document.data()?["unreadCount"] as? Int ?? 0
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
            let listener = db.collection("chats").document(chatId)
                .collection("typing")
                .whereField("isTyping", isEqualTo: true)
                .addSnapshotListener { snapshot, error in
                    guard let snapshot = snapshot else {
                        continuation.yield([])
                        return
                    }
                    
                    let typingUserIds = snapshot.documents.compactMap {
                        $0.data()["userId"] as? String
                    }
                    continuation.yield(typingUserIds)
                }
            
            continuation.onTermination = { _ in
                listener.remove()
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
            .order(by: "lastMessageTimestamp", descending: true)
            .addSnapshotListener { snapshot, error in
                guard let snapshot = snapshot else {
                    completion([])
                    return
                }
                
                let chats = snapshot.documents.compactMap { ChatModel.fromFirestore($0) }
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
                    let timestamp = (data["lastMessageTime"] as? Timestamp)?.dateValue()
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
    
    func createGroupChat(creatorId: String, participantIds: [String], groupName: String, groupImage: String? = nil, eventId: String? = nil) async throws -> String {
        print("👥 Creating Group Chat: \(groupName)")
        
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
            eventId: eventId,
            creatorId: creatorId
        )
        
        let chatId = try await createChat(newChat)
        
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
                    let timestamp = (document.data()["lastMessageTime"] as? Timestamp)?.dateValue()
                    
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
        try await db.collection("users").document(userId)
            .collection("chats").document(chatId).setData([
                "isMuted": isMuted
            ], merge: true)
    }
    
    func blockUser(currentUserId: String, blockedUserId: String) async throws {
        // Add to current user's blocked list
        try await db.collection("users").document(currentUserId).updateData([
            "blockedUsers": FieldValue.arrayUnion([blockedUserId])
        ])
    }
    
    func unblockUser(currentUserId: String, unblockedUserId: String) async throws {
        try await db.collection("users").document(currentUserId).updateData([
            "blockedUsers": FieldValue.arrayRemove([unblockedUserId])
        ])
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
}
