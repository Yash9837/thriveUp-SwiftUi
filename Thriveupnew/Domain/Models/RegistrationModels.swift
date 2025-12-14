//
//  RegistrationModels.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import Foundation
import FirebaseFirestore

struct EventRegistrationFormModel: Identifiable, Codable {
    let id: String
    let userId: String
    let eventId: String
    let name: String
    let lastName: String?
    let phoneNumber: String
    let yearOfStudy: String
    let email: String
    let course: String
    let department: String
    let specialization: String
    let registrationDate: Date
    let profileImageURL: String?
    
    var fullName: String {
        if let lastName = lastName, !lastName.isEmpty {
            return "\(name) \(lastName)"
        }
        return name
    }
    
    static func fromFirestore(_ document: DocumentSnapshot) -> EventRegistrationFormModel? {
        guard let data = document.data() else { return nil }
        
        return EventRegistrationFormModel(
            id: document.documentID,
            userId: data["userId"] as? String ?? "",
            eventId: data["eventId"] as? String ?? "",
            name: data["name"] as? String ?? "",
            lastName: data["lastName"] as? String,
            phoneNumber: data["phoneNumber"] as? String ?? "",
            yearOfStudy: data["yearOfStudy"] as? String ?? "",
            email: data["email"] as? String ?? "",
            course: data["course"] as? String ?? "",
            department: data["department"] as? String ?? "",
            specialization: data["specialization"] as? String ?? "",
            registrationDate: (data["registrationDate"] as? Timestamp)?.dateValue() ?? Date(),
            profileImageURL: data["profileImageURL"] as? String
        )
    }
    
    func toFirestore() -> [String: Any] {
        var data: [String: Any] = [
            "userId": userId,
            "eventId": eventId,
            "name": name,
            "phoneNumber": phoneNumber,
            "yearOfStudy": yearOfStudy,
            "email": email,
            "course": course,
            "department": department,
            "specialization": specialization,
            "registrationDate": FieldValue.serverTimestamp()
        ]
        
        if let lastName = lastName { data["lastName"] = lastName }
        if let profileImageURL = profileImageURL { data["profileImageURL"] = profileImageURL }
        
        return data
    }
}

struct FormFieldModel: Identifiable {
    let id = UUID()
    let placeholder: String
    let key: String
    let type: FieldType
    var value: String
    var isRequired: Bool
    
    enum FieldType {
        case text
        case email
        case phone
        case number
        case picker(options: [String])
    }
}

extension FormFieldModel {
    static let defaultEventRegistrationFields: [FormFieldModel] = [
        FormFieldModel(placeholder: "Name", key: "name", type: .text, value: "", isRequired: true),
        FormFieldModel(placeholder: "Last Name", key: "lastName", type: .text, value: "", isRequired: false),
        FormFieldModel(placeholder: "Phone Number", key: "phoneNumber", type: .phone, value: "", isRequired: true),
        FormFieldModel(placeholder: "Year of Study", key: "yearOfStudy", type: .picker(options: ["I", "II", "III", "IV", "V"]), value: "", isRequired: true),
        FormFieldModel(placeholder: "E-mail ID", key: "email", type: .email, value: "", isRequired: true),
        FormFieldModel(placeholder: "Course", key: "course", type: .text, value: "", isRequired: true),
        FormFieldModel(placeholder: "Department", key: "department", type: .text, value: "", isRequired: true),
        FormFieldModel(placeholder: "Specialization", key: "specialization", type: .text, value: "", isRequired: false)
    ]
}
