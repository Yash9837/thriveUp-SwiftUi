//
//  UserModel.swift
//  ThriveUp
//
//  Created on 12/11/25.
//
//  PRIMARY FIELDS (New Registration Standard):
//  - phone: Phone number (primary)
//  - university: University name (primary)
//  - collegeId: College identifier in camelCase (primary)
//  - collegeEmail: College email address
//  - isApproved: User approval status
//  - isEmailVerified: Email verification status
//
//  BACKWARD COMPATIBILITY:
//  This model handles multiple Firestore field name variations for legacy data:
//  - phoneNumber: reads from "phone", "ContactDetails", or "phoneNumber"
//  - college/university: reads from "university" or "college"
//  - collegeId: reads from "collegeId" (camelCase) or "college_id" (snake_case)
//
//  When saving, all variations are written to ensure compatibility across all app versions.
//

import Foundation
import FirebaseFirestore

struct UserModel: Codable, Identifiable, Equatable {
    let id: String
    var name: String
    var email: String
    var profileImageURL: String?
    var bio: String?
    var techStack: [String]
    var interests: [String]
    var userType: String  // "user" or "host"
    var role: String?  // Additional role field from DB
    var phoneNumber: String?  // Phone number (mapped from "phone")
    var college: String?  // Legacy field
    var university: String?  // Primary university name field
    var collegeId: String?  // Extracted from email domain (e.g., "srmist" from "srmist.edu.in")
    var collegeEmail: String?  // College email (same as email for registration)
    var personalEmail: String?  // Personal email address
    var isApproved: Bool  // Approval status
    var isEmailVerified: Bool  // Email verification status
    var yearOfStudy: String?
    var course: String?
    var department: String?
    var specialization: String?
    var githubUrl: String?
    var linkedinUrl: String?
    var poc: String?  // POC field from DB
    var description: String?  // Description field from DB
    var eventGroups: [String]  // Event groups array
    var groups: [String]  // Groups array
    var clubName: String?  // Club affiliation name (for organizers)
    var clubPhotoURL: String?  // Club photo URL (for organizers)
    var lastActive: Date?
    var updatedAt: Date?
    let createdAt: Date
    
    // Computed property for backward compatibility
    var isOrganizer: Bool {
        return userType == "host"
    }
    
    enum CodingKeys: String, CodingKey {
        case id = "uid"
        case name
        case email
        case profileImageURL
        case bio
        case techStack
        case interests
        case userType
        case role
        case phoneNumber = "phone"
        case college
        case university
        case collegeId
        case collegeEmail
        case personalEmail
        case isApproved
        case isEmailVerified
        case yearOfStudy
        case course
        case department
        case specialization
        case githubUrl
        case linkedinUrl
        case poc = "POC"
        case description = "Description"
        case eventGroups
        case groups
        case clubName
        case clubPhotoURL
        case lastActive
        case updatedAt
        case createdAt
    }
    
    init(id: String, name: String, email: String, profileImageURL: String? = nil,
         bio: String? = nil, techStack: [String] = [], interests: [String] = [],
         userType: String = "user", role: String? = nil, phoneNumber: String? = nil, 
         college: String? = nil, university: String? = nil, collegeId: String? = nil, 
         collegeEmail: String? = nil, personalEmail: String? = nil,
         isApproved: Bool = true, isEmailVerified: Bool = true,
         yearOfStudy: String? = nil, course: String? = nil, 
         department: String? = nil, specialization: String? = nil, githubUrl: String? = nil, 
         linkedinUrl: String? = nil, poc: String? = nil, description: String? = nil,
         eventGroups: [String] = [], groups: [String] = [], clubName: String? = nil,
         clubPhotoURL: String? = nil, lastActive: Date? = nil,
         updatedAt: Date? = nil, createdAt: Date = Date()) {
        self.id = id
        self.name = name
        self.email = email
        self.profileImageURL = profileImageURL
        self.bio = bio
        self.techStack = techStack
        self.interests = interests
        self.userType = userType
        self.role = role
        self.phoneNumber = phoneNumber
        self.college = college
        self.university = university
        self.collegeId = collegeId
        self.collegeEmail = collegeEmail
        self.personalEmail = personalEmail
        self.isApproved = isApproved
        self.isEmailVerified = isEmailVerified
        self.yearOfStudy = yearOfStudy
        self.course = course
        self.department = department
        self.specialization = specialization
        self.githubUrl = githubUrl
        self.linkedinUrl = linkedinUrl
        self.poc = poc
        self.description = description
        self.eventGroups = eventGroups
        self.groups = groups
        self.clubName = clubName
        self.clubPhotoURL = clubPhotoURL
        self.lastActive = lastActive
        self.updatedAt = updatedAt
        self.createdAt = createdAt
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        email = try container.decode(String.self, forKey: .email)
        profileImageURL = try container.decodeIfPresent(String.self, forKey: .profileImageURL)
        bio = try container.decodeIfPresent(String.self, forKey: .bio)
        techStack = try container.decodeIfPresent([String].self, forKey: .techStack) ?? []
        interests = try container.decodeIfPresent([String].self, forKey: .interests) ?? []
        userType = try container.decodeIfPresent(String.self, forKey: .userType) ?? "user"
        role = try container.decodeIfPresent(String.self, forKey: .role)
        phoneNumber = try container.decodeIfPresent(String.self, forKey: .phoneNumber)
        college = try container.decodeIfPresent(String.self, forKey: .college)
        university = try container.decodeIfPresent(String.self, forKey: .university)
        collegeId = try container.decodeIfPresent(String.self, forKey: .collegeId)
        collegeEmail = try container.decodeIfPresent(String.self, forKey: .collegeEmail)
        personalEmail = try container.decodeIfPresent(String.self, forKey: .personalEmail)
        isApproved = try container.decodeIfPresent(Bool.self, forKey: .isApproved) ?? true
        isEmailVerified = try container.decodeIfPresent(Bool.self, forKey: .isEmailVerified) ?? true
        yearOfStudy = try container.decodeIfPresent(String.self, forKey: .yearOfStudy)
        course = try container.decodeIfPresent(String.self, forKey: .course)
        department = try container.decodeIfPresent(String.self, forKey: .department)
        specialization = try container.decodeIfPresent(String.self, forKey: .specialization)
        githubUrl = try container.decodeIfPresent(String.self, forKey: .githubUrl)
        linkedinUrl = try container.decodeIfPresent(String.self, forKey: .linkedinUrl)
        poc = try container.decodeIfPresent(String.self, forKey: .poc)
        description = try container.decodeIfPresent(String.self, forKey: .description)
        eventGroups = try container.decodeIfPresent([String].self, forKey: .eventGroups) ?? []
        groups = try container.decodeIfPresent([String].self, forKey: .groups) ?? []
        clubName = try container.decodeIfPresent(String.self, forKey: .clubName)
        clubPhotoURL = try container.decodeIfPresent(String.self, forKey: .clubPhotoURL)
        
        if let timestamp = try? container.decode(Timestamp.self, forKey: .lastActive) {
            lastActive = timestamp.dateValue()
        } else {
            lastActive = nil
        }
        
        if let timestamp = try? container.decode(Timestamp.self, forKey: .updatedAt) {
            updatedAt = timestamp.dateValue()
        } else {
            updatedAt = nil
        }
        
        if let timestamp = try? container.decode(Timestamp.self, forKey: .createdAt) {
            createdAt = timestamp.dateValue()
        } else {
            createdAt = Date()
        }
    }
    
    func toFirestore() -> [String: Any] {
        var data: [String: Any] = [
            "uid": id,
            "name": name,
            "email": email,
            "techStack": techStack,
            "interests": interests,
            "userType": userType,
            "isApproved": isApproved,
            "isEmailVerified": isEmailVerified,
            "createdAt": Timestamp(date: createdAt)
        ]
        
        if let profileImageURL = profileImageURL { data["profileImageURL"] = profileImageURL }
        if let bio = bio { data["bio"] = bio }
        if let role = role { data["role"] = role }
        
        // Save phone number with multiple field names for compatibility
        if let phoneNumber = phoneNumber {
            data["phone"] = phoneNumber           // Primary field
            data["ContactDetails"] = phoneNumber  // Legacy field
            data["phoneNumber"] = phoneNumber     // Alternative field
        }
        
        // Save university/college with multiple field names for compatibility
        if let university = university {
            data["university"] = university  // Primary field
            data["college"] = university     // Legacy field
        } else if let college = college {
            data["college"] = college
            data["university"] = college
        }
        
        // Save collegeId with multiple field names for compatibility
        if let collegeId = collegeId {
            data["collegeId"] = collegeId       // Primary field (camelCase)
            data["college_id"] = collegeId      // Legacy field (snake_case)
        }
        
        // Save collegeEmail
        if let collegeEmail = collegeEmail {
            data["collegeEmail"] = collegeEmail
        }
        
        // Save personalEmail
        if let personalEmail = personalEmail {
            data["personalEmail"] = personalEmail
        }
        
        if let yearOfStudy = yearOfStudy { data["yearOfStudy"] = yearOfStudy }
        if let course = course { data["course"] = course }
        if let department = department { data["department"] = department }
        if let specialization = specialization { data["specialization"] = specialization }
        if let githubUrl = githubUrl { data["githubUrl"] = githubUrl }
        if let linkedinUrl = linkedinUrl { data["linkedinUrl"] = linkedinUrl }
        if let poc = poc { data["POC"] = poc }
        if let description = description { data["Description"] = description }
        if !eventGroups.isEmpty { data["eventGroups"] = eventGroups }
        if !groups.isEmpty { data["groups"] = groups }
        if let clubName = clubName { data["clubName"] = clubName }
        if let clubPhotoURL = clubPhotoURL { data["clubPhotoURL"] = clubPhotoURL }
        if let lastActive = lastActive { data["lastActive"] = Timestamp(date: lastActive) }
        if let updatedAt = updatedAt { data["updatedAt"] = Timestamp(date: updatedAt) }
        
        print("💾 UserModel.toFirestore - Saving keys: \(data.keys.sorted())")
        print("💾 name: \(name), email: \(email), userType: \(userType)")
        
        return data
    }
    
    static func fromFirestore(_ document: DocumentSnapshot) -> UserModel? {
        guard let data = document.data() else {
            print("❌ UserModel.fromFirestore: No data in document")
            return nil
        }
        
        print("📄 UserModel.fromFirestore - Document ID: \(document.documentID)")
        print("📄 Raw data keys: \(data.keys.sorted())")
        
        // Check for required fields with legacy fallbacks
        let name = (data["name"] as? String)
            ?? (data["userName"] as? String)
            ?? (data["username"] as? String)
            ?? (data["fullName"] as? String)
            ?? ""
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            print("❌ UserModel.fromFirestore: Missing or empty 'name' field")
            return nil
        }
        
        let email = (data["email"] as? String)
            ?? (data["collegeEmail"] as? String)
            ?? (data["personalEmail"] as? String)
            ?? ""
        guard !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            print("❌ UserModel.fromFirestore: Missing or empty 'email' field")
            return nil
        }
        
        print("✅ UserModel.fromFirestore: name=\(name), email=\(email)")
        
        // Handle multiple field name variations for backward compatibility
        let phoneNumber = data["phone"] as? String ?? data["ContactDetails"] as? String ?? data["phoneNumber"] as? String
        let university = data["university"] as? String ?? data["college"] as? String
        let college = data["college"] as? String ?? data["university"] as? String
        let collegeId = data["collegeId"] as? String ?? data["college_id"] as? String
        let collegeEmail = data["collegeEmail"] as? String ?? email
        let personalEmail = data["personalEmail"] as? String
        let isApproved = data["isApproved"] as? Bool ?? true
        let isEmailVerified = data["isEmailVerified"] as? Bool ?? true
        
        return UserModel(
            id: document.documentID,
            name: name,
            email: email,
            profileImageURL: data["profileImageURL"] as? String,
            bio: data["bio"] as? String,
            techStack: data["techStack"] as? [String] ?? [],
            interests: data["interests"] as? [String] ?? [],
            userType: data["userType"] as? String ?? "user",
            role: data["role"] as? String,
            phoneNumber: phoneNumber,
            college: college,
            university: university,
            collegeId: collegeId,
            collegeEmail: collegeEmail,
            personalEmail: personalEmail,
            isApproved: isApproved,
            isEmailVerified: isEmailVerified,
            yearOfStudy: data["yearOfStudy"] as? String,
            course: data["course"] as? String,
            department: data["department"] as? String,
            specialization: data["specialization"] as? String,
            githubUrl: data["githubUrl"] as? String,
            linkedinUrl: data["linkedinUrl"] as? String,
            poc: data["POC"] as? String,
            description: data["Description"] as? String,
            eventGroups: data["eventGroups"] as? [String] ?? [],
            groups: data["groups"] as? [String] ?? [],
            clubName: data["clubName"] as? String,
            clubPhotoURL: data["clubPhotoURL"] as? String,
            lastActive: (data["lastActive"] as? Timestamp)?.dateValue(),
            updatedAt: (data["updatedAt"] as? Timestamp)?.dateValue(),
            createdAt: (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
        )
    }
}

// MARK: - College-email gating helpers

extension UserModel {
    /// True if the user signed up with a college-recognised email.
    /// Users without a college email can use the social / chat features
    /// but are blocked from registering for events.
    var hasCollegeEmail: Bool {
        AppConstants.Validation.isCollegeEmail(email)
            || AppConstants.Validation.isCollegeEmail(collegeEmail)
    }
}

