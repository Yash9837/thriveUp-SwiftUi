//
//  MyTicketsView.swift
//  ThriveUp
//
//  View showing all user's registered events and tickets
//

import SwiftUI

struct MyTicketsView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var registrationRepository = RegistrationRepository()
    @StateObject private var eventRepository = EventRepository()
    
    @State private var registrations: [RegistrationModel] = []
    @State private var events: [String: EventModel] = [:] // eventId -> EventModel
    @State private var isLoading = true
    @State private var selectedFilter: TicketFilter = .all
    @State private var selectedTicket: (RegistrationModel, EventModel)?
    @State private var showTicket = false
    
    enum TicketFilter: String, CaseIterable {
        case all = "All"
        case pending = "Pending"
        case confirmed = "Confirmed"
        case cancelled = "Cancelled"
    }
    
    func getStatus(for registration: RegistrationModel) -> String {
        return registration.status?.lowercased() ?? "pending"
    }

    var filteredRegistrations: [RegistrationModel] {
        switch selectedFilter {
        case .all:
            return registrations
        case .pending:
            return registrations.filter { getStatus(for: $0) == "pending" }
        case .confirmed:
            return registrations.filter { getStatus(for: $0) == "confirmed" }
        case .cancelled:
            return registrations.filter { 
                let status = getStatus(for: $0)
                return status == "cancelled" || status == "rejected" 
            }
        }
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Filter Tabs
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(TicketFilter.allCases, id: \.self) { filter in
                            FilterChip(
                                title: filter.rawValue,
                                count: getCount(for: filter),
                                isSelected: selectedFilter == filter
                            ) {
                                withAnimation {
                                    selectedFilter = filter
                                }
                            }
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical, 12)
                .background(Color(.systemBackground))
                
                Divider()
                
                // Tickets List
                if isLoading {
                    Spacer()
                    ProgressView("Loading your tickets...")
                    Spacer()
                } else if filteredRegistrations.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        LazyVStack(spacing: 16) {
                            ForEach(filteredRegistrations) { registration in
                                if let event = events[registration.eventId] {
                                    TicketCard(
                                        registration: registration,
                                        event: event
                                    )
                                    .onTapGesture {
                                        selectedTicket = (registration, event)
                                        showTicket = true
                                    }
                                }
                            }
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("My Tickets")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        Task {
                            await loadTickets()
                        }
                    }) {
                        Image(systemName: "arrow.clockwise")
                    }
                }
            }
            .task {
                await loadTickets()
            }
            .sheet(isPresented: $showTicket) {
                if let (registration, event) = selectedTicket, let ticketId = registration.ticketNumber {
                    EventTicketView(
                        ticketId: ticketId,
                        event: event,
                        userName: registration.userName,
                        userEmail: registration.userEmail
                    )
                }
            }
        }
    }
    
    // MARK: - Empty State
    
    private var emptyState: some View {
        VStack(spacing: 20) {
            Spacer()
            
            Image(systemName: "ticket")
                .font(.system(size: 60))
                .foregroundColor(.gray.opacity(0.5))
            
            Text("No Tickets Yet")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Register for events to see your tickets here")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            
            Spacer()
        }
    }
    
    // MARK: - Load Tickets
    
    private func loadTickets() async {
        guard let userId = authViewModel.currentUser?.id else { return }
        
        isLoading = true
        defer { isLoading = false }
        
        do {
            // Fetch user's registrations
            let userRegistrations = try await registrationRepository.fetchUserRegistrations(userId: userId)
            
            // Fetch event details for each registration
            var eventMap: [String: EventModel] = [:]
            for registration in userRegistrations {
                if let event = try? await eventRepository.fetchEvent(eventId: registration.eventId) {
                    eventMap[registration.eventId] = event
                }
            }
            
            await MainActor.run {
                registrations = userRegistrations.sorted { $0.registeredAt > $1.registeredAt }
                events = eventMap
            }
        } catch {
            print("Error loading tickets: \(error)")
        }
    }
    
    private func getCount(for filter: TicketFilter) -> Int {
        switch filter {
        case .all:
            return registrations.count
        case .confirmed:
            return registrations.filter { getStatus(for: $0) == "confirmed" }.count
        case .pending:
            return registrations.filter { getStatus(for: $0) == "pending" }.count
        case .cancelled:
            return registrations.filter { 
                let status = getStatus(for: $0)
                return status == "cancelled" || status == "rejected" 
            }.count
        }
    }
}

// MARK: - Ticket Card

struct TicketCard: View {
    let registration: RegistrationModel
    let event: EventModel
    
    var computedStatus: String {
        // Strictly use Registration Status from Firebase
        return registration.status?.lowercased() ?? "pending"
    }
    
    var statusColor: Color {
        switch computedStatus {
        case "confirmed":
            return .green
        case "pending":
            return .thriveOrange
        case "cancelled", "rejected":
            return .red
        default:
            return .gray
        }
    }
    
    var statusIcon: String {
        switch computedStatus {
        case "confirmed":
            return "checkmark.circle.fill"
        case "pending":
            return "clock.fill"
        case "cancelled", "rejected":
            return "xmark.circle.fill"
        default:
            return "questionmark.circle.fill"
        }
    }
    
    var body: some View {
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
                            Image(systemName: "photo")
                                .foregroundColor(.secondary)
                        )
                @unknown default:
                    EmptyView()
                }
            }
            .cornerRadius(12)
            
            // Event Info
            VStack(alignment: .leading, spacing: 6) {
                Text(event.title)
                    .font(.system(size: 16, weight: .semibold))
                    .lineLimit(2)
                
                Label(event.date, systemImage: "calendar")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Label(event.location, systemImage: "mappin.circle")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                
                HStack(spacing: 8) {
                    // Status Badge
                    HStack(spacing: 4) {
                        Image(systemName: statusIcon)
                            .font(.system(size: 10))
                        Text(computedStatus.capitalized)
                            .font(.caption2)
                            .fontWeight(.semibold)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(statusColor.opacity(0.2))
                    .foregroundColor(statusColor)
                    .cornerRadius(8)
                    
                    // Ticket Number
                    if let ticketNumber = registration.ticketNumber {
                        Text(ticketNumber)
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }
            
            Spacer()
            
            // View Ticket Arrow
            Image(systemName: "chevron.right")
                .foregroundColor(.secondary)
                .font(.caption)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
    }
}

// MARK: - Filter Chip

struct FilterChip: View {
    let title: String
    let count: Int
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                
                Text("\(count)")
                    .font(.system(size: 12, weight: .semibold))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(isSelected ? Color.white.opacity(0.3) : Color(.systemGray5))
                    .cornerRadius(8)
            }
            .foregroundColor(isSelected ? .white : .primary)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(isSelected ? Color.brandPrimary : Color(.systemGray6))
            .cornerRadius(20)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

#Preview {
    MyTicketsView()
        .environmentObject(AuthViewModel())
}
