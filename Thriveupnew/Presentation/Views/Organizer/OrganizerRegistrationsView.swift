//
//  OrganizerRegistrationsView.swift
//  ThriveUp
//
//  Consolidated view of all registrations across all events posted by the organizer
//

import SwiftUI

struct OrganizerRegistrationsView: View {
    @StateObject private var eventRepository = EventRepository()
    @StateObject private var registrationRepository = RegistrationRepository()
    @EnvironmentObject var authViewModel: AuthViewModel
    
    @State private var allRegistrations: [RegistrationModel] = []
    @State private var filteredRegistrations: [RegistrationModel] = []
    @State private var isLoading = false
    @State private var selectedFilter: RegistrationFilter = .all
    @State private var searchText = ""
    
    enum RegistrationFilter: String, CaseIterable {
        case all = "All"
        case pending = "Pending"
        case confirmed = "Confirmed"
        case cancelled = "Cancelled"
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Filter Tabs
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(RegistrationFilter.allCases, id: \.self) { filter in
                            FilterButton(
                                title: filter.rawValue,
                                count: getCount(for: filter),
                                isSelected: selectedFilter == filter
                            ) {
                                withAnimation {
                                    selectedFilter = filter
                                    applyFilters()
                                }
                            }
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical, 12)
                .background(Color(.systemBackground))
                
                Divider()
                
                // Search Bar
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.gray)
                    
                    TextField("Search by name or email...", text: $searchText)
                        .textFieldStyle(PlainTextFieldStyle())
                        .onChange(of: searchText) { _ in
                            applyFilters()
                        }
                    
                    if !searchText.isEmpty {
                        Button(action: {
                            searchText = ""
                        }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.gray)
                        }
                    }
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(10)
                .padding(.horizontal)
                .padding(.top, 8)
                
                // Registrations List
                if isLoading {
                    Spacer()
                    ProgressView("Loading registrations...")
                    Spacer()
                } else if filteredRegistrations.isEmpty {
                    Spacer()
                    EmptyStateView(
                        icon: "person.crop.circle.badge.questionmark",
                        title: searchText.isEmpty ? "No Registrations" : "No Results",
                        message: searchText.isEmpty ? "No one has registered for your events yet." : "Try adjusting your search or filters."
                    )
                    Spacer()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(filteredRegistrations) { registration in
                                RegistrationRowView(registration: registration)
                                    .onTapGesture {
                                        // Could navigate to detailed view or event
                                    }
                            }
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("All Registrations")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        Task {
                            await loadRegistrations()
                        }
                    }) {
                        Image(systemName: "arrow.clockwise")
                    }
                }
            }
            .task {
                await loadRegistrations()
            }
        }
    }
    
    private func loadRegistrations() async {
        guard let userId = authViewModel.currentUser?.id else { return }
        
        isLoading = true
        defer { isLoading = false }
        
        do {
            // Fetch all events by this organizer
            let events = try await eventRepository.fetchEventsByOrganizer(userId: userId)
            
            // Fetch registrations for all events
            var registrations: [RegistrationModel] = []
            for event in events {
                let eventRegistrations = try await registrationRepository.fetchEventRegistrations(eventId: event.id)
                registrations.append(contentsOf: eventRegistrations)
            }
            
            await MainActor.run {
                allRegistrations = registrations.sorted { $0.registeredAt > $1.registeredAt }
                applyFilters()
            }
        } catch {
            print("Error loading registrations: \(error)")
        }
    }
    
    private func applyFilters() {
        var results = allRegistrations
        
        // Apply status filter
        if selectedFilter != .all {
            results = results.filter { $0.status == selectedFilter.rawValue.lowercased() }
        }
        
        // Apply search filter
        if !searchText.isEmpty {
            results = results.filter {
                $0.userName.localizedCaseInsensitiveContains(searchText) ||
                $0.userEmail.localizedCaseInsensitiveContains(searchText)
            }
        }
        
        filteredRegistrations = results
    }
    
    private func getCount(for filter: RegistrationFilter) -> Int {
        switch filter {
        case .all:
            return allRegistrations.count
        case .pending:
            return allRegistrations.filter { $0.status == "pending" }.count
        case .confirmed:
            return allRegistrations.filter { $0.status == "confirmed" }.count
        case .cancelled:
            return allRegistrations.filter { $0.status == "cancelled" }.count
        }
    }
}

// MARK: - Filter Button
struct FilterButton: View {
    let title: String
    let count: Int
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Text(title)
                    .font(.system(size: 15, weight: .medium))
                
                Text("\(count)")
                    .font(.system(size: 13, weight: .semibold))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(isSelected ? Color.white.opacity(0.3) : Color(.systemGray5))
                    .cornerRadius(8)
            }
            .foregroundColor(isSelected ? .white : .primary)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(isSelected ? Color.brandPrimary : Color(.systemGray6))
            .cornerRadius(20)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Registration Row View
struct RegistrationRowView: View {
    let registration: RegistrationModel
    
    var statusColor: Color {
        switch registration.status ?? "pending" {
        case "confirmed":
            return .green
        case "pending":
            return .orange
        case "cancelled":
            return .red
        default:
            return .gray
        }
    }
    
    var body: some View {
        HStack(spacing: 12) {
            // User Avatar
            Circle()
                .fill(Color.brandPrimary.opacity(0.2))
                .frame(width: 50, height: 50)
                .overlay(
                    Text(registration.userName.prefix(1).uppercased())
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(.brandPrimary)
                )
            
            VStack(alignment: .leading, spacing: 4) {
                Text(registration.userName)
                    .font(.system(size: 16, weight: .semibold))
                
                Text(registration.userEmail)
                    .font(.system(size: 14))
                    .foregroundColor(.gray)
                
                Text("Registered: \(registration.registeredAt.formatted(date: .abbreviated, time: .shortened))")
                    .font(.system(size: 12))
                    .foregroundColor(.gray)
            }
            
            Spacer()
            
            // Status Badge
            Text((registration.status ?? "pending").capitalized)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(statusColor)
                .cornerRadius(12)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
    }
}

// MARK: - Empty State View
struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String
    
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 60))
                .foregroundColor(.gray.opacity(0.5))
            
            Text(title)
                .font(.system(size: 20, weight: .semibold))
                .foregroundColor(.primary)
            
            Text(message)
                .font(.system(size: 15))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .padding()
    }
}
