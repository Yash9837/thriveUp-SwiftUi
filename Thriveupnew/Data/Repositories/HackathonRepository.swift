//
//  HackathonRepository.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import Foundation
import FirebaseFirestore
import FirebaseStorage
import Combine

class HackathonRepository: ObservableObject {
    
    private let db = Firestore.firestore()
    private let storage = Storage.storage()
    
    @Published var hackathons: [HackathonModel] = []
    @Published var teams: [HackathonTeamModel] = []
    
    // MARK: - Hackathon CRUD Operations
    
    func createHackathon(_ hackathon: HackathonModel) async throws -> String {
        let docRef = try await db.collection("hackathons").addDocument(data: hackathon.toFirestore())
        
        try await docRef.updateData(["hackathonId": docRef.documentID])
        
        return docRef.documentID
    }
    
    func fetchHackathon(hackathonId: String) async throws -> HackathonModel? {
        let document = try await db.collection("hackathons").document(hackathonId).getDocument()
        return HackathonModel.fromFirestore(document)
    }
    
    func fetchAllHackathons(limit: Int = 50) async throws -> [HackathonModel] {
        let snapshot = try await db.collection("hackathons")
            .order(by: "createdAt", descending: true)
            .limit(to: limit)
            .getDocuments()
        
        return snapshot.documents.compactMap { HackathonModel.fromFirestore($0) }
    }
    
    func fetchUpcomingHackathons() async throws -> [HackathonModel] {
        let now = Timestamp(date: Date())
        
        let snapshot = try await db.collection("hackathons")
            .whereField("startDate", isGreaterThan: now)
            .order(by: "startDate", descending: false)
            .getDocuments()
        
        return snapshot.documents.compactMap { HackathonModel.fromFirestore($0) }
    }
    
    func fetchActiveHackathons() async throws -> [HackathonModel] {
        let now = Timestamp(date: Date())
        
        let snapshot = try await db.collection("hackathons")
            .whereField("startDate", isLessThanOrEqualTo: now)
            .whereField("endDate", isGreaterThanOrEqualTo: now)
            .getDocuments()
        
        return snapshot.documents.compactMap { HackathonModel.fromFirestore($0) }
    }
    
    func updateHackathon(_ hackathon: HackathonModel) async throws {
        try await db.collection("hackathons").document(hackathon.id).updateData(hackathon.toFirestore())
    }
    
    func deleteHackathon(hackathonId: String) async throws {
        try await db.collection("hackathons").document(hackathonId).delete()
    }
    
    // MARK: - Team Operations
    
    func createTeam(_ team: HackathonTeamModel, hackathonId: String) async throws -> String {
        let docRef = try await db.collection("hackathons").document(hackathonId)
            .collection("teams").addDocument(data: team.toFirestore())
        
        try await docRef.updateData(["teamId": docRef.documentID])
        
        return docRef.documentID
    }
    
    func fetchTeam(hackathonId: String, teamId: String) async throws -> HackathonTeamModel? {
        let document = try await db.collection("hackathons").document(hackathonId)
            .collection("teams").document(teamId).getDocument()
        
        return HackathonTeamModel.fromFirestore(document)
    }
    
    func fetchTeams(hackathonId: String) async throws -> [HackathonTeamModel] {
        let snapshot = try await db.collection("hackathons").document(hackathonId)
            .collection("teams").getDocuments()
        
        return snapshot.documents.compactMap { HackathonTeamModel.fromFirestore($0) }
    }
    
    func fetchUserTeam(hackathonId: String, userId: String) async throws -> HackathonTeamModel? {
        let snapshot = try await db.collection("hackathons").document(hackathonId)
            .collection("teams")
            .whereField("members", arrayContains: userId)
            .getDocuments()
        
        return snapshot.documents.first.flatMap { HackathonTeamModel.fromFirestore($0) }
    }
    
    func updateTeam(_ team: HackathonTeamModel, hackathonId: String) async throws {
        try await db.collection("hackathons").document(hackathonId)
            .collection("teams").document(team.id).updateData(team.toFirestore())
    }
    
    func deleteTeam(hackathonId: String, teamId: String) async throws {
        try await db.collection("hackathons").document(hackathonId)
            .collection("teams").document(teamId).delete()
    }
    
    // MARK: - Team Member Management
    
    func addTeamMember(hackathonId: String, teamId: String, userId: String) async throws {
        try await db.collection("hackathons").document(hackathonId)
            .collection("teams").document(teamId).updateData([
                "members": FieldValue.arrayUnion([userId])
            ])
    }
    
    func removeTeamMember(hackathonId: String, teamId: String, userId: String) async throws {
        try await db.collection("hackathons").document(hackathonId)
            .collection("teams").document(teamId).updateData([
                "members": FieldValue.arrayRemove([userId])
            ])
    }
    
    // MARK: - Submission Management
    
    func submitProject(hackathonId: String, teamId: String, projectURL: String, description: String) async throws {
        try await db.collection("hackathons").document(hackathonId)
            .collection("teams").document(teamId).updateData([
                "submission": [
                    "projectURL": projectURL,
                    "description": description,
                    "submittedAt": FieldValue.serverTimestamp()
                ]
            ])
    }
    
    func updateSubmission(hackathonId: String, teamId: String, projectURL: String, description: String) async throws {
        try await db.collection("hackathons").document(hackathonId)
            .collection("teams").document(teamId).updateData([
                "submission": [
                    "projectURL": projectURL,
                    "description": description,
                    "updatedAt": FieldValue.serverTimestamp()
                ]
            ])
    }
    
    // MARK: - Registration
    
    func registerForHackathon(hackathonId: String, userId: String) async throws {
        try await db.collection("hackathons").document(hackathonId).updateData([
            "registeredUsers": FieldValue.arrayUnion([userId])
        ])
    }
    
    func unregisterFromHackathon(hackathonId: String, userId: String) async throws {
        try await db.collection("hackathons").document(hackathonId).updateData([
            "registeredUsers": FieldValue.arrayRemove([userId])
        ])
    }
    
    // MARK: - Image Upload
    
    func uploadHackathonImage(hackathonId: String, imageData: Data) async throws -> String {
        let storageRef = storage.reference().child("hackathon_images/\(hackathonId).jpg")
        
        let metadata = StorageMetadata()
        metadata.contentType = "image/jpeg"
        
        _ = try await storageRef.putDataAsync(imageData, metadata: metadata)
        let downloadURL = try await storageRef.downloadURL()
        
        try await db.collection("hackathons").document(hackathonId).updateData([
            "imageURL": downloadURL.absoluteString
        ])
        
        return downloadURL.absoluteString
    }
    
    // MARK: - Real-time Listeners
    
    func observeHackathon(hackathonId: String, completion: @escaping (HackathonModel?) -> Void) -> ListenerRegistration {
        return db.collection("hackathons").document(hackathonId)
            .addSnapshotListener { snapshot, error in
                guard let snapshot = snapshot else {
                    completion(nil)
                    return
                }
                completion(HackathonModel.fromFirestore(snapshot))
            }
    }
    
    func observeTeams(hackathonId: String, completion: @escaping ([HackathonTeamModel]) -> Void) -> ListenerRegistration {
        return db.collection("hackathons").document(hackathonId)
            .collection("teams")
            .addSnapshotListener { snapshot, error in
                guard let snapshot = snapshot else {
                    completion([])
                    return
                }
                
                let teams = snapshot.documents.compactMap { HackathonTeamModel.fromFirestore($0) }
                completion(teams)
            }
    }
}
