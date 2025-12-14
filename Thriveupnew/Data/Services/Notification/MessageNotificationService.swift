//
//  MessageNotificationService.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import Foundation
import FirebaseFirestore
import FirebaseAuth
import UserNotifications
import Combine

@MainActor
class MessageNotificationService: ObservableObject {
    
    static let shared = MessageNotificationService()
    
    private let db = Firestore.firestore()
    private var chatListeners: [String: ListenerRegistration] = [:]
    private var mainListener: ListenerRegistration?
    private var processedMessageIds = Set<String>()
    private let lastProcessedMessagesKey = "lastProcessedMessagesTimestamp"
    
    @Published var unreadMessageCount: Int = 0
    
    private init() {}
    
    // MARK: - Public Methods
    
    func startListeningForNewMessages() {
        guard let currentUserId = Auth.auth().currentUser?.uid else {
            print("User not authenticated.")
            return
        }
        
        Task {
            removeAllListeners()
            processedMessageIds.removeAll()
            
            let lastProcessedTimestamp = getLastProcessedTimestamp(for: currentUserId)
            
            mainListener = db.collection("chats")
                .whereField("participants", arrayContains: currentUserId)
                .addSnapshotListener { [weak self] snapshot, error in
                    guard let self = self, let snapshot = snapshot else {
                        print("Error listening for chat updates: \(error?.localizedDescription ?? "Unknown error")")
                        return
                    }
                    
                    for change in snapshot.documentChanges {
                        if change.type == .added || change.type == .modified {
                            let chatId = change.document.documentID
                            Task {
                                await self.listenForNewMessagesInChat(
                                    chatId: chatId,
                                    currentUserId: currentUserId,
                                    lastProcessedTimestamp: lastProcessedTimestamp
                                )
                            }
                        }
                    }
                }
        }
    }
    
    func markAllMessagesAsRead(chatId: String) async {
        guard let userId = Auth.auth().currentUser?.uid else { return }
        
        let userChatRef = db.collection("users").document(userId)
            .collection("chats").document(chatId)
        
        do {
            try await userChatRef.updateData(["unreadCount": 0])
            
            let snapshot = try await db.collection("notifications")
                .whereField("userId", isEqualTo: userId)
                .whereField("chatId", isEqualTo: chatId)
                .whereField("isRead", isEqualTo: false)
                .getDocuments()
            
            let batch = db.batch()
            snapshot.documents.forEach { document in
                batch.updateData(["isRead": true], forDocument: document.reference)
            }
            
            try await batch.commit()
        } catch {
            print("Error marking messages as read: \(error.localizedDescription)")
        }
    }
    
    func deleteAllNotifications() async throws {
        guard let userId = Auth.auth().currentUser?.uid else {
            throw NSError(domain: "MessageNotificationService", code: -1,
                         userInfo: [NSLocalizedDescriptionKey: "User not authenticated"])
        }
        
        let snapshot = try await db.collection("notifications")
            .whereField("userId", isEqualTo: userId)
            .getDocuments()
        
        if snapshot.documents.isEmpty { return }
        
        let batch = db.batch()
        snapshot.documents.forEach { batch.deleteDocument($0.reference) }
        try await batch.commit()
    }
    
    func removeAllListeners() {
        mainListener?.remove()
        mainListener = nil
        
        chatListeners.values.forEach { $0.remove() }
        chatListeners.removeAll()
        
        processedMessageIds.removeAll()
    }
    
    // MARK: - Private Methods
    
    private func listenForNewMessagesInChat(chatId: String, currentUserId: String,
                                           lastProcessedTimestamp: Date) async {
        if let existingListener = chatListeners[chatId] {
            existingListener.remove()
            chatListeners.removeValue(forKey: chatId)
        }
        
        do {
            let document = try await db.collection("chats").document(chatId).getDocument()
            guard let chatData = document.data(),
                  let participants = chatData["participants"] as? [String] else {
                return
            }
            
            let messagesRef = db.collection("chats").document(chatId).collection("messages")
                .whereField("timestamp", isGreaterThan: lastProcessedTimestamp)
                .order(by: "timestamp", descending: true)
            
            let listener = messagesRef.addSnapshotListener { [weak self] snapshot, error in
                guard let self = self, let snapshot = snapshot else { return }
                
                var latestTimestamp = lastProcessedTimestamp
                
                for change in snapshot.documentChanges where change.type == .added {
                    let messageData = change.document.data()
                    let messageId = change.document.documentID
                    
                    if self.processedMessageIds.contains(messageId) { continue }
                    
                    self.processedMessageIds.insert(messageId)
                    
                    if let timestamp = (messageData["timestamp"] as? Timestamp)?.dateValue(),
                       timestamp > latestTimestamp {
                        latestTimestamp = timestamp
                    }
                    
                    if let senderId = messageData["senderId"] as? String,
                       senderId != currentUserId,
                       let messageContent = messageData["messageContent"] as? String {
                        
                        for participantId in participants where participantId != senderId && participantId == currentUserId {
                            Task {
                                let senderName = await self.getUserName(userId: senderId)
                                let notificationTitle = "\(senderName) sent you a message"
                                
                                await self.createNotification(
                                    for: participantId,
                                    title: notificationTitle,
                                    message: messageContent,
                                    chatId: chatId,
                                    messageId: messageId,
                                    senderId: senderId
                                )
                            }
                        }
                    }
                }
                
                if latestTimestamp > lastProcessedTimestamp {
                    self.saveLastProcessedTimestamp(latestTimestamp, for: currentUserId)
                }
            }
            
            chatListeners[chatId] = listener
            
        } catch {
            print("Error setting up chat listener: \(error.localizedDescription)")
        }
    }
    
    private func getUserName(userId: String) async -> String {
        do {
            let document = try await db.collection("users").document(userId).getDocument()
            if let name = document.data()?["name"] as? String {
                return name
            }
        } catch {
            print("Error fetching user name: \(error.localizedDescription)")
        }
        return "Someone"
    }
    
    private func createNotification(for userId: String, title: String, message: String,
                                   chatId: String, messageId: String, senderId: String) async {
        let notificationData: [String: Any] = [
            "userId": userId,
            "title": title,
            "message": message,
            "timestamp": FieldValue.serverTimestamp(),
            "isRead": false,
            "type": "chat",
            "chatId": chatId,
            "messageId": messageId,
            "senderId": senderId
        ]
        
        do {
            try await db.collection("notifications").addDocument(data: notificationData)
            await incrementUnreadCount(chatId: chatId, userId: userId)
        } catch {
            print("Error creating notification: \(error.localizedDescription)")
        }
    }
    
    private func incrementUnreadCount(chatId: String, userId: String) async {
        let userChatRef = db.collection("users").document(userId)
            .collection("chats").document(chatId)
        
        do {
            try await db.runTransaction({ (transaction, errorPointer) -> Any? in
                let userChatDocument: DocumentSnapshot
                do {
                    try userChatDocument = transaction.getDocument(userChatRef)
                } catch let fetchError as NSError {
                    errorPointer?.pointee = fetchError
                    return nil
                }
                
                let newCount = (userChatDocument.data()?["unreadCount"] as? Int ?? 0) + 1
                
                if userChatDocument.exists {
                    transaction.updateData(["unreadCount": newCount], forDocument: userChatRef)
                } else {
                    transaction.setData(["unreadCount": newCount], forDocument: userChatRef)
                }
                
                return nil
            })
        } catch {
            print("Error updating unread count: \(error.localizedDescription)")
        }
    }
    
    private func getLastProcessedTimestamp(for userId: String) -> Date {
        let userDefaults = UserDefaults.standard
        let timestampKey = "\(lastProcessedMessagesKey)_\(userId)"
        
        if userDefaults.object(forKey: timestampKey) != nil {
            let timestamp = userDefaults.double(forKey: timestampKey)
            if timestamp > 0 {
                return Date(timeIntervalSince1970: timestamp)
            }
        }
        
        return Date().addingTimeInterval(-24 * 60 * 60)
    }
    
    private func saveLastProcessedTimestamp(_ timestamp: Date, for userId: String) {
        let userDefaults = UserDefaults.standard
        let timestampKey = "\(lastProcessedMessagesKey)_\(userId)"
        userDefaults.set(timestamp.timeIntervalSince1970, forKey: timestampKey)
    }
}
