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
        print("📝 Creating registration for event: \(registration.eventId), user: \(registration.uid)")
        
        let docRef = try await db.collection("registrations").addDocument(data: registration.toFirestore())
        
        try await docRef.updateData(["id": docRef.documentID])
        
        print("✅ Registration created with ID: \(docRef.documentID)")
        
        // Add user to Event Group Chat
        Task {
            try? await addUserToEventGroupChat(eventId: registration.eventId, userId: registration.uid)
        }
        
        return docRef.documentID
    }
    
    private func addUserToEventGroupChat(eventId: String, userId: String) async throws {
        // Find or recover the event chat thread
        var snapshot = try await db.collection("chats")
            .whereField("eventId", isEqualTo: eventId)
            .whereField("type", isEqualTo: "group")
            .limit(to: 1)
            .getDocuments()

        if snapshot.documents.isEmpty {
            let eventDoc = try await db.collection("events").document(eventId).getDocument()
            let eventData = eventDoc.data() ?? [:]
            let title = eventData["title"] as? String ?? "Event Group"
            let organizerId = eventData["userId"] as? String ?? userId
            let image = (eventData["thumbnailURL"] as? String)
                ?? (eventData["imageURL"] as? String)
                ?? (eventData["eventImageURL"] as? String)
                ?? (eventData["imageName"] as? String)

            let chatRepository = ChatRepository()
            _ = try await chatRepository.createGroupChat(
                creatorId: organizerId,
                participantIds: [],
                groupName: title,
                groupImage: image,
                eventId: eventId,
                purposeTag: "Event Coordination"
            )

            snapshot = try await db.collection("chats")
                .whereField("eventId", isEqualTo: eventId)
                .whereField("type", isEqualTo: "group")
                .limit(to: 1)
                .getDocuments()
        }

        guard let chatDoc = snapshot.documents.first else {
            print("⚠️ Unable to recover or create event group chat for event \(eventId)")
            return
        }
        
        // Fetch User Name
        let userDoc = try await db.collection("users").document(userId).getDocument()
        let userName = userDoc.data()?["name"] as? String ?? "Unknown"
        
        // Update Chat
        try await db.collection("chats").document(chatDoc.documentID).updateData([
            "participants": FieldValue.arrayUnion([userId]),
            "participantNames": FieldValue.arrayUnion([userName])
        ])
        print("✅ Added user \(userId) to event group chat")
    }
    
    func fetchRegistration(registrationId: String) async throws -> RegistrationModel? {
        let document = try await db.collection("registrations").document(registrationId).getDocument()
        return RegistrationModel.fromFirestore(document)
    }
    
    func fetchUserRegistrations(userId: String) async throws -> [RegistrationModel] {
        print("🔍 Fetching registrations for user: \(userId)")
        
        // Fetch registrations from registrations collection
        let snapshot = try await db.collection("registrations")
            .whereField("uid", isEqualTo: userId)
            .getDocuments()
        
        var registrations: [RegistrationModel] = []
        
        // Fetch user details once from users collection
        let userDoc = try await db.collection("users").document(userId).getDocument()
        let userData = userDoc.data()
        
        // For each registration, enrich with user data
        for document in snapshot.documents {
            guard let baseRegistration = RegistrationModel.fromFirestore(document) else { continue }
            
            if let userData = userData {
                // Merge registration data with user data
                // Handle multiple field name variations
                let phoneNumber = userData["ContactDetails"] as? String ?? userData["phone"] as? String ?? userData["phoneNumber"] as? String
                
                let enrichedRegistration = RegistrationModel(
                    id: baseRegistration.id,
                    eventId: baseRegistration.eventId,
                    uid: baseRegistration.uid,
                    name: userData["name"] as? String ?? baseRegistration.name,
                    collegeEmailID: userData["email"] as? String ?? baseRegistration.collegeEmailID,
                    contactNumber: phoneNumber ?? baseRegistration.contactNumber,
                    course: baseRegistration.course,
                    department: baseRegistration.department,
                    faNumber: baseRegistration.faNumber,
                    facultyAdvisor: baseRegistration.facultyAdvisor,
                    personalEmailID: userData["email"] as? String ?? baseRegistration.personalEmailID,
                    registrationNo: baseRegistration.registrationNo,
                    section: baseRegistration.section,
                    specialization: baseRegistration.specialization,
                    yearOfStudy: baseRegistration.yearOfStudy,
                    qrCode: baseRegistration.qrCode,
                    timestamp: baseRegistration.timestamp,
                    status: baseRegistration.status,
                    ticketNumber: baseRegistration.ticketNumber,
                    notes: baseRegistration.notes
                )
                registrations.append(enrichedRegistration)
            } else {
                // User data not found, use registration as-is
                registrations.append(baseRegistration)
            }
        }
        
        // Sort by timestamp (newest first)
        let sorted = registrations.sorted { reg1, reg2 in
            if let date1 = reg1.timestamp, let date2 = reg2.timestamp {
                return date1 > date2
            }
            return false
        }
        
        print("✅ Found \(sorted.count) registrations")
        return sorted
    }
    
    func fetchEventRegistrations(eventId: String) async throws -> [RegistrationModel] {
        print("🔍 Fetching registrations for event: \(eventId)")
        
        let snapshot = try await db.collection("registrations")
            .whereField("eventId", isEqualTo: eventId)
            .getDocuments()
        
        var registrations: [RegistrationModel] = []
        
        // For each registration, fetch user details from users collection
        for document in snapshot.documents {
            guard let baseRegistration = RegistrationModel.fromFirestore(document) else { continue }
            
            // Fetch user details from users collection using uid
            let userDoc = try await db.collection("users").document(baseRegistration.uid).getDocument()
            
            if let userData = userDoc.data() {
                // Merge registration data with user data
                // Handle multiple field name variations
                let phoneNumber = userData["ContactDetails"] as? String ?? userData["phone"] as? String ?? userData["phoneNumber"] as? String
                
                let enrichedRegistration = RegistrationModel(
                    id: baseRegistration.id,
                    eventId: baseRegistration.eventId,
                    uid: baseRegistration.uid,
                    name: userData["name"] as? String ?? baseRegistration.name,
                    collegeEmailID: userData["email"] as? String ?? baseRegistration.collegeEmailID,
                    contactNumber: phoneNumber ?? baseRegistration.contactNumber,
                    course: baseRegistration.course,
                    department: baseRegistration.department,
                    faNumber: baseRegistration.faNumber,
                    facultyAdvisor: baseRegistration.facultyAdvisor,
                    personalEmailID: userData["email"] as? String ?? baseRegistration.personalEmailID,
                    registrationNo: baseRegistration.registrationNo,
                    section: baseRegistration.section,
                    specialization: baseRegistration.specialization,
                    yearOfStudy: baseRegistration.yearOfStudy,
                    qrCode: baseRegistration.qrCode,
                    timestamp: baseRegistration.timestamp,
                    status: baseRegistration.status,
                    ticketNumber: baseRegistration.ticketNumber,
                    notes: baseRegistration.notes
                )
                registrations.append(enrichedRegistration)
            } else {
                // User not found, use registration data as-is
                registrations.append(baseRegistration)
            }
        }
        
        // Sort by timestamp (newest first)
        let sorted = registrations.sorted { reg1, reg2 in
            if let date1 = reg1.timestamp, let date2 = reg2.timestamp {
                return date1 > date2
            }
            return false
        }
        
        print("✅ Found \(sorted.count) registrations with user details")
        return sorted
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
            .whereField("uid", isEqualTo: userId)
            .whereField("eventId", isEqualTo: eventId)
            .limit(to: 1)
            .getDocuments()
        
        return snapshot.documents.first.flatMap { RegistrationModel.fromFirestore($0) }
    }
    
    func fetchRegistrationsByStatus(eventId: String, status: String) async throws -> [RegistrationModel] {
        let snapshot = try await db.collection("registrations")
            .whereField("eventId", isEqualTo: eventId)
            .whereField("status", isEqualTo: status)
            .getDocuments()
        
        var registrations: [RegistrationModel] = []
        
        // For each registration, fetch user details
        for document in snapshot.documents {
            guard let baseRegistration = RegistrationModel.fromFirestore(document) else { continue }
            
            let userDoc = try await db.collection("users").document(baseRegistration.uid).getDocument()
            
            if let userData = userDoc.data() {
                // Handle multiple field name variations
                let phoneNumber = userData["ContactDetails"] as? String ?? userData["phone"] as? String ?? userData["phoneNumber"] as? String
                
                let enrichedRegistration = RegistrationModel(
                    id: baseRegistration.id,
                    eventId: baseRegistration.eventId,
                    uid: baseRegistration.uid,
                    name: userData["name"] as? String ?? baseRegistration.name,
                    collegeEmailID: userData["email"] as? String ?? baseRegistration.collegeEmailID,
                    contactNumber: phoneNumber ?? baseRegistration.contactNumber,
                    course: baseRegistration.course,
                    department: baseRegistration.department,
                    faNumber: baseRegistration.faNumber,
                    facultyAdvisor: baseRegistration.facultyAdvisor,
                    personalEmailID: userData["email"] as? String ?? baseRegistration.personalEmailID,
                    registrationNo: baseRegistration.registrationNo,
                    section: baseRegistration.section,
                    specialization: baseRegistration.specialization,
                    yearOfStudy: baseRegistration.yearOfStudy,
                    qrCode: baseRegistration.qrCode,
                    timestamp: baseRegistration.timestamp,
                    status: baseRegistration.status,
                    ticketNumber: baseRegistration.ticketNumber,
                    notes: baseRegistration.notes
                )
                registrations.append(enrichedRegistration)
            } else {
                registrations.append(baseRegistration)
            }
        }
        
        return registrations.sorted { reg1, reg2 in
            if let date1 = reg1.timestamp, let date2 = reg2.timestamp {
                return date1 > date2
            }
            return false
        }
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
            .addSnapshotListener { snapshot, error in
                guard let snapshot = snapshot else {
                    completion([])
                    return
                }
                
                let registrations = snapshot.documents.compactMap { RegistrationModel.fromFirestore($0) }
                
                // Sort by timestamp
                let sorted = registrations.sorted { reg1, reg2 in
                    if let date1 = reg1.timestamp, let date2 = reg2.timestamp {
                        return date1 > date2
                    }
                    return false
                }
                
                completion(sorted)
            }
    }
}
