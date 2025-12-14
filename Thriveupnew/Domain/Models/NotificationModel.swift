//
//  NotificationModel.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import Foundation
import FirebaseFirestore

struct NotificationModel: Identifiable, Equatable {
    let id: String
    let userId: String
    let senderId: String?
    let title: String
    let message: String
    let date: Date
    var isRead: Bool
    let type: String
    let eventId: String?
    let chatId: String?
    let imageUrl: String?
    let eventName: String?
    let eventImageName: String?
    
    init(id: String, userId: String, senderId: String? = nil, title: String,
         message: String, date: Date, isRead: Bool = false, type: String = "general",
         eventId: String? = nil, chatId: String? = nil, imageUrl: String? = nil,
         eventName: String? = nil, eventImageName: String? = nil) {
        self.id = id
        self.userId = userId
        self.senderId = senderId
        self.title = title
        self.message = message
        self.date = date
        self.isRead = isRead
        self.type = type
        self.eventId = eventId
        self.chatId = chatId
        self.imageUrl = imageUrl
        self.eventName = eventName
        self.eventImageName = eventImageName
    }
    
    static func fromFirestore(_ document: DocumentSnapshot) -> NotificationModel? {
        guard let data = document.data() else { return nil }
        
        return NotificationModel(
            id: document.documentID,
            userId: data["userId"] as? String ?? "",
            senderId: data["senderId"] as? String,
            title: data["title"] as? String ?? "Notification",
            message: data["message"] as? String ?? "",
            date: (data["timestamp"] as? Timestamp)?.dateValue() ?? Date(),
            isRead: data["isRead"] as? Bool ?? false,
            type: data["type"] as? String ?? "general",
            eventId: data["eventId"] as? String,
            chatId: data["chatId"] as? String,
            imageUrl: data["senderImageURL"] as? String,
            eventName: data["eventName"] as? String,
            eventImageName: data["eventImageName"] as? String
        )
    }
    
    func toFirestore() -> [String: Any] {
        var dict: [String: Any] = [
            "userId": userId,
            "title": title,
            "message": message,
            "timestamp": Timestamp(date: date),
            "isRead": isRead,
            "type": type
        ]
        
        if let senderId = senderId {
            dict["senderId"] = senderId
        }
        if let eventId = eventId {
            dict["eventId"] = eventId
        }
        if let chatId = chatId {
            dict["chatId"] = chatId
        }
        if let imageUrl = imageUrl {
            dict["senderImageURL"] = imageUrl
        }
        if let eventName = eventName {
            dict["eventName"] = eventName
        }
        if let eventImageName = eventImageName {
            dict["eventImageName"] = eventImageName
        }
        
        return dict
    }
}

extension Array where Element == NotificationModel {
    var unreadNotifications: [NotificationModel] {
        return self.filter { !$0.isRead }
    }
    
    var unreadCount: Int {
        return self.filter { !$0.isRead }.count
    }
    
    var chatNotifications: [NotificationModel] {
        return self.filter { $0.chatId != nil }
    }
    
    var sortedByDate: [NotificationModel] {
        return self.sorted { $0.date > $1.date }
    }
    
    func groupedByChat() -> [String?: [NotificationModel]] {
        return Dictionary(grouping: self) { $0.chatId }
    }
}
