//
//  EventModel.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import Foundation
import FirebaseFirestore

struct EventModel: Codable, Identifiable, Equatable, Hashable {
    let eventId: String
    let title: String
    let category: String
    let attendanceCount: Int
    let organizerName: String
    let date: String
    let time: String
    let location: String
    let locationDetails: String
    var imageName: String
    let speakers: [Speaker]
    let userId: String?  // For backward compatibility
    let organizerUid: String?  // New field from Firebase
    let description: String?
    var latitude: Double?
    var longitude: Double?
    let tags: [String]
    let collegeId: [String]  // Array of college IDs eligible to register
    let deadlineDate: Date?
    let createdAt: Date?
    let updatedAt: Date?
    let status: String?
    
    var id: String { eventId }
    
    // Computed property to get organizer ID from either field
    var organizerId: String? {
        return organizerUid ?? userId
    }
    
    init(eventId: String, title: String, category: String, attendanceCount: Int = 0,
         organizerName: String, date: String, time: String, location: String,
         locationDetails: String = "", imageName: String = "placeholder",
         speakers: [Speaker] = [], userId: String? = nil, organizerUid: String? = nil,
         description: String? = nil, latitude: Double? = nil, longitude: Double? = nil,
         tags: [String] = [], collegeId: [String] = [], deadlineDate: Date? = nil, createdAt: Date? = nil,
         updatedAt: Date? = nil, status: String? = nil) {
        self.eventId = eventId
        self.title = title
        self.category = category
        self.attendanceCount = attendanceCount
        self.organizerName = organizerName
        self.date = date
        self.time = time
        self.location = location
        self.locationDetails = locationDetails
        self.imageName = imageName
        self.speakers = speakers
        self.userId = userId
        self.organizerUid = organizerUid
        self.description = description
        self.latitude = latitude
        self.longitude = longitude
        self.tags = tags
        self.collegeId = collegeId
        self.deadlineDate = deadlineDate
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.status = status
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        eventId = try container.decode(String.self, forKey: .eventId)
        title = try container.decode(String.self, forKey: .title)
        category = try container.decode(String.self, forKey: .category)
        attendanceCount = try container.decodeIfPresent(Int.self, forKey: .attendanceCount) ?? 0
        organizerName = try container.decode(String.self, forKey: .organizerName)
        date = try container.decode(String.self, forKey: .date)
        time = try container.decode(String.self, forKey: .time)
        location = try container.decode(String.self, forKey: .location)
        locationDetails = try container.decodeIfPresent(String.self, forKey: .locationDetails) ?? ""
        imageName = try container.decodeIfPresent(String.self, forKey: .imageName) ?? "placeholder"
        speakers = try container.decodeIfPresent([Speaker].self, forKey: .speakers) ?? []
        tags = try container.decodeIfPresent([String].self, forKey: .tags) ?? []
        collegeId = try container.decodeIfPresent([String].self, forKey: .collegeId) ?? []
        description = try container.decodeIfPresent(String.self, forKey: .description)
        latitude = try container.decodeIfPresent(Double.self, forKey: .latitude)
        longitude = try container.decodeIfPresent(Double.self, forKey: .longitude)
        userId = try container.decodeIfPresent(String.self, forKey: .userId)
        organizerUid = try container.decodeIfPresent(String.self, forKey: .organizerUid)
        status = try container.decodeIfPresent(String.self, forKey: .status)
        
        // Handle timestamps
        if let timestamp = try? container.decode(Timestamp.self, forKey: .deadlineDate) {
            deadlineDate = timestamp.dateValue()
        } else {
            deadlineDate = nil
        }
        
        if let timestamp = try? container.decode(Timestamp.self, forKey: .createdAt) {
            createdAt = timestamp.dateValue()
        } else {
            createdAt = nil
        }
        
        if let timestamp = try? container.decode(Timestamp.self, forKey: .updatedAt) {
            updatedAt = timestamp.dateValue()
        } else {
            updatedAt = nil
        }
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(eventId)
    }
    
    static func fromFirestore(_ document: DocumentSnapshot) -> EventModel? {
        guard let data = document.data() else { return nil }
        
        let speakers = (data["speakers"] as? [[String: Any]])?.compactMap { speakerData -> Speaker? in
            guard let name = speakerData["name"] as? String,
                  let imageURL = speakerData["imageURL"] as? String else { return nil }
            return Speaker(name: name, imageURL: imageURL)
        } ?? []
        
        return EventModel(
            eventId: data["eventId"] as? String ?? document.documentID,
            title: data["title"] as? String ?? "",
            category: data["category"] as? String ?? "",
            attendanceCount: data["attendanceCount"] as? Int ?? 0,
            organizerName: data["organizerName"] as? String ?? "",
            date: data["date"] as? String ?? "",
            time: data["time"] as? String ?? "",
            location: data["location"] as? String ?? "",
            locationDetails: data["locationDetails"] as? String ?? "",
            imageName: data["imageName"] as? String ?? "placeholder",
            speakers: speakers,
            userId: data["userId"] as? String,
            organizerUid: data["organizerUid"] as? String,
            description: data["description"] as? String,
            latitude: data["latitude"] as? Double,
            longitude: data["longitude"] as? Double,
            tags: data["tags"] as? [String] ?? [],
            collegeId: data["college_id"] as? [String] ?? data["collegeId"] as? [String] ?? [],
            deadlineDate: (data["deadlineDate"] as? Timestamp)?.dateValue(),
            createdAt: (data["createdAt"] as? Timestamp)?.dateValue(),
            updatedAt: (data["updatedAt"] as? Timestamp)?.dateValue(),
            status: data["status"] as? String
        )
    }
    
    func toFirestore() -> [String: Any] {
        var dict: [String: Any] = [
            "eventId": eventId,
            "title": title,
            "category": category,
            "attendanceCount": attendanceCount,
            "organizerName": organizerName,
            "date": date,
            "time": time,
            "location": location,
            "locationDetails": locationDetails,
            "imageName": imageName,
            "speakers": speakers.map { speaker in
                [
                    "name": speaker.name,
                    "imageURL": speaker.imageURL
                ]
            },
            "tags": tags,
            "college_id": collegeId,
            "collegeId": collegeId
        ]
        
        if let userId = userId {
            dict["userId"] = userId
        }
        if let organizerUid = organizerUid {
            dict["organizerUid"] = organizerUid
        }
        if let description = description {
            dict["description"] = description
        }
        if let latitude = latitude {
            dict["latitude"] = latitude
        }
        if let longitude = longitude {
            dict["longitude"] = longitude
        }
        if let deadlineDate = deadlineDate {
            dict["deadlineDate"] = Timestamp(date: deadlineDate)
        }
        if let createdAt = createdAt {
            dict["createdAt"] = Timestamp(date: createdAt)
        }
        if let updatedAt = updatedAt {
            dict["updatedAt"] = Timestamp(date: updatedAt)
        }
        if let status = status {
            dict["status"] = status
        }
        
        return dict
    } 
}

struct Speaker: Codable, Identifiable, Equatable, Hashable {
    var id: String { name }
    var name: String
    var imageURL: String
}

struct CategoryModel: Identifiable {
    var id: String { name ?? "Unknown" }
    let name: String?
    var events: [EventModel]
}
