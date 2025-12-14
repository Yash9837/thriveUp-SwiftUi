//
//  RegistrationModel.swift
//  ThriveUp
//
//  Created on 12/13/25.
//

import Foundation
import FirebaseFirestore

struct RegistrationModel: Codable, Identifiable, Equatable {
    let id: String
    let eventId: String
    let userId: String
    let userName: String
    let userEmail: String
    let status: String // "pending", "confirmed", "cancelled"
    let registeredAt: Date
    var ticketNumber: String?
    var notes: String?
    
    init(id: String = UUID().uuidString,
         eventId: String,
         userId: String,
         userName: String,
         userEmail: String,
         status: String = "confirmed",
         registeredAt: Date = Date(),
         ticketNumber: String? = nil,
         notes: String? = nil) {
        self.id = id
        self.eventId = eventId
        self.userId = userId
        self.userName = userName
        self.userEmail = userEmail
        self.status = status
        self.registeredAt = registeredAt
        self.ticketNumber = ticketNumber
        self.notes = notes
    }
    
    // MARK: - Firestore Conversion
    
    func toFirestore() -> [String: Any] {
        var data: [String: Any] = [
            "id": id,
            "eventId": eventId,
            "userId": userId,
            "userName": userName,
            "userEmail": userEmail,
            "status": status,
            "registeredAt": Timestamp(date: registeredAt)
        ]
        
        if let ticketNumber = ticketNumber {
            data["ticketNumber"] = ticketNumber
        }
        if let notes = notes {
            data["notes"] = notes
        }
        
        return data
    }
    
    static func fromFirestore(_ document: DocumentSnapshot) -> RegistrationModel? {
        guard let data = document.data() else { return nil }
        
        let id = data["id"] as? String ?? document.documentID
        guard let eventId = data["eventId"] as? String,
              let userId = data["userId"] as? String,
              let userName = data["userName"] as? String,
              let userEmail = data["userEmail"] as? String,
              let status = data["status"] as? String else {
            return nil
        }
        
        let timestamp = data["registeredAt"] as? Timestamp ?? Timestamp()
        let registeredAt = timestamp.dateValue()
        
        let ticketNumber = data["ticketNumber"] as? String
        let notes = data["notes"] as? String
        
        return RegistrationModel(
            id: id,
            eventId: eventId,
            userId: userId,
            userName: userName,
            userEmail: userEmail,
            status: status,
            registeredAt: registeredAt,
            ticketNumber: ticketNumber,
            notes: notes
        )
    }
}
