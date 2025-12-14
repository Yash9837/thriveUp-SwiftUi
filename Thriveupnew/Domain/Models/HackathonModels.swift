//
//  HackathonModels.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import Foundation
import FirebaseFirestore

// MARK: - Type Aliases for Repository Compatibility
typealias HackathonModel = HackathonTeam
typealias HackathonTeamModel = HackathonTeam

struct HackathonTeam: Identifiable, Codable {
    let id: String
    let name: String
    let eventId: String
    let teamLeadId: String
    let teamLeadName: String
    let memberIds: [String]
    let memberNames: [String]
    let maxMembers: Int
    let createdAt: Date
    
    var isFull: Bool {
        return memberIds.count >= maxMembers
    }
    
    var availableSlots: Int {
        return max(0, maxMembers - memberIds.count)
    }
    
    static func fromFirestore(_ document: DocumentSnapshot) -> HackathonTeam? {
        guard let data = document.data() else { return nil }
        
        return HackathonTeam(
            id: document.documentID,
            name: data["name"] as? String ?? "Unnamed Team",
            eventId: data["eventId"] as? String ?? "",
            teamLeadId: data["teamLeadId"] as? String ?? "",
            teamLeadName: data["teamLeadName"] as? String ?? "Unknown Leader",
            memberIds: data["memberIds"] as? [String] ?? [],
            memberNames: data["memberNames"] as? [String] ?? [],
            maxMembers: data["maxMembers"] as? Int ?? 4,
            createdAt: (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
        )
    }
    
    func toFirestore() -> [String: Any] {
        return [
            "name": name,
            "eventId": eventId,
            "teamLeadId": teamLeadId,
            "teamLeadName": teamLeadName,
            "memberIds": memberIds,
            "memberNames": memberNames,
            "maxMembers": maxMembers,
            "createdAt": FieldValue.serverTimestamp()
        ]
    }
}

struct TeamJoinRequest: Identifiable, Codable {
    let id: String
    let teamId: String
    let senderId: String
    let senderName: String
    let receiverId: String
    let receiverName: String
    let eventId: String
    let status: String // "pending", "accepted", "rejected"
    let createdAt: Date
    
    var isPending: Bool { status == "pending" }
    var isAccepted: Bool { status == "accepted" }
    var isRejected: Bool { status == "rejected" }
    
    static func fromFirestore(_ document: DocumentSnapshot) -> TeamJoinRequest? {
        guard let data = document.data() else { return nil }
        
        return TeamJoinRequest(
            id: document.documentID,
            teamId: data["teamId"] as? String ?? "",
            senderId: data["senderId"] as? String ?? "",
            senderName: data["senderName"] as? String ?? "",
            receiverId: data["receiverId"] as? String ?? "",
            receiverName: data["receiverName"] as? String ?? "",
            eventId: data["eventId"] as? String ?? "",
            status: data["status"] as? String ?? "pending",
            createdAt: (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
        )
    }
    
    func toFirestore() -> [String: Any] {
        return [
            "teamId": teamId,
            "senderId": senderId,
            "senderName": senderName,
            "receiverId": receiverId,
            "receiverName": receiverName,
            "eventId": eventId,
            "status": status,
            "createdAt": FieldValue.serverTimestamp()
        ]
    }
}

struct HackmateRequest: Identifiable, Codable {
    let id: String
    let senderId: String
    let receiverId: String
    let timestamp: Date
    
    static func fromFirestore(_ document: DocumentSnapshot) -> HackmateRequest? {
        guard let data = document.data() else { return nil }
        
        return HackmateRequest(
            id: document.documentID,
            senderId: data["senderId"] as? String ?? "",
            receiverId: data["receiverId"] as? String ?? "",
            timestamp: (data["timestamp"] as? Timestamp)?.dateValue() ?? Date()
        )
    }
}

struct Hackmate: Identifiable, Codable {
    let id: String
    let user1: String
    let user2: String
    let timestamp: Date
    
    static func fromFirestore(_ document: DocumentSnapshot) -> Hackmate? {
        guard let data = document.data() else { return nil }
        
        return Hackmate(
            id: document.documentID,
            user1: data["user1"] as? String ?? "",
            user2: data["user2"] as? String ?? "",
            timestamp: (data["timestamp"] as? Timestamp)?.dateValue() ?? Date()
        )
    }
}
