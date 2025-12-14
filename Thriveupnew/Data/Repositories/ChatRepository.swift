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
    
    private let db = Firestore.firestore()
    
    @Published var chats: [ChatModel] = []
    @Published var messages: [String: [MessageModel]] = [:] // chatId: [messages]
    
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
    
    func sendMessage(_ message: MessageModel, chatId: String) async throws -> String {
        let messageData = message.toFirestore()
        let docRef = try await db.collection("chats").document(chatId)
            .collection("messages").addDocument(data: messageData)
        
        // Update chat's last message info
        try await db.collection("chats").document(chatId).updateData([
            "lastMessage": message.messageContent,
            "lastMessageTimestamp": message.timestamp,
            "lastMessageSenderId": message.senderId
        ])
        
        return docRef.documentID
    }
    
    func fetchMessages(chatId: String, limit: Int = 50, currentUserId: String) async throws -> [MessageModel] {
        let snapshot = try await db.collection("chats").document(chatId)
            .collection("messages")
            .order(by: "timestamp", descending: true)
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
                "messageContent": newContent,
                "isEdited": true
            ])
    }
    
    // MARK: - Typing Indicators
    
    func updateTypingStatus(chatId: String, userId: String, isTyping: Bool) async throws {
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
        // Check if chat already exists
        let snapshot = try await db.collection("chats")
            .whereField("participants", arrayContains: currentUserId)
            .whereField("type", isEqualTo: "direct")
            .getDocuments()
        
        for document in snapshot.documents {
            if let participants = document.data()["participants"] as? [String],
               participants.contains(otherUserId) && participants.count == 2 {
                return document.documentID
            }
        }
        
        // Create new chat if none exists
        let newChat = ChatModel(
            id: "",
            participantIds: [currentUserId, otherUserId],
            participantNames: [],
            lastMessage: nil,
            lastMessageTime: nil,
            unreadCount: 0
        )
        
        return try await createChat(newChat)
    }
    
    func muteChat(chatId: String, userId: String, isMuted: Bool) async throws {
        try await db.collection("users").document(userId)
            .collection("chats").document(chatId).setData([
                "isMuted": isMuted
            ], merge: true)
    }
    
    func blockUser(currentUserId: String, blockedUserId: String) async throws {
        try await db.collection("users").document(currentUserId).updateData([
            "blockedUsers": FieldValue.arrayUnion([blockedUserId])
        ])
    }
    
    func unblockUser(currentUserId: String, unblockedUserId: String) async throws {
        try await db.collection("users").document(currentUserId).updateData([
            "blockedUsers": FieldValue.arrayRemove([unblockedUserId])
        ])
    }
}
