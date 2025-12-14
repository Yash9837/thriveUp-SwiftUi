//
//  UserGroupRepository.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import Foundation
import FirebaseFirestore
import Combine

class UserGroupRepository: ObservableObject {
    
    private let db = Firestore.firestore()
    
    @Published var userGroups: [UserGroupModel] = []
    
    // MARK: - User Group CRUD Operations
    
    func createUserGroup(_ group: UserGroupModel) async throws -> String {
        let docRef = try await db.collection("userGroups").addDocument(data: group.toFirestore())
        
        try await docRef.updateData(["groupId": docRef.documentID])
        
        return docRef.documentID
    }
    
    func fetchUserGroup(groupId: String) async throws -> UserGroupModel? {
        let document = try await db.collection("userGroups").document(groupId).getDocument()
        return UserGroupModel.fromFirestore(document)
    }
    
    func fetchUserGroups(userId: String) async throws -> [UserGroupModel] {
        let snapshot = try await db.collection("userGroups")
            .whereField("members", arrayContains: userId)
            .order(by: "createdAt", descending: true)
            .getDocuments()
        
        return snapshot.documents.compactMap { UserGroupModel.fromFirestore($0) }
    }
    
    func fetchGroupsByCategory(category: String, limit: Int = 20) async throws -> [UserGroupModel] {
        let snapshot = try await db.collection("userGroups")
            .whereField("category", isEqualTo: category)
            .whereField("isPublic", isEqualTo: true)
            .order(by: "createdAt", descending: true)
            .limit(to: limit)
            .getDocuments()
        
        return snapshot.documents.compactMap { UserGroupModel.fromFirestore($0) }
    }
    
    func updateUserGroup(_ group: UserGroupModel) async throws {
        try await db.collection("userGroups").document(group.id).updateData(group.toFirestore())
    }
    
    func deleteUserGroup(groupId: String) async throws {
        // Delete all members
        let membersSnapshot = try await db.collection("userGroups").document(groupId)
            .collection("members").getDocuments()
        
        let batch = db.batch()
        membersSnapshot.documents.forEach { batch.deleteDocument($0.reference) }
        try await batch.commit()
        
        // Delete the group
        try await db.collection("userGroups").document(groupId).delete()
    }
    
    // MARK: - Member Management
    
    func addMember(groupId: String, userId: String, userName: String, userImageURL: String?) async throws {
        let memberData: [String: Any] = [
            "userId": userId,
            "userName": userName,
            "userImageURL": userImageURL as Any,
            "joinedAt": FieldValue.serverTimestamp()
        ]
        
        try await db.collection("userGroups").document(groupId)
            .collection("members").document(userId).setData(memberData)
        
        try await db.collection("userGroups").document(groupId).updateData([
            "members": FieldValue.arrayUnion([userId]),
            "memberCount": FieldValue.increment(Int64(1))
        ])
    }
    
    func removeMember(groupId: String, userId: String) async throws {
        try await db.collection("userGroups").document(groupId)
            .collection("members").document(userId).delete()
        
        try await db.collection("userGroups").document(groupId).updateData([
            "members": FieldValue.arrayRemove([userId]),
            "memberCount": FieldValue.increment(Int64(-1))
        ])
    }
    
    func fetchMembers(groupId: String, currentUserId: String) async throws -> [GroupMemberModel] {
        let snapshot = try await db.collection("userGroups").document(groupId)
            .collection("members").getDocuments()
        
        return snapshot.documents.compactMap { GroupMemberModel.fromFirestore($0, currentUserId: currentUserId) }
    }
    
    func updateMemberRole(groupId: String, userId: String, role: String) async throws {
        try await db.collection("userGroups").document(groupId)
            .collection("members").document(userId).updateData([
                "role": role
            ])
    }
    
    // MARK: - Join Requests
    
    func requestToJoin(groupId: String, userId: String) async throws {
        try await db.collection("userGroups").document(groupId)
            .collection("joinRequests").document(userId).setData([
                "userId": userId,
                "requestedAt": FieldValue.serverTimestamp(),
                "status": "pending"
            ])
    }
    
    func approveJoinRequest(groupId: String, userId: String, userDetails: [String: Any]) async throws {
        // Add user as member
        try await addMember(
            groupId: groupId,
            userId: userId,
            userName: userDetails["name"] as? String ?? "Unknown",
            userImageURL: userDetails["profileImageURL"] as? String
        )
        
        // Remove join request
        try await db.collection("userGroups").document(groupId)
            .collection("joinRequests").document(userId).delete()
    }
    
    func rejectJoinRequest(groupId: String, userId: String) async throws {
        try await db.collection("userGroups").document(groupId)
            .collection("joinRequests").document(userId).delete()
    }
    
    func fetchJoinRequests(groupId: String) async throws -> [[String: Any]] {
        let snapshot = try await db.collection("userGroups").document(groupId)
            .collection("joinRequests")
            .whereField("status", isEqualTo: "pending")
            .getDocuments()
        
        return snapshot.documents.map { $0.data() }
    }
    
    // MARK: - Search
    
    func searchGroups(query: String, limit: Int = 20) async throws -> [UserGroupModel] {
        let snapshot = try await db.collection("userGroups")
            .whereField("name", isGreaterThanOrEqualTo: query)
            .whereField("name", isLessThanOrEqualTo: query + "\u{f8ff}")
            .whereField("isPublic", isEqualTo: true)
            .limit(to: limit)
            .getDocuments()
        
        return snapshot.documents.compactMap { UserGroupModel.fromFirestore($0) }
    }
    
    // MARK: - Real-time Listeners
    
    func observeUserGroup(groupId: String, completion: @escaping (UserGroupModel?) -> Void) -> ListenerRegistration {
        return db.collection("userGroups").document(groupId)
            .addSnapshotListener { snapshot, error in
                guard let snapshot = snapshot else {
                    completion(nil)
                    return
                }
                completion(UserGroupModel.fromFirestore(snapshot))
            }
    }
}
