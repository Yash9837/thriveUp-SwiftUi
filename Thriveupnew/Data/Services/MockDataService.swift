//
//  MockDataService.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import Foundation
import FirebaseFirestore

/// Mock data service for testing and previews
class MockDataService {
    
    static let shared = MockDataService()
    
    private init() {}
    
    // MARK: - Mock Events
    
    var sampleEvents: [EventModel] {
        [
            // Networking
            EventModel(
                eventId: "1",
                title: "Startup Networking Night",
                category: "Networking",
                attendanceCount: 120,
                organizerName: "Startup Hub",
                date: "Dec 14, 2025",
                time: "6:00 PM",
                location: "Downtown Innovation Hub",
                locationDetails: "Main Hall",
                imageName: "event1",
                speakers: [],
                userId: "organizer1",
                description: "Connect with entrepreneurs, investors, and innovators. Share ideas, find co-founders, and build meaningful relationships.",
                tags: ["Networking", "Startups", "Business"]
            ),
            EventModel(
                eventId: "2",
                title: "Professional Mixer 2025",
                category: "Networking",
                attendanceCount: 85,
                organizerName: "Business Network",
                date: "Dec 20, 2025",
                time: "7:00 PM",
                location: "City Business Center",
                locationDetails: "Rooftop Lounge",
                imageName: "event2",
                speakers: [],
                userId: "organizer2",
                description: "Meet professionals from various industries. Expand your network and discover new opportunities.",
                tags: ["Networking", "Professional", "Career"]
            ),
            
            // Tech and Innovation
            EventModel(
                eventId: "3",
                title: "SwiftUI Workshop 2025",
                category: "Tech and Innovation",
                attendanceCount: 45,
                organizerName: "Tech Events Inc.",
                date: "Dec 18, 2025",
                time: "10:00 AM",
                location: "San Francisco Convention Center",
                locationDetails: "Room 305, 3rd Floor",
                imageName: "event3",
                speakers: [],
                userId: "organizer3",
                description: "Learn modern iOS development with SwiftUI. Build production-ready apps with best practices.",
                tags: ["SwiftUI", "iOS", "Development"]
            ),
            EventModel(
                eventId: "4",
                title: "AI & Machine Learning Summit",
                category: "Tech and Innovation",
                attendanceCount: 350,
                organizerName: "AI Society",
                date: "Dec 25, 2025",
                time: "9:00 AM",
                location: "Tech Campus, Building 5",
                locationDetails: "Conference Center",
                imageName: "event4",
                speakers: [],
                userId: "organizer4",
                description: "Explore cutting-edge AI and ML technologies. Hear from industry experts and get hands-on experience.",
                tags: ["AI", "ML", "Innovation"]
            ),
            EventModel(
                eventId: "5",
                title: "Blockchain & Web3 Conference",
                category: "Tech and Innovation",
                attendanceCount: 200,
                organizerName: "Crypto Innovators",
                date: "Jan 5, 2026",
                time: "11:00 AM",
                location: "Digital Innovation Hub",
                locationDetails: "Main Auditorium",
                imageName: "event5",
                speakers: [],
                userId: "organizer5",
                description: "Dive into blockchain technology and Web3 applications. Network with crypto enthusiasts and developers.",
                tags: ["Blockchain", "Web3", "Crypto"]
            ),
            
            // Fun and Entertainment
            EventModel(
                eventId: "6",
                title: "Live Music Festival",
                category: "Fun and Entertainment",
                attendanceCount: 500,
                organizerName: "Music Events Co.",
                date: "Dec 22, 2025",
                time: "5:00 PM",
                location: "City Park Amphitheater",
                locationDetails: "Outdoor Stage",
                imageName: "event6",
                speakers: [],
                userId: "organizer6",
                description: "Enjoy live performances from local and international artists. Food, drinks, and great vibes!",
                tags: ["Music", "Festival", "Entertainment"]
            ),
            EventModel(
                eventId: "7",
                title: "Comedy Night Stand-Up",
                category: "Fun and Entertainment",
                attendanceCount: 150,
                organizerName: "Laugh Factory",
                date: "Dec 16, 2025",
                time: "8:00 PM",
                location: "Comedy Club Downtown",
                locationDetails: "Main Stage",
                imageName: "event7",
                speakers: [],
                userId: "organizer7",
                description: "Get ready to laugh! Top comedians performing live. Limited seats available.",
                tags: ["Comedy", "Entertainment", "Fun"]
            ),
            EventModel(
                eventId: "8",
                title: "Food & Wine Tasting",
                category: "Fun and Entertainment",
                attendanceCount: 80,
                organizerName: "Foodie Network",
                date: "Dec 19, 2025",
                time: "6:30 PM",
                location: "Grand Hotel Ballroom",
                locationDetails: "2nd Floor",
                imageName: "event8",
                speakers: [],
                userId: "organizer8",
                description: "Sample exquisite wines and gourmet dishes from award-winning chefs.",
                tags: ["Food", "Wine", "Dining"]
            ),
            
            // Club and Societies
            EventModel(
                eventId: "9",
                title: "Photography Club Meetup",
                category: "Club and Societies",
                attendanceCount: 40,
                organizerName: "Photo Enthusiasts",
                date: "Dec 17, 2025",
                time: "3:00 PM",
                location: "City Museum",
                locationDetails: "Gallery Hall",
                imageName: "event9",
                speakers: [],
                userId: "organizer9",
                description: "Join fellow photography lovers for a photo walk and portfolio review session.",
                tags: ["Photography", "Art", "Club"]
            ),
            EventModel(
                eventId: "10",
                title: "Book Club Discussion",
                category: "Club and Societies",
                attendanceCount: 25,
                organizerName: "City Book Club",
                date: "Dec 21, 2025",
                time: "2:00 PM",
                location: "Public Library",
                locationDetails: "Reading Room",
                imageName: "event10",
                speakers: [],
                userId: "organizer10",
                description: "Monthly book discussion. This month: Contemporary Fiction. All readers welcome!",
                tags: ["Books", "Reading", "Discussion"]
            ),
            
            // Cultural
            EventModel(
                eventId: "11",
                title: "International Cultural Festival",
                category: "Cultural",
                attendanceCount: 600,
                organizerName: "Cultural Society",
                date: "Dec 23, 2025",
                time: "12:00 PM",
                location: "Downtown Plaza",
                locationDetails: "Central Square",
                imageName: "event11",
                speakers: [],
                userId: "organizer11",
                description: "Celebrate diversity! Experience food, music, and traditions from around the world.",
                tags: ["Culture", "Festival", "International"]
            ),
            EventModel(
                eventId: "12",
                title: "Traditional Dance Workshop",
                category: "Cultural",
                attendanceCount: 35,
                organizerName: "Dance Academy",
                date: "Dec 28, 2025",
                time: "4:00 PM",
                location: "Cultural Center",
                locationDetails: "Studio A",
                imageName: "event12",
                speakers: [],
                userId: "organizer12",
                description: "Learn traditional dance forms from expert instructors. Beginners welcome!",
                tags: ["Dance", "Culture", "Workshop"]
            ),
            EventModel(
                eventId: "13",
                title: "Art Exhibition Opening",
                category: "Cultural",
                attendanceCount: 100,
                organizerName: "Art Gallery",
                date: "Dec 30, 2025",
                time: "6:00 PM",
                location: "Modern Art Museum",
                locationDetails: "Main Gallery",
                imageName: "event13",
                speakers: [],
                userId: "organizer13",
                description: "Contemporary art exhibition featuring local and international artists. Free entry.",
                tags: ["Art", "Exhibition", "Culture"]
            ),
            
            // Hackathons
            EventModel(
                eventId: "14",
                title: "Code Sprint 2025",
                category: "Hackathons",
                attendanceCount: 90,
                organizerName: "Code Warriors",
                date: "Jan 1, 2026",
                time: "8:00 AM",
                location: "University Tech Lab",
                locationDetails: "Computer Science Building",
                imageName: "event14",
                speakers: [],
                userId: "organizer14",
                description: "48-hour coding marathon! Build innovative solutions, win prizes. All skill levels welcome.",
                tags: ["Hackathon", "Coding", "Competition"]
            ),
            EventModel(
                eventId: "15",
                title: "AI Hackathon Challenge",
                category: "Hackathons",
                attendanceCount: 75,
                organizerName: "Tech Innovators",
                date: "Jan 10, 2026",
                time: "9:00 AM",
                location: "Innovation Center",
                locationDetails: "Hacker Space",
                imageName: "event15",
                speakers: [],
                userId: "organizer15",
                description: "Build AI-powered applications in 24 hours. Mentorship, food, and prizes included!",
                tags: ["Hackathon", "AI", "Challenge"]
            ),
            
            // Career Connect
            EventModel(
                eventId: "16",
                title: "Career Fair 2025",
                category: "Career Connect",
                attendanceCount: 300,
                organizerName: "Career Services",
                date: "Dec 27, 2025",
                time: "10:00 AM",
                location: "Convention Center",
                locationDetails: "Exhibition Hall",
                imageName: "event16",
                speakers: [],
                userId: "organizer16",
                description: "Meet recruiters from top companies. Bring your resume and dress professionally!",
                tags: ["Career", "Jobs", "Recruitment"]
            ),
            EventModel(
                eventId: "17",
                title: "Resume Writing Workshop",
                category: "Career Connect",
                attendanceCount: 50,
                organizerName: "Career Coaches",
                date: "Dec 19, 2025",
                time: "1:00 PM",
                location: "Professional Development Center",
                locationDetails: "Conference Room A",
                imageName: "event17",
                speakers: [],
                userId: "organizer17",
                description: "Level up your career! Learn resume writing, interview skills, and networking strategies.",
                tags: ["Career", "Resume", "Skills"]
            ),
            EventModel(
                eventId: "18",
                title: "Tech Interview Prep Bootcamp",
                category: "Career Connect",
                attendanceCount: 65,
                organizerName: "Tech Career Hub",
                date: "Jan 3, 2026",
                time: "2:00 PM",
                location: "Tech Campus",
                locationDetails: "Training Room B",
                imageName: "event18",
                speakers: [],
                userId: "organizer18",
                description: "Master coding interviews with practice sessions and expert guidance. Get job-ready!",
                tags: ["Career", "Interview", "Tech"]
            )
        ]
    }
    
    // MARK: - Mock User
    
    var sampleUser: UserModel {
        UserModel(
            id: "testuser123",
            name: "Test User",
            email: "test@thriveup.com",
            profileImageURL: nil,
            bio: "Passionate about technology and networking",
            techStack: ["Swift", "SwiftUI", "Firebase"],
            interests: ["Technology", "Networking", "Education"],
            userType: "user",
            role: "user",
            phoneNumber: "+1234567890",
            college: nil,
            yearOfStudy: nil,
            course: nil,
            department: nil,
            specialization: nil,
            githubUrl: nil,
            linkedinUrl: nil,
            poc: nil,
            description: nil,
            eventGroups: [],
            groups: [],
            lastActive: Date(),
            updatedAt: Date(),
            createdAt: Date()
        )
    }
}
