//
//  OrganizerInsightsView.swift
//  ThriveUp
//
//  Overall analytics dashboard for organizer showing aggregate stats across all events
//

import SwiftUI
import Charts

struct OrganizerInsightsView: View {
    @StateObject private var eventRepository = EventRepository()
    @StateObject private var registrationRepository = RegistrationRepository()
    @EnvironmentObject var authViewModel: AuthViewModel
    
    @State private var totalEvents = 0
    @State private var totalRegistrations = 0
    @State private var totalConfirmed = 0
    @State private var totalPending = 0
    @State private var totalAttendance = 0
    @State private var isLoading = false
    @State private var eventStats: [EventStats] = []
    @State private var recentRegistrations: [RegistrationModel] = []
    
    struct EventStats: Identifiable {
        let id = UUID()
        let eventName: String
        let registrations: Int
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    if isLoading {
                        ProgressView("Loading insights...")
                            .padding()
                    } else {
                        // Summary Cards
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                            StatCard(
                                title: "Total Events",
                                value: "\(totalEvents)",
                                icon: "calendar",
                                color: .blue
                            )
                            
                            StatCard(
                                title: "Total Registrations",
                                value: "\(totalRegistrations)",
                                icon: "person.2.fill",
                                color: .green
                            )
                            
                            StatCard(
                                title: "Confirmed",
                                value: "\(totalConfirmed)",
                                icon: "checkmark.circle.fill",
                                color: .green
                            )
                            
                            StatCard(
                                title: "Pending",
                                value: "\(totalPending)",
                                icon: "clock.fill",
                                color: .orange
                            )
                        }
                        .padding(.horizontal)
                        
                        // Attendance Rate
                        if totalRegistrations > 0 {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Overall Attendance")
                                    .font(.system(size: 18, weight: .semibold))
                                
                                HStack {
                                    Text("\(totalAttendance)")
                                        .font(.system(size: 32, weight: .bold))
                                        .foregroundColor(.brandPrimary)
                                    
                                    Text("total attendees")
                                        .foregroundColor(.gray)
                                    
                                    Spacer()
                                }
                                
                                ProgressView(value: Double(totalAttendance), total: Double(totalRegistrations))
                                    .tint(.brandPrimary)
                                
                                Text("\(Int((Double(totalAttendance) / Double(totalRegistrations)) * 100))% of total registrations")
                                    .font(.system(size: 14))
                                    .foregroundColor(.gray)
                            }
                            .padding()
                            .background(Color(.systemBackground))
                            .cornerRadius(12)
                            .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
                            .padding(.horizontal)
                        }
                        
                        // Event Performance Chart
                        if !eventStats.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Event Performance")
                                    .font(.system(size: 18, weight: .semibold))
                                    .padding(.horizontal)
                                
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 16) {
                                        ForEach(eventStats) { stat in
                                            VStack(spacing: 8) {
                                                Text("\(stat.registrations)")
                                                    .font(.system(size: 24, weight: .bold))
                                                    .foregroundColor(.brandPrimary)
                                                
                                                Rectangle()
                                                    .fill(Color.brandPrimary.opacity(0.3))
                                                    .frame(width: 60, height: CGFloat(stat.registrations) * 5)
                                                    .cornerRadius(8)
                                                
                                                Text(stat.eventName)
                                                    .font(.system(size: 12))
                                                    .foregroundColor(.gray)
                                                    .frame(width: 80)
                                                    .lineLimit(2)
                                                    .multilineTextAlignment(.center)
                                            }
                                        }
                                    }
                                    .padding(.horizontal)
                                }
                                .frame(height: 250)
                            }
                            .padding(.vertical)
                            .background(Color(.systemBackground))
                            .cornerRadius(12)
                            .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
                            .padding(.horizontal)
                        }
                        
                        // Recent Registrations
                        if !recentRegistrations.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    Text("Recent Registrations")
                                        .font(.system(size: 18, weight: .semibold))
                                    
                                    Spacer()
                                    
                                    Text("Last 10")
                                        .font(.system(size: 14))
                                        .foregroundColor(.gray)
                                }
                                .padding(.horizontal)
                                
                                VStack(spacing: 10) {
                                    ForEach(recentRegistrations.prefix(10)) { registration in
                                        HStack(spacing: 12) {
                                            Circle()
                                                .fill(Color.brandPrimary.opacity(0.2))
                                                .frame(width: 40, height: 40)
                                                .overlay(
                                                    Text(registration.userName.prefix(1).uppercased())
                                                        .font(.system(size: 16, weight: .semibold))
                                                        .foregroundColor(.brandPrimary)
                                                )
                                            
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(registration.userName)
                                                    .font(.system(size: 15, weight: .medium))
                                                
                                                Text(registration.registeredAt.formatted(date: .abbreviated, time: .shortened))
                                                    .font(.system(size: 12))
                                                    .foregroundColor(.gray)
                                            }
                                            
                                            Spacer()
                                            
                                            Text(registration.status.capitalized)
                                                .font(.system(size: 11, weight: .semibold))
                                                .foregroundColor(.white)
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 4)
                                                .background(registration.status == "confirmed" ? Color.green : Color.orange)
                                                .cornerRadius(8)
                                        }
                                        .padding(.horizontal)
                                        
                                        if registration.id != recentRegistrations.prefix(10).last?.id {
                                            Divider()
                                        }
                                    }
                                }
                                .padding(.vertical, 8)
                                .background(Color(.systemBackground))
                                .cornerRadius(12)
                                .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
                            }
                            .padding(.horizontal)
                        }
                        
                        // Empty State
                        if totalEvents == 0 {
                            VStack(spacing: 16) {
                                Image(systemName: "chart.bar.xaxis")
                                    .font(.system(size: 60))
                                    .foregroundColor(.gray.opacity(0.5))
                                
                                Text("No Data Yet")
                                    .font(.system(size: 20, weight: .semibold))
                                
                                Text("Start posting events to see your insights!")
                                    .font(.system(size: 15))
                                    .foregroundColor(.gray)
                                    .multilineTextAlignment(.center)
                            }
                            .padding(40)
                        }
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle("Insights")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        Task {
                            await loadInsights()
                        }
                    }) {
                        Image(systemName: "arrow.clockwise")
                    }
                }
            }
            .task {
                await loadInsights()
            }
        }
    }
    
    @MainActor
    private func loadInsights() async {
        guard let userId = authViewModel.currentUser?.id else { return }
        
        isLoading = true
        defer { isLoading = false }
        
        do {
            // Fetch all events by this organizer
            let events = try await eventRepository.fetchEventsByOrganizer(userId: userId)
            totalEvents = events.count
            
            // Calculate total attendance
            totalAttendance = events.reduce(0) { $0 + $1.attendanceCount }
            
            // Fetch all registrations and calculate stats
            var allRegistrations: [RegistrationModel] = []
            var stats: [EventStats] = []
            
            for event in events {
                let eventRegistrations = try await registrationRepository.fetchEventRegistrations(eventId: event.id)
                allRegistrations.append(contentsOf: eventRegistrations)
                
                stats.append(EventStats(
                    eventName: event.title,
                    registrations: eventRegistrations.count
                ))
            }
            
            totalRegistrations = allRegistrations.count
            totalConfirmed = allRegistrations.filter { $0.status == "confirmed" }.count
            totalPending = allRegistrations.filter { $0.status == "pending" }.count
            
            // Sort event stats by registrations
            eventStats = stats.sorted { $0.registrations > $1.registrations }
            
            // Get recent registrations
            recentRegistrations = allRegistrations.sorted { $0.registeredAt > $1.registeredAt }
            
        } catch {
            print("Error loading insights: \(error)")
        }
    }
}

// MARK: - Stat Card
struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 20))
                    .foregroundColor(color)
                
                Spacer()
            }
            
            Text(value)
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(.primary)
            
            Text(title)
                .font(.system(size: 14))
                .foregroundColor(.gray)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
    }
}
