//
//  NotificationRepository.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import Foundation
import FirebaseFirestore
import FirebaseAuth
import Combine

class NotificationRepository: ObservableObject {
    
    private let db = Firestore.firestore()
    
    @Published var notifications: [NotificationModel] = []
    @Published var unreadCount: Int = 0
    
    // MARK: - Notification CRUD Operations
    
    func createNotification(_ notification: NotificationModel) async throws -> String {
        let docRef = try await db.collection("notifications").addDocument(data: notification.toFirestore())
        return docRef.documentID
    }
    
    func fetchNotifications(userId: String, limit: Int = 50) async throws -> [NotificationModel] {
        let snapshot = try await db.collection("notifications")
            .whereField("userId", isEqualTo: userId)
            .order(by: "timestamp", descending: true)
            .limit(to: limit)
            .getDocuments()
        
        return snapshot.documents.compactMap { NotificationModel.fromFirestore($0) }
    }
    
    func fetchUnreadNotifications(userId: String) async throws -> [NotificationModel] {
        let snapshot = try await db.collection("notifications")
            .whereField("userId", isEqualTo: userId)
            .whereField("isRead", isEqualTo: false)
            .order(by: "timestamp", descending: true)
            .getDocuments()
        
        return snapshot.documents.compactMap { NotificationModel.fromFirestore($0) }
    }
    
    func markNotificationAsRead(notificationId: String) async throws {
        try await db.collection("notifications").document(notificationId).updateData([
            "isRead": true
        ])
    }
    
    func markAllNotificationsAsRead(userId: String) async throws {
        let snapshot = try await db.collection("notifications")
            .whereField("userId", isEqualTo: userId)
            .whereField("isRead", isEqualTo: false)
            .getDocuments()
        
        let batch = db.batch()
        snapshot.documents.forEach { document in
            batch.updateData(["isRead": true], forDocument: document.reference)
        }
        
        try await batch.commit()
    }
    
    func deleteNotification(notificationId: String) async throws {
        try await db.collection("notifications").document(notificationId).delete()
    }
    
    func deleteAllNotifications(userId: String) async throws {
        let snapshot = try await db.collection("notifications")
            .whereField("userId", isEqualTo: userId)
            .getDocuments()
        
        let batch = db.batch()
        snapshot.documents.forEach { batch.deleteDocument($0.reference) }
        try await batch.commit()
    }
    
    // MARK: - Notification by Type
    
    func fetchNotificationsByType(userId: String, type: String, limit: Int = 20) async throws -> [NotificationModel] {
        let snapshot = try await db.collection("notifications")
            .whereField("userId", isEqualTo: userId)
            .whereField("type", isEqualTo: type)
            .order(by: "timestamp", descending: true)
            .limit(to: limit)
            .getDocuments()
        
        return snapshot.documents.compactMap { NotificationModel.fromFirestore($0) }
    }
    
    // MARK: - Unread Count
    
    func fetchUnreadCount(userId: String) async throws -> Int {
        let snapshot = try await db.collection("notifications")
            .whereField("userId", isEqualTo: userId)
            .whereField("isRead", isEqualTo: false)
            .getDocuments()
        
        return snapshot.documents.count
    }
    
    // MARK: - Real-time Listeners
    
    func observeNotifications(userId: String, completion: @escaping ([NotificationModel]) -> Void) -> ListenerRegistration {
        return db.collection("notifications")
            .whereField("userId", isEqualTo: userId)
            .order(by: "timestamp", descending: true)
            .limit(to: 50)
            .addSnapshotListener { snapshot, error in
                guard let snapshot = snapshot else {
                    completion([])
                    return
                }
                
                let notifications = snapshot.documents.compactMap { NotificationModel.fromFirestore($0) }
                completion(notifications)
            }
    }
    
    func observeUnreadCount(userId: String, completion: @escaping (Int) -> Void) -> ListenerRegistration {
        return db.collection("notifications")
            .whereField("userId", isEqualTo: userId)
            .whereField("isRead", isEqualTo: false)
            .addSnapshotListener { snapshot, error in
                guard let snapshot = snapshot else {
                    completion(0)
                    return
                }
                
                completion(snapshot.documents.count)
            }
    }
    
    // MARK: - Notification Creation Helpers
    
    func createChatNotification(userId: String, senderId: String, senderName: String, 
                               message: String, chatId: String) async throws {
        let notification = NotificationModel(
            id: UUID().uuidString,
            userId: userId,
            senderId: senderId,
            title: "\(senderName) sent you a message",
            message: message,
            date: Date(),
            isRead: false,
            type: "chat",
            eventId: nil,
            chatId: chatId
        )
        
        _ = try await createNotification(notification)
    }
    
    func createEventNotification(userId: String, title: String, message: String, 
                                eventId: String, type: String = "event") async throws {
        let notification = NotificationModel(
            id: UUID().uuidString,
            userId: userId,
            senderId: nil,
            title: title,
            message: message,
            date: Date(),
            isRead: false,
            type: type,
            eventId: eventId,
            chatId: nil
        )
        
        _ = try await createNotification(notification)
    }
    
    func createGroupNotification(userId: String, title: String, message: String, 
                                 groupId: String, type: String = "group") async throws {
        let notification = NotificationModel(
            id: UUID().uuidString,
            userId: userId,
            senderId: nil,
            title: title,
            message: message,
            date: Date(),
            isRead: false,
            type: type,
            eventId: nil,
            chatId: nil
        )
        
        _ = try await createNotification(notification)
    }
}
