//
//  EventRepository.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import Foundation
import FirebaseFirestore
import FirebaseStorage
import Combine

class EventRepository: ObservableObject {
    
    private let db = Firestore.firestore()
    private let storage = Storage.storage()
    
    @Published var events: [EventModel] = []
    
    // MARK: - Event CRUD Operations
    
    func createEvent(_ event: EventModel) async throws -> String {
        let docRef = try await db.collection("events").addDocument(data: event.toFirestore())
        
        // Update the event document with its own ID
        try await docRef.updateData(["eventId": docRef.documentID])
        
        return docRef.documentID
    }
    
    func fetchEvent(eventId: String) async throws -> EventModel? {
        let document = try await db.collection("events").document(eventId).getDocument()
        return EventModel.fromFirestore(document)
    }
    
    func updateEvent(_ event: EventModel) async throws {
        try await db.collection("events").document(event.eventId).updateData(event.toFirestore())
    }
    
    func deleteEvent(eventId: String) async throws {
        try await db.collection("events").document(eventId).delete()
    }
    
    // MARK: - Event Discovery & Filtering
    
    func fetchAllEvents(limit: Int = 50) async throws -> [EventModel] {
        let snapshot = try await db.collection("events")
            .order(by: "timestamp", descending: true)
            .limit(to: limit)
            .getDocuments()
        
        return snapshot.documents.compactMap { EventModel.fromFirestore($0) }
    }
    
    func fetchEventsByCategory(category: String, limit: Int = 50) async throws -> [EventModel] {
        print("🔍 Fetching events for category: \(category)")
        let snapshot = try await db.collection("events")
            .whereField("category", isEqualTo: category)
            .limit(to: limit)
            .getDocuments()
        
        print("📦 Found \(snapshot.documents.count) documents")
        let events = snapshot.documents.compactMap { EventModel.fromFirestore($0) }
        print("✅ Parsed \(events.count) events")
        return events
    }
    
    func fetchEventsByOrganizer(userId: String) async throws -> [EventModel] {
        print("🔍 Fetching events for organizer: \(userId)")
        
        // Query using userId field to match with user's uid
        let snapshot = try await db.collection("events")
            .whereField("userId", isEqualTo: userId)
            .getDocuments()
        
        let events = snapshot.documents.compactMap { EventModel.fromFirestore($0) }
        
        // Sort by createdAt if available, otherwise by date string
        let sortedEvents = events.sorted { event1, event2 in
            if let date1 = event1.createdAt, let date2 = event2.createdAt {
                return date1 > date2
            }
            return event1.date > event2.date
        }
        
        print("✅ Found \(sortedEvents.count) events for organizer")
        return sortedEvents
    }
    
    func fetchEventsByStatus(status: String, limit: Int = 50) async throws -> [EventModel] {
        let snapshot = try await db.collection("events")
            .whereField("status", isEqualTo: status)
            .order(by: "timestamp", descending: true)
            .limit(to: limit)
            .getDocuments()
        
        return snapshot.documents.compactMap { EventModel.fromFirestore($0) }
    }
    
    func fetchUpcomingEvents(limit: Int = 50) async throws -> [EventModel] {
        print("🔍 Fetching upcoming events")
        // Just fetch all events - no status or eventDate filters since those fields don't exist
        let snapshot = try await db.collection("events")
            .limit(to: limit)
            .getDocuments()
        
        print("📦 Found \(snapshot.documents.count) documents")
        let events = snapshot.documents.compactMap { EventModel.fromFirestore($0) }
        print("✅ Parsed \(events.count) events")
        return events
    }
    
    func fetchPastEvents(userId: String, limit: Int = 50) async throws -> [EventModel] {
        let now = Timestamp(date: Date())
        
        let snapshot = try await db.collection("events")
            .whereField("userId", isEqualTo: userId)
            .whereField("eventDate", isLessThan: now)
            .order(by: "eventDate", descending: true)
            .limit(to: limit)
            .getDocuments()
        
        return snapshot.documents.compactMap { EventModel.fromFirestore($0) }
    }
    
    // MARK: - Event Images & Media
    
    func uploadEventThumbnail(eventId: String, imageData: Data) async throws -> String {
        let storageRef = storage.reference().child("event_thumbnails/\(eventId).jpg")
        
        let metadata = StorageMetadata()
        metadata.contentType = "image/jpeg"
        
        _ = try await storageRef.putDataAsync(imageData, metadata: metadata)
        let downloadURL = try await storageRef.downloadURL()
        
        try await db.collection("events").document(eventId).updateData([
            "thumbnailURL": downloadURL.absoluteString
        ])
        
        return downloadURL.absoluteString
    }
    
    func uploadEventPhotos(eventId: String, photos: [Data]) async throws -> [String] {
        var photoURLs: [String] = []
        
        for (index, photoData) in photos.enumerated() {
            let storageRef = storage.reference().child("event_photos/\(eventId)/photo_\(index).jpg")
            
            let metadata = StorageMetadata()
            metadata.contentType = "image/jpeg"
            
            _ = try await storageRef.putDataAsync(photoData, metadata: metadata)
            let downloadURL = try await storageRef.downloadURL()
            photoURLs.append(downloadURL.absoluteString)
        }
        
        try await db.collection("events").document(eventId).updateData([
            "photos": FieldValue.arrayUnion(photoURLs)
        ])
        
        return photoURLs
    }
    
    // MARK: - Event Status Management
    
    func updateEventStatus(eventId: String, status: String) async throws {
        try await db.collection("events").document(eventId).updateData([
            "status": status,
            "lastUpdated": FieldValue.serverTimestamp()
        ])
    }
    
    func approveEvent(eventId: String) async throws {
        try await updateEventStatus(eventId: eventId, status: "accepted")
    }
    
    func rejectEvent(eventId: String) async throws {
        try await updateEventStatus(eventId: eventId, status: "rejected")
    }
    
    // MARK: - Event Search
    
    func searchEvents(query: String, limit: Int = 20) async throws -> [EventModel] {
        let snapshot = try await db.collection("events")
            .whereField("title", isGreaterThanOrEqualTo: query)
            .whereField("title", isLessThanOrEqualTo: query + "\u{f8ff}")
            .whereField("status", isEqualTo: "accepted")
            .limit(to: limit)
            .getDocuments()
        
        return snapshot.documents.compactMap { EventModel.fromFirestore($0) }
    }
    
    func fetchEventsByTags(tags: [String], limit: Int = 50) async throws -> [EventModel] {
        guard let firstTag = tags.first else { return [] }
        
        let snapshot = try await db.collection("events")
            .whereField("tags", arrayContains: firstTag)
            .whereField("status", isEqualTo: "accepted")
            .limit(to: limit)
            .getDocuments()
        
        let events = snapshot.documents.compactMap { EventModel.fromFirestore($0) }
        
        // Filter locally for multiple tags
        if tags.count > 1 {
            return events.filter { event in
                return tags.allSatisfy { event.tags.contains($0) }
            }
        }
        
        return events
    }
    
    // MARK: - Real-time Listeners
    
    func observeEventChanges(eventId: String, completion: @escaping (EventModel?) -> Void) -> ListenerRegistration {
        return db.collection("events").document(eventId).addSnapshotListener { snapshot, error in
            guard let snapshot = snapshot else {
                completion(nil)
                return
            }
            completion(EventModel.fromFirestore(snapshot))
        }
    }
}
