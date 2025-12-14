//
//  RegistrationRepository.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import Foundation
import FirebaseFirestore
import Combine

class RegistrationRepository: ObservableObject {
    
    private let db = Firestore.firestore()
    
    @Published var registrations: [RegistrationModel] = []
    
    // MARK: - Registration CRUD Operations
    
    func createRegistration(_ registration: RegistrationModel) async throws -> String {
        let docRef = try await db.collection("registrations").addDocument(data: registration.toFirestore())
        
        try await docRef.updateData(["id": docRef.documentID])
        
        return docRef.documentID
    }
    
    func fetchRegistration(registrationId: String) async throws -> RegistrationModel? {
        let document = try await db.collection("registrations").document(registrationId).getDocument()
        return RegistrationModel.fromFirestore(document)
    }
    
    func fetchUserRegistrations(userId: String) async throws -> [RegistrationModel] {
        let snapshot = try await db.collection("registrations")
            .whereField("userId", isEqualTo: userId)
            .order(by: "registeredAt", descending: true)
            .getDocuments()
        
        return snapshot.documents.compactMap { RegistrationModel.fromFirestore($0) }
    }
    
    func fetchEventRegistrations(eventId: String) async throws -> [RegistrationModel] {
        let snapshot = try await db.collection("registrations")
            .whereField("eventId", isEqualTo: eventId)
            .order(by: "registeredAt", descending: true)
            .getDocuments()
        
        return snapshot.documents.compactMap { RegistrationModel.fromFirestore($0) }
    }
    
    func updateRegistration(_ registration: RegistrationModel) async throws {
        try await db.collection("registrations").document(registration.id).updateData(registration.toFirestore())
    }
    
    func deleteRegistration(registrationId: String) async throws {
        try await db.collection("registrations").document(registrationId).delete()
    }
    
    // MARK: - Registration Status
    
    func updateRegistrationStatus(registrationId: String, status: String) async throws {
        try await db.collection("registrations").document(registrationId).updateData([
            "status": status
        ])
    }
    
    func approveRegistration(registrationId: String) async throws {
        try await updateRegistrationStatus(registrationId: registrationId, status: "confirmed")
    }
    
    func rejectRegistration(registrationId: String) async throws {
        try await updateRegistrationStatus(registrationId: registrationId, status: "cancelled")
    }
    
    func cancelRegistration(registrationId: String, eventId: String) async throws {
        try await updateRegistrationStatus(registrationId: registrationId, status: "cancelled")
        try await decrementEventAttendance(eventId: eventId)
    }
    
    func checkInRegistration(registrationId: String) async throws {
        try await db.collection("registrations").document(registrationId).updateData([
            "hasCheckedIn": true,
            "checkInTime": FieldValue.serverTimestamp()
        ])
    }
    
    // MARK: - Registration Queries
    
    func checkUserRegistration(userId: String, eventId: String) async throws -> RegistrationModel? {
        let snapshot = try await db.collection("registrations")
            .whereField("userId", isEqualTo: userId)
            .whereField("eventId", isEqualTo: eventId)
            .limit(to: 1)
            .getDocuments()
        
        return snapshot.documents.first.flatMap { RegistrationModel.fromFirestore($0) }
    }
    
    func fetchRegistrationsByStatus(eventId: String, status: String) async throws -> [RegistrationModel] {
        let snapshot = try await db.collection("registrations")
            .whereField("eventId", isEqualTo: eventId)
            .whereField("status", isEqualTo: status)
            .order(by: "registeredAt", descending: true)
            .getDocuments()
        
        return snapshot.documents.compactMap { RegistrationModel.fromFirestore($0) }
    }
    
    func fetchCheckedInRegistrations(eventId: String) async throws -> [RegistrationModel] {
        let snapshot = try await db.collection("registrations")
            .whereField("eventId", isEqualTo: eventId)
            .whereField("hasCheckedIn", isEqualTo: true)
            .getDocuments()
        
        return snapshot.documents.compactMap { RegistrationModel.fromFirestore($0) }
    }
    
    func getRegistrationCount(eventId: String) async throws -> Int {
        let snapshot = try await db.collection("registrations")
            .whereField("eventId", isEqualTo: eventId)
            .getDocuments()
        
        return snapshot.documents.count
    }
    
    func getApprovedRegistrationCount(eventId: String) async throws -> Int {
        let snapshot = try await db.collection("registrations")
            .whereField("eventId", isEqualTo: eventId)
            .whereField("status", isEqualTo: "confirmed")
            .getDocuments()
        
        return snapshot.documents.count
    }
    
    // MARK: - Event Attendance Management
    
    func incrementEventAttendance(eventId: String) async throws {
        try await db.collection("events").document(eventId).updateData([
            "attendance": FieldValue.increment(Int64(1))
        ])
    }
    
    func decrementEventAttendance(eventId: String) async throws {
        try await db.collection("events").document(eventId).updateData([
            "attendance": FieldValue.increment(Int64(-1))
        ])
    }
    
    // MARK: - Real-time Listeners
    
    func observeEventRegistrations(eventId: String, completion: @escaping ([RegistrationModel]) -> Void) -> ListenerRegistration {
        return db.collection("registrations")
            .whereField("eventId", isEqualTo: eventId)
            .order(by: "registeredAt", descending: true)
            .addSnapshotListener { snapshot, error in
                guard let snapshot = snapshot else {
                    completion([])
                    return
                }
                
                let registrations = snapshot.documents.compactMap { RegistrationModel.fromFirestore($0) }
                completion(registrations)
            }
    }
}
