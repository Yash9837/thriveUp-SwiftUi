//
//  MyRegisteredEventsView.swift
//  ThriveUp
//
//  View showing all events user has registered for with QR codes
//

import SwiftUI

struct MyRegisteredEventsView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var registrationRepository = RegistrationRepository()
    @StateObject private var eventRepository = EventRepository()
    
    @State private var registrations: [RegistrationModel] = []
    @State private var events: [String: EventModel] = [:] // eventId -> EventModel
    @State private var isLoading = true
    @State private var selectedRegistration: RegistrationModel?
    @State private var selectedEvent: EventModel?
    @State private var showDetails = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                if isLoading {
                    VStack(spacing: 16) {
                        ProgressView()
                            .scaleEffect(1.5)
                        Text("Loading your registrations...")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                } else if registrations.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        LazyVStack(spacing: 16) {
                            ForEach(registrations) { registration in
                                if let event = events[registration.eventId] {
                                    RegisteredEventCard(
                                        registration: registration,
                                        event: event,
                                        onTap: {
                                            selectedRegistration = registration
                                            selectedEvent = event
                                            showDetails = true
                                        }
                                    )
                                }
                            }
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("My Registrations")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showDetails) {
                if let registration = selectedRegistration,
                   let event = selectedEvent {
                    RegisteredEventDetailView(
                        registration: registration,
                        event: event
                    )
                }
            }
            .task {
                await loadRegistrations()
            }
        }
    }
    
    // MARK: - Empty State
    
    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "calendar.badge.exclamationmark")
                .font(.system(size: 64))
                .foregroundColor(.gray)
            
            Text("No Registrations Yet")
                .font(.title2)
                .fontWeight(.bold)
            
            Text("Events you register for will appear here")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            
            Button {
                dismiss()
            } label: {
                Text("Discover Events")
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(Color.brandPrimary)
                    .cornerRadius(12)
            }
            .padding(.top, 8)
        }
    }
    
    // MARK: - Load Registrations
    
    private func loadRegistrations() async {
        guard let userId = authViewModel.currentUser?.id else {
            await MainActor.run {
                isLoading = false
            }
            return
        }
        
        do {
            // Fetch user's registrations
            let fetchedRegistrations = try await registrationRepository.fetchUserRegistrations(userId: userId)
            
            // Fetch event details for each registration
            var eventDict: [String: EventModel] = [:]
            for registration in fetchedRegistrations {
                if let event = try? await eventRepository.fetchEvent(eventId: registration.eventId) {
                    eventDict[registration.eventId] = event
                }
            }
            
            await MainActor.run {
                registrations = fetchedRegistrations
                events = eventDict
                isLoading = false
            }
            
            print("✅ Loaded \\(fetchedRegistrations.count) registrations with event details")
        } catch {
            print("❌ Error loading registrations: \\(error.localizedDescription)")
            await MainActor.run {
                isLoading = false
            }
        }
    }
}

// MARK: - Registered Event Card

struct RegisteredEventCard: View {
    let registration: RegistrationModel
    let event: EventModel
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 16) {
                // Event Image
                AsyncImage(url: URL(string: event.imageName)) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: 80, height: 80)
                            .clipped()
                    case .failure, .empty:
                        Rectangle()
                            .fill(Color(.systemGray5))
                            .frame(width: 80, height: 80)
                            .overlay(
                                Image(systemName: "calendar")
                                    .foregroundColor(.secondary)
                            )
                    @unknown default:
                        EmptyView()
                    }
                }
                .cornerRadius(12)
                
                // Event Details
                VStack(alignment: .leading, spacing: 6) {
                    Text(event.title)
                        .font(.headline)
                        .foregroundColor(.primary)
                        .lineLimit(2)
                    
                    Label(event.date, systemImage: "calendar")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Label(event.location, systemImage: "mappin.circle.fill")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                    
                    // Status Badge
                    HStack(spacing: 4) {
                        Circle()
                            .fill(statusColor)
                            .frame(width: 8, height: 8)
                        
                        Text(statusText)
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(statusColor)
                    }
                    .padding(.top, 2)
                }
                
                Spacer()
                
                // QR Code Icon
                VStack {
                    Image(systemName: "qrcode")
                        .font(.title2)
                        .foregroundColor(.brandPrimary)
                    
                    Spacer()
                }
            }
            .padding()
            .background(Color(.systemBackground))
            .cornerRadius(16)
            .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    // MARK: - Status Helpers
    
    private var statusColor: Color {
        switch registration.status?.lowercased() {
        case "confirmed", "approved":
            return .green
        case "pending":
            return .orange
        case "cancelled", "rejected":
            return .red
        default:
            return .gray
        }
    }
    
    private var statusText: String {
        switch registration.status?.lowercased() {
        case "confirmed", "approved":
            return "Confirmed"
        case "pending":
            return "Pending"
        case "cancelled", "rejected":
            return "Cancelled"
        default:
            return "Unknown"
        }
    }
}
