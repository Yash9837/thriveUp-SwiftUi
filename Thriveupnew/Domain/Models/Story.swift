//
//  Story.swift
//  ThriveUp
//
//  Created on 12/26/25.
//

import Foundation
import FirebaseFirestore

struct Story: Identifiable, Codable, Equatable {
    let id: String
    let userId: String
    let userName: String
    let userImage: String?
    let mediaUrl: String // URL to image/video
    let eventId: String?
    let eventName: String?
    let createdAt: Date
    let expiresAt: Date
    
    var isLive: Bool {
        return Date() < expiresAt
    }
    
    init(id: String = UUID().uuidString,
         userId: String,
         userName: String,
         userImage: String?,
         mediaUrl: String,
         eventId: String? = nil,
         eventName: String? = nil,
         createdAt: Date = Date()) {
        self.id = id
        self.userId = userId
        self.userName = userName
        self.userImage = userImage
        self.mediaUrl = mediaUrl
        self.eventId = eventId
        self.eventName = eventName
        self.createdAt = createdAt
        self.expiresAt = Calendar.current.date(byAdding: .hour, value: 24, to: createdAt) ?? createdAt
    }
    
    // Firestore Helper
    static func fromFirestore(_ document: DocumentSnapshot) -> Story? {
        guard let data = document.data() else { return nil }
        
        return Story(
            id: document.documentID,
            userId: data["userId"] as? String ?? "",
            userName: data["userName"] as? String ?? "Unknown",
            userImage: data["userImage"] as? String,
            mediaUrl: data["mediaUrl"] as? String ?? "",
            eventId: data["eventId"] as? String,
            eventName: data["eventName"] as? String,
            createdAt: (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
        )
    }
    
    func toFirestore() -> [String: Any] {
        var dict: [String: Any] = [
            "userId": userId,
            "userName": userName,
            "mediaUrl": mediaUrl,
            "createdAt": Timestamp(date: createdAt),
            "expiresAt": Timestamp(date: expiresAt)
        ]
        
        if let userImage = userImage { dict["userImage"] = userImage }
        if let eventId = eventId { dict["eventId"] = eventId }
        if let eventName = eventName { dict["eventName"] = eventName }
        
        return dict
    }
}

// MARK: - Story Group (Groups multiple stories from same user)
struct UserStoryGroup: Identifiable {
    let id: String // Same as userId
    let userId: String
    let userName: String
    let userImage: String?
    let stories: [Story] // All stories from this user, sorted by createdAt
    
    var latestStory: Story? {
        stories.first
    }
    
    var storyCount: Int {
        stories.count
    }
    
    init(userId: String, userName: String, userImage: String?, stories: [Story]) {
        self.id = userId
        self.userId = userId
        self.userName = userName
        self.userImage = userImage
        self.stories = stories.sorted { $0.createdAt > $1.createdAt }
    }
    
    // Create groups from flat story array
    static func groupStories(_ stories: [Story]) -> [UserStoryGroup] {
        let grouped = Dictionary(grouping: stories) { $0.userId }
        
        return grouped.compactMap { (userId, userStories) -> UserStoryGroup? in
            guard let first = userStories.first else { return nil }
            return UserStoryGroup(
                userId: userId,
                userName: first.userName,
                userImage: first.userImage,
                stories: userStories
            )
        }
        .sorted { ($0.latestStory?.createdAt ?? .distantPast) > ($1.latestStory?.createdAt ?? .distantPast) }
    }
}
