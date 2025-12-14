//
//  EventGroupRepository.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import Foundation
import FirebaseFirestore
import Combine

class EventGroupRepository: ObservableObject {
    
    private let db = Firestore.firestore()
    
    @Published var eventGroups: [EventGroupModel] = []
    
    // MARK: - Event Group CRUD Operations
    
    func createEventGroup(_ group: EventGroupModel) async throws -> String {
        try await db.collection("eventGroups").document(group.eventId).setData(group.toFirestore())
        return group.eventId
    }
    
    func fetchEventGroup(eventId: String) async throws -> EventGroupModel? {
        let document = try await db.collection("eventGroups").document(eventId).getDocument()
        return EventGroupModel.fromFirestore(document)
    }
    
    func fetchUserEventGroups(userId: String) async throws -> [EventGroupModel] {
        let snapshot = try await db.collection("eventGroups")
            .whereField("members", arrayContains: userId)
            .order(by: "createdAt", descending: true)
            .getDocuments()
        
        return snapshot.documents.compactMap { EventGroupModel.fromFirestore($0) }
    }
    
    func updateEventGroup(_ group: EventGroupModel) async throws {
        try await db.collection("eventGroups").document(group.eventId).updateData(group.toFirestore())
    }
    
    func deleteEventGroup(eventId: String) async throws {
        // Delete all members
        let membersSnapshot = try await db.collection("eventGroups").document(eventId)
            .collection("members").getDocuments()
        
        let batch = db.batch()
        membersSnapshot.documents.forEach { batch.deleteDocument($0.reference) }
        try await batch.commit()
        
        // Delete the group
        try await db.collection("eventGroups").document(eventId).delete()
    }
    
    // MARK: - Member Management
    
    func addMember(eventId: String, userId: String, userName: String, userImageURL: String?) async throws {
        let memberData: [String: Any] = [
            "userId": userId,
            "userName": userName,
            "userImageURL": userImageURL as Any,
            "joinedAt": FieldValue.serverTimestamp()
        ]
        
        try await db.collection("eventGroups").document(eventId)
            .collection("members").document(userId).setData(memberData)
        
        // Update members array in parent document
        try await db.collection("eventGroups").document(eventId).updateData([
            "members": FieldValue.arrayUnion([userId])
        ])
    }
    
    func removeMember(eventId: String, userId: String) async throws {
        try await db.collection("eventGroups").document(eventId)
            .collection("members").document(userId).delete()
        
        try await db.collection("eventGroups").document(eventId).updateData([
            "members": FieldValue.arrayRemove([userId])
        ])
    }
    
    func fetchMembers(eventId: String, currentUserId: String) async throws -> [GroupMemberModel] {
        let snapshot = try await db.collection("eventGroups").document(eventId)
            .collection("members").getDocuments()
        
        return snapshot.documents.compactMap { GroupMemberModel.fromFirestore($0, currentUserId: currentUserId) }
    }
    
    func updateMemberRole(eventId: String, userId: String, role: String) async throws {
        try await db.collection("eventGroups").document(eventId)
            .collection("members").document(userId).updateData([
                "role": role
            ])
    }
    
    // MARK: - Chat Settings
    
    func updateChatSettings(eventId: String, chatEnabled: Bool, memberCanInvite: Bool) async throws {
        try await db.collection("eventGroups").document(eventId).updateData([
            "settings.chatEnabled": chatEnabled,
            "settings.memberCanInvite": memberCanInvite
        ])
    }
    
    // MARK: - Real-time Listeners
    
    func observeEventGroup(eventId: String, completion: @escaping (EventGroupModel?) -> Void) -> ListenerRegistration {
        return db.collection("eventGroups").document(eventId)
            .addSnapshotListener { snapshot, error in
                guard let snapshot = snapshot else {
                    completion(nil)
                    return
                }
                completion(EventGroupModel.fromFirestore(snapshot))
            }
    }
    
    func observeMembers(eventId: String, currentUserId: String, completion: @escaping ([GroupMemberModel]) -> Void) -> ListenerRegistration {
        return db.collection("eventGroups").document(eventId)
            .collection("members")
            .addSnapshotListener { snapshot, error in
                guard let snapshot = snapshot else {
                    completion([])
                    return
                }
                
                let members = snapshot.documents.compactMap { GroupMemberModel.fromFirestore($0, currentUserId: currentUserId) }
                completion(members)
            }
    }
}
