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
    let uid: String  // User ID in your DB
    let name: String?  // Name field from your DB
    let collegeEmailID: String?  // "College Email ID"
    let contactNumber: String?  // "Contact Number"
    let course: String?
    let department: String?
    let faNumber: String?  // "FA Number"
    let facultyAdvisor: String?  // "Faculty Advisor"
    let personalEmailID: String?  // "Personal Email ID"
    let registrationNo: String?  // "Registration No."
    let section: String?
    let specialization: String?
    let yearOfStudy: String?  // "Year of Study"
    let qrCode: String?
    let timestamp: Date?
    var status: String?  // Optional status field
    var ticketNumber: String?
    var notes: String?
    var hasCheckedIn: Bool  // Check-in status
    
    // Computed properties for backward compatibility
    var userId: String { uid }
    var userName: String { name ?? "" }
    var userEmail: String { personalEmailID ?? collegeEmailID ?? "" }
    var registeredAt: Date { timestamp ?? Date() }
    
    init(id: String = UUID().uuidString,
         eventId: String,
         uid: String,
         name: String? = nil,
         collegeEmailID: String? = nil,
         contactNumber: String? = nil,
         course: String? = nil,
         department: String? = nil,
         faNumber: String? = nil,
         facultyAdvisor: String? = nil,
         personalEmailID: String? = nil,
         registrationNo: String? = nil,
         section: String? = nil,
         specialization: String? = nil,
         yearOfStudy: String? = nil,
         qrCode: String? = nil,
         timestamp: Date? = nil,
         status: String? = "confirmed",
         ticketNumber: String? = nil,
         notes: String? = nil,
         hasCheckedIn: Bool = false) {
        self.id = id
        self.eventId = eventId
        self.uid = uid
        self.name = name
        self.collegeEmailID = collegeEmailID
        self.contactNumber = contactNumber
        self.course = course
        self.department = department
        self.faNumber = faNumber
        self.facultyAdvisor = facultyAdvisor
        self.personalEmailID = personalEmailID
        self.registrationNo = registrationNo
        self.section = section
        self.specialization = specialization
        self.yearOfStudy = yearOfStudy
        self.qrCode = qrCode
        self.timestamp = timestamp
        self.status = status
        self.ticketNumber = ticketNumber
        self.notes = notes
        self.hasCheckedIn = hasCheckedIn
    }
    
    // MARK: - Firestore Conversion
    
    func toFirestore() -> [String: Any] {
        var data: [String: Any] = [
            "id": id,
            "eventId": eventId,
            "uid": uid
        ]
        
        if let name = name { data["Name"] = name }
        if let collegeEmailID = collegeEmailID { data["College Email ID"] = collegeEmailID }
        if let contactNumber = contactNumber { data["Contact Number"] = contactNumber }
        if let course = course { data["Course"] = course }
        if let department = department { data["Department"] = department }
        if let faNumber = faNumber { data["FA Number"] = faNumber }
        if let facultyAdvisor = facultyAdvisor { data["Faculty Advisor"] = facultyAdvisor }
        if let personalEmailID = personalEmailID { data["Personal Email ID"] = personalEmailID }
        if let registrationNo = registrationNo { data["Registration No."] = registrationNo }
        if let section = section { data["Section"] = section }
        if let specialization = specialization { data["Specialization"] = specialization }
        if let yearOfStudy = yearOfStudy { data["Year of Study"] = yearOfStudy }
        if let qrCode = qrCode { data["qrCode"] = qrCode }
        if let timestamp = timestamp { data["timestamp"] = Timestamp(date: timestamp) }
        if let status = status { data["status"] = status }
        if let ticketNumber = ticketNumber { data["ticketNumber"] = ticketNumber }
        if let notes = notes { data["notes"] = notes }
        data["hasCheckedIn"] = hasCheckedIn
        
        return data
    }
    
    static func fromFirestore(_ document: DocumentSnapshot) -> RegistrationModel? {
        guard let data = document.data() else { return nil }
        
        let id = data["id"] as? String ?? document.documentID
        guard let eventId = data["eventId"] as? String,
              let uid = data["uid"] as? String else {
            return nil
        }
        
        let timestamp = (data["timestamp"] as? Timestamp)?.dateValue()
        
        return RegistrationModel(
            id: id,
            eventId: eventId,
            uid: uid,
            name: data["Name"] as? String,
            collegeEmailID: data["College Email ID"] as? String,
            contactNumber: data["Contact Number"] as? String,
            course: data["Course"] as? String,
            department: data["Department"] as? String,
            faNumber: data["FA Number"] as? String,
            facultyAdvisor: data["Faculty Advisor"] as? String,
            personalEmailID: data["Personal Email ID"] as? String,
            registrationNo: data["Registration No."] as? String,
            section: data["Section"] as? String,
            specialization: data["Specialization"] as? String,
            yearOfStudy: data["Year of Study"] as? String,
            qrCode: data["qrCode"] as? String,
            timestamp: timestamp,
            status: data["status"] as? String,
            ticketNumber: data["ticketNumber"] as? String,
            notes: data["notes"] as? String,
            hasCheckedIn: data["hasCheckedIn"] as? Bool ?? false
        )
    }
}
