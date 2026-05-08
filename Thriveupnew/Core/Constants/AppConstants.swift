//
//  AppConstants.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import Foundation
import Combine

enum AppConstants {
    // MARK: - Firebase Collections
    enum Collections {
        static let users = "users"
        static let events = "events"
        static let chats = "chats"
        static let messages = "messages"
        static let notifications = "notifications"
        static let eventGroups = "eventGroups"
        static let userGroups = "userGroups"
        static let hackathonTeams = "hackathonTeams"
        static let registrations = "registrations"
        static let friendRequests = "friendRequests"
        static let friends = "friends"
        static let hackmateRequests = "hackmateRequests"
        static let hackmates = "hackmates"
        static let posts = "posts"
        static let updates = "updates"
    }
    
    // MARK: - User Defaults Keys
    enum UserDefaultsKeys {
        static let hasLoggedInBefore = "hasLoggedInBefore"
        static let bookmarkedEvents = "bookmarkedEvents1"
        static let isDarkMode = "isDarkMode"
        static let selectedInterests = "selectedInterests"
        static let selectedTechStack = "selectedTechStack"
    }
    
    // MARK: - Storage Paths
    enum StoragePaths {
        static let profileImages = "profileImages"
        static let eventImages = "eventImages"
        static let chatImages = "chatImages"
        static let groupImages = "groupImages"
    }
    
    // MARK: - Limits
    enum Limits {
        static let maxTechStackSelection = 10
        static let maxImageSize = 5 * 1024 * 1024 // 5MB
        static let maxBioLength = 500
        static let maxMessageLength = 1000
    }
    
    // MARK: - Validation
    enum Validation {
        static let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        static let phoneRegex = "^[0-9]{10}$"
        static let minPasswordLength = 6

        /// Single source of truth for college-email recognition.
        /// Users without a college email can sign up but cannot register for events.
        /// Accepted patterns: ".edu" / ".ac" / ".edu.in" / ".ac.in" /
        /// known-college substrings like "srm" or "vit".
        static func isCollegeEmail(_ rawEmail: String?) -> Bool {
            guard let raw = rawEmail else { return false }
            let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard trimmed.contains("@") else { return false }
            let domain = trimmed.split(separator: "@").last.map(String.init) ?? ""
            // Strict patterns first
            if domain.contains(".edu") || domain.contains(".ac") {
                return true
            }
            // Known college substrings (legacy compatibility)
            let knownColleges = ["srmist", "srm", "vit", "manipal", "amity", "lpu", "bits"]
            return knownColleges.contains { domain.contains($0) }
        }
    }
    
    // MARK: - Category Data
    static let eventCategories: [String] = [
        "Networking",
        "Tech and Innovation",
        "Fun and Entertainment",
        "Club and Societies",
        "Cultural",
        "Hackathons",
        "Career Connect"
    ]
    
    static let techStack: [String] = [
        "iOS",
        "Android",
        "Web",
        "Backend",
        "AI/ML",
        "Blockchain",
        "Cloud",
        "Data Science",
        "DevOps",
        "Security",
        "UI/UX",
        "Mobile"
    ]
}
