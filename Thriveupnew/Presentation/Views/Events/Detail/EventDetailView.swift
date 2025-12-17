//
//  EventDetailView.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import SwiftUI
import FirebaseCore

struct EventDetailView: View {
    
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var registrationRepository = RegistrationRepository()
    
    let event: EventModel
    
    @State private var showRegistration = false
    @State private var isBookmarked = false
    @State private var isAlreadyRegistered = false
    @State private var isCheckingRegistration = true
    @State private var existingRegistration: RegistrationModel?
    @State private var showRegistrationDetails = false
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    // Header Image
                    headerImage
                    
                    // Content
                    VStack(alignment: .leading, spacing: 24) {
                        // Title and Category
                        VStack(alignment: .leading, spacing: 12) {
                            Text(event.category)
                                .font(.caption)
                                .fontWeight(.semibold)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.brandPrimary)
                                .foregroundColor(.white)
                                .cornerRadius(20)
                            
                            Text(event.title)
                                .font(.title)
                                .fontWeight(.bold)
                        }
                        
                        // Info Cards
                        VStack(spacing: 12) {
                            InfoRow(
                                icon: "calendar",
                                title: "Date & Time",
                                value: "\(event.date) • \(event.time)"
                            )
                            
                            InfoRow(icon: "location.fill", title: "Location", value: event.location)
                            
                            InfoRow(icon: "person.fill", title: "Organizer", value: event.organizerName)
                            
                            // Type not available in current model; omit or derive from category if desired
                            // InfoRow(icon: "ticket.fill", title: "Type", value: event.category)
                        }
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(12)
                        
                        // Description
                        if let description = event.description, !description.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("About Event")
                                    .font(.headline)
                                    .fontWeight(.semibold)
                                
                                Text(description)
                                    .font(.body)
                                    .foregroundColor(.secondary)
                                    .lineSpacing(6)
                            }
                        }
                        
                        // Speakers
                        if !event.speakers.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Speakers")
                                    .font(.headline)
                                    .fontWeight(.semibold)
                                
                                ForEach(event.speakers) { speaker in
                                    SpeakerRow(speaker: speaker)
                                }
                            }
                        }
                        
                        // Tags
                        if !event.tags.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Tags")
                                    .font(.headline)
                                    .fontWeight(.semibold)
                                
                                FlowLayout(spacing: 8) {
                                    ForEach(event.tags, id: \.self) { tag in
                                        Text("#\(tag)")
                                            .font(.caption)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 6)
                                            .background(Color.brandPrimary.opacity(0.1))
                                            .foregroundColor(.brandPrimary)
                                            .cornerRadius(15)
                                    }
                                }
                            }
                        }
                        
                        // Registration Info
                        // Current EventModel has no registrationDeadline; omit this section
                    }
                    .padding(20)
                }
            }
            .ignoresSafeArea(edges: .top)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .foregroundColor(.white)
                            .background(Circle().fill(Color.black.opacity(0.3)).padding(-8))
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        isBookmarked.toggle()
                        // TODO: Save bookmark
                    } label: {
                        Image(systemName: isBookmarked ? "bookmark.fill" : "bookmark")
                            .font(.title3)
                            .foregroundColor(.white)
                            .background(Circle().fill(Color.black.opacity(0.3)).padding(-8))
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                // Register Button or Already Registered Info
                VStack(spacing: 12) {
                    if isCheckingRegistration {
                        HStack {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle())
                            Text("Checking registration status...")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color(.systemBackground))
                    } else if isAlreadyRegistered {
                        VStack(spacing: 8) {
                            HStack {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.green)
                                Text("Already Registered")
                                    .fontWeight(.semibold)
                                    .foregroundColor(.primary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.green.opacity(0.1))
                            .cornerRadius(12)
                            
                            Button {
                                showRegistrationDetails = true
                            } label: {
                                Text("View Registration Details")
                                    .font(.subheadline)
                                    .foregroundColor(.brandPrimary)
                            }
                        }
                        .padding()
                        .background(Color(.systemBackground))
                    } else {
                        Button {
                            showRegistration = true
                        } label: {
                            Text("Register for Event")
                                .fontWeight(.semibold)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.brandPrimary)
                                .cornerRadius(12)
                        }
                        .padding()
                        .background(Color(.systemBackground))
                    }
                }
            }
            .sheet(isPresented: $showRegistration) {
                EventRegistrationFormView(event: event)
                    .environmentObject(authViewModel)
            }
            .sheet(isPresented: $showRegistrationDetails) {
                if let registration = existingRegistration {
                    RegisteredEventDetailView(
                        registration: registration,
                        event: event
                    )
                }
            }
            .task {
                await checkExistingRegistration()
            }
        }
    }
    
    // MARK: - Header Image
    
    private var headerImage: some View {
        ZStack(alignment: .bottom) {
            // Fixed size placeholder that renders immediately
            Rectangle()
                .fill(Color(.systemGray5))
                .frame(height: 300)
                .overlay(
                    AsyncImage(url: URL(string: event.imageName)) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(height: 300)
                                .clipped()
                        case .failure, .empty:
                            placeholderGradient
                        @unknown default:
                            EmptyView()
                        }
                    }
                )
            
            // Gradient overlay
            LinearGradient(
                gradient: Gradient(colors: [.clear, .black.opacity(0.4)]),
                startPoint: .center,
                endPoint: .bottom
            )
            .frame(height: 300)
        }
        .frame(height: 300)
    }
    
    private var placeholderGradient: some View {
        LinearGradient(
            gradient: Gradient(colors: [.brandPrimary, .brandSecondary]),
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .overlay(
            Image(systemName: "photo")
                .font(.system(size: 60))
                .foregroundColor(.white.opacity(0.3))
        )
    }
    
    // MARK: - Check Existing Registration
    
    private func checkExistingRegistration() async {
        guard let userId = authViewModel.currentUser?.id else {
            await MainActor.run {
                isCheckingRegistration = false
            }
            return
        }
        
        do {
            let registration = try await registrationRepository.checkUserRegistration(
                userId: userId,
                eventId: event.id
            )
            
            await MainActor.run {
                existingRegistration = registration
                isAlreadyRegistered = (registration != nil)
                isCheckingRegistration = false
            }
        } catch {
            print("❌ Error checking registration: \\(error.localizedDescription)")
            await MainActor.run {
                isCheckingRegistration = false
            }
        }
    }
}

// MARK: - Info Row

struct InfoRow: View {
    let icon: String
    let title: String
    let value: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(.brandPrimary)
                .frame(width: 30)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Text(value)
                    .font(.subheadline)
                    .fontWeight(.medium)
            }
            
            Spacer()
        }
    }
}

// MARK: - Speaker Row

struct SpeakerRow: View {
    let speaker: Speaker
    
    var body: some View {
        HStack(spacing: 12) {
            // Speaker Image or Placeholder
            if let url = URL(string: speaker.imageURL), !speaker.imageURL.isEmpty {
                AsyncImage(url: url) { image in
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    speakerPlaceholder
                }
                .frame(width: 50, height: 50)
                .clipShape(Circle())
            } else {
                speakerPlaceholder
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(speaker.name)
                    .font(.subheadline)
                    .fontWeight(.semibold)
            }
            
            Spacer()
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    private var speakerPlaceholder: some View {
        Circle()
            .fill(Color.brandPrimary.opacity(0.2))
            .frame(width: 50, height: 50)
            .overlay(
                Image(systemName: "person.fill")
                    .foregroundColor(.brandPrimary)
            )
    }
}

#Preview {
    EventDetailView(
        event: EventModel(
            eventId: "1",
            title: "SwiftUI Workshop 2025",
            category: "Technology",
            attendanceCount: 45,
            organizerName: "Tech Events Inc.",
            date: "2025-12-18",
            time: "10:00 AM",
            location: "San Francisco Convention Center",
            locationDetails: "Room 305, 3rd Floor",
            imageName: "event1",
            speakers: [],
            userId: "organizer1",
            description: "Join us for an intensive SwiftUI workshop where you'll learn modern iOS development techniques and best practices.",
            tags: ["SwiftUI", "iOS", "Development", "Mobile"]
        )
    )
    .environmentObject(AuthViewModel())
}
