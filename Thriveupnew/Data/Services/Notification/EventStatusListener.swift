//
//  EventStatusListener.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import Foundation
import FirebaseFirestore
import FirebaseAuth

class EventStatusListener {
    
    private let db = Firestore.firestore()
    private var listeners: [String: ListenerRegistration] = [:]
    
    // MARK: - Public Methods
    
    func startListening() {
        setupListenerForAllEvents()
    }
    
    func stopListening() {
        listeners.values.forEach { $0.remove() }
        listeners.removeAll()
    }
    
    // MARK: - Private Methods
    
    private func setupListenerForAllEvents() {
        let listener = db.collection("events")
            .whereField("status", isEqualTo: "accepted")
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self = self, let snapshot = snapshot else {
                    print("Error listening for event status changes: \(error?.localizedDescription ?? "Unknown error")")
                    return
                }
                
                for change in snapshot.documentChanges {
                    if change.type == .modified || change.type == .added {
                        let eventData = change.document.data()
                        
                        let eventId = (eventData["eventId"] as? String) ?? change.document.documentID
                        if let status = eventData["status"] as? String,
                           let organizerId = eventData["userId"] as? String,
                           status == "accepted" {
                            
                            Task {
                                await self.handleAcceptedEvent(eventId: eventId, organizerId: organizerId)
                            }
                        }
                    }
                }
            }
        
        listeners["all_events"] = listener
    }
    
    private func handleAcceptedEvent(eventId: String, organizerId: String) async {
        do {
            let document = try await db.collection("eventGroups").document(eventId).getDocument()
            
            if document.exists {
                print("Group already exists for event: \(eventId)")
                return
            }
            
            let success = await createEventGroupInternal(for: eventId, organizerId: organizerId)
            if success {
                print("Created group for accepted event: \(eventId)")
                await ensureEventChatExists(eventId: eventId, organizerId: organizerId)
                await addRegistrantsToGroup(eventId: eventId)
            } else {
                print("Failed to create group for event: \(eventId)")
            }
            
        } catch {
            print("Error checking for existing group: \(error.localizedDescription)")
        }
    }
    
    private func createEventGroupInternal(for eventId: String, organizerId: String) async -> Bool {
        do {
            let snapshot = try await db.collection("events").document(eventId).getDocument()
            
            guard let data = snapshot.data(),
                  let eventName = data["title"] as? String else {
                print("Invalid event data")
                return false
            }
            
            let groupData: [String: Any] = [
                "eventId": eventId,
                "name": eventName,
                "createdAt": Timestamp(date: Date()),
                "organizerId": organizerId,
                "settings": [
                    "chatEnabled": true,
                    "memberCanInvite": false
                ],
                "imageURL": (data["thumbnailURL"] as? String)
                    ?? (data["imageURL"] as? String)
                    ?? (data["eventImageURL"] as? String)
                    ?? (data["imageName"] as? String)
                    ?? ""
            ]
            
            try await db.collection("eventGroups").document(eventId).setData(groupData)
            
            guard let userData = await fetchUserDetails(userId: organizerId) else {
                print("Failed to fetch organizer details")
                return false
            }
            
            let memberData: [String: Any] = [
                "role": "organizer",
                "joinedAt": Timestamp(date: Date()),
                "canChat": true,
                "name": userData["name"] as? String ?? "Organizer",
                "profileImageURL": userData["profileImageURL"] as? String ?? ""
            ]
            
            try await db.collection("eventGroups").document(eventId)
                .collection("members").document(organizerId)
                .setData(memberData)
            
            print("Successfully created event group and added organizer")
            return true
            
        } catch {
            print("Error creating event group: \(error.localizedDescription)")
            return false
        }
    }
    
    private func addRegistrantsToGroup(eventId: String) async {
        do {
            let snapshot = try await db.collection("registrations")
                .whereField("eventId", isEqualTo: eventId)
                .getDocuments()
            
            print("Found \(snapshot.documents.count) registrations for event: \(eventId)")
            
            for document in snapshot.documents {
                if let userId = document.data()["uid"] as? String {
                    await addUserToGroup(eventId: eventId, userId: userId)
                }
            }
            
        } catch {
            print("Error fetching registrations: \(error.localizedDescription)")
        }
    }
    
    private func addUserToGroup(eventId: String, userId: String) async {
        guard let userData = await fetchUserDetails(userId: userId) else {
            print("Failed to fetch user data for user: \(userId)")
            return
        }
        
        let memberData: [String: Any] = [
            "role": "member",
            "joinedAt": Timestamp(date: Date()),
            "canChat": true,
            "name": userData["name"] as? String ?? "User",
            "profileImageURL": userData["profileImageURL"] as? String ?? ""
        ]
        
        do {
            try await db.collection("eventGroups").document(eventId)
                .collection("members").document(userId)
                .setData(memberData)
            
            // Keep chat participants in sync
            let userName = userData["name"] as? String ?? "User"
            let chatSnapshot = try await db.collection("chats")
                .whereField("eventId", isEqualTo: eventId)
                .whereField("type", isEqualTo: "group")
                .limit(to: 1)
                .getDocuments()
            if let chatDoc = chatSnapshot.documents.first {
                try await db.collection("chats").document(chatDoc.documentID).updateData([
                    "participants": FieldValue.arrayUnion([userId]),
                    "participantNames": FieldValue.arrayUnion([userName])
                ])
            }
            
            print("Successfully added user \(userId) to event group \(eventId)")
        } catch {
            print("Error adding user to event group: \(error.localizedDescription)")
        }
    }
    
    private func ensureEventChatExists(eventId: String, organizerId: String) async {
        do {
            let existing = try await db.collection("chats")
                .whereField("eventId", isEqualTo: eventId)
                .whereField("type", isEqualTo: "group")
                .limit(to: 1)
                .getDocuments()
            if !existing.documents.isEmpty { return }
            
            let eventDoc = try await db.collection("events").document(eventId).getDocument()
            let title = eventDoc.data()?["title"] as? String ?? "Event Group"
            let image = (eventDoc.data()?["thumbnailURL"] as? String)
                ?? (eventDoc.data()?["imageURL"] as? String)
                ?? (eventDoc.data()?["eventImageURL"] as? String)
                ?? (eventDoc.data()?["imageName"] as? String)
            
            let repo = ChatRepository()
            _ = try await repo.createGroupChat(
                creatorId: organizerId,
                participantIds: [],
                groupName: title,
                groupImage: image,
                eventId: eventId,
                purposeTag: "Event Coordination"
            )
        } catch {
            print("Failed ensuring event chat exists for \(eventId): \(error.localizedDescription)")
        }
    }
    
    private func fetchUserDetails(userId: String) async -> [String: Any]? {
        do {
            let snapshot = try await db.collection("users").document(userId).getDocument()
            return snapshot.data()
        } catch {
            print("Error fetching user details: \(error.localizedDescription)")
            return nil
        }
    }
}
