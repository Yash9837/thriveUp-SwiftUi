//
//  StoriesRepository.swift
//  ThriveUp
//
//  Created on 12/26/25.
//

import Foundation
import FirebaseFirestore

class StoriesRepository {
    private let db = Firestore.firestore()
    
    // Create a new story
    func addStory(story: Story) async throws {
        try await db.collection("stories").document(story.id).setData(story.toFirestore())
    }
    
    // Fetch stories for a list of users (e.g., friends + self)
    func fetchStories(userIds: [String]) async throws -> [Story] {
        guard !userIds.isEmpty else { 
            print("[StoriesRepo] userIds is empty, returning []")
            return [] 
        }
        
        print("[StoriesRepo] Querying stories for userIds: \(userIds.prefix(10))")
        
        // Firestore 'in' queries are limited to 10-30 items usually.
        // For scalability, we might fetch "recent stories" global or chunk requests.
        // For now, assuming userIds is < 10 (top friends).
        
        let snapshot = try await db.collection("stories")
            .whereField("userId", in: Array(userIds.prefix(10)))
            .whereField("expiresAt", isGreaterThan: Timestamp(date: Date()))
            .order(by: "expiresAt", descending: true)
            .getDocuments()
        
        print("[StoriesRepo] Got \(snapshot.documents.count) documents from Firestore")
        
        let stories = snapshot.documents.compactMap { Story.fromFirestore($0) }
        print("[StoriesRepo] Parsed \(stories.count) Story objects")
        
        return stories
    }
    
    // Fetch user's own stories (simpler query - no composite index needed)
    func fetchUserStories(userId: String) async throws -> [Story] {
        print("[StoriesRepo] Fetching own stories for userId: \(userId)")
        
        let snapshot = try await db.collection("stories")
            .whereField("userId", isEqualTo: userId)
            .order(by: "createdAt", descending: true)
            .limit(to: 20)
            .getDocuments()
        
        print("[StoriesRepo] Got \(snapshot.documents.count) own story documents")
        
        // Filter expired stories client-side
        let now = Date()
        let stories = snapshot.documents.compactMap { Story.fromFirestore($0) }
            .filter { $0.expiresAt > now }
        
        print("[StoriesRepo] \(stories.count) stories are still live")
        return stories
    }
    
    // Delete a story
    func deleteStory(storyId: String) async throws {
        print("[StoriesRepo] Deleting story: \(storyId)")
        try await db.collection("stories").document(storyId).delete()
        print("[StoriesRepo] Story deleted successfully")
    }
}
