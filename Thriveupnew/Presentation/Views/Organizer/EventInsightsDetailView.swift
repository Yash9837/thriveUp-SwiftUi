//
//  EventInsightsDetailView.swift
//  ThriveUp
//
//  Created on 12/13/25.
//

import SwiftUI
import FirebaseFirestore

struct EventInsightsDetailView: View {
    @Environment(\.dismiss) var dismiss
    @StateObject private var repository = RegistrationRepository()
    
    let event: EventModel
    
    @State private var registrations: [RegistrationModel] = []
    @State private var isLoading = true
    @State private var showScanner = false
    
    var totalRegistrations: Int {
        registrations.count
    }
    
    var confirmedAttendees: Int {
        registrations.filter { $0.status == "confirmed" }.count
    }
    
    var pendingRegistrations: Int {
        registrations.filter { $0.status == "pending" }.count
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Event Header
                    eventHeader
                    
                    // Stats Cards
                    statsGrid
                    
                    // Registrations List
                    registrationsList
                }
                .padding()
            }
            .navigationTitle("Event Insights")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        showScanner = true
                    } label: {
                        Label("Scan QR", systemImage: "qrcode.viewfinder")
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .task {
                await loadRegistrations()
            }
            .sheet(isPresented: $showScanner) {
                QRCodeScannerView(event: event)
            }
        }
    }
    
    // MARK: - Event Header
    
    private var eventHeader: some View {
        VStack(spacing: 12) {
            Rectangle()
                .fill(Color(.systemGray5))
                .frame(height: 150)
                .overlay(
                    AsyncImage(url: URL(string: event.imageName)) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(height: 150)
                                .clipped()
                        case .failure, .empty:
                            Image(systemName: "photo")
                                .foregroundColor(.secondary)
                                .font(.largeTitle)
                        @unknown default:
                            EmptyView()
                        }
                    }
                )
                .cornerRadius(12)
            
            Text(event.title)
                .font(.title2)
                .fontWeight(.bold)
                .multilineTextAlignment(.center)
            
            HStack(spacing: 16) {
                Label(event.date, systemImage: "calendar")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                Label(event.location, systemImage: "mappin.circle")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
        }
    }
    
    // MARK: - Stats Grid
    
    private var statsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            EventStatCard(
                title: "Total Registrations",
                value: "\(totalRegistrations)",
                icon: "person.3.fill",
                color: .blue
            )
            
            EventStatCard(
                title: "Confirmed",
                value: "\(confirmedAttendees)",
                icon: "checkmark.circle.fill",
                color: .green
            )
            
            EventStatCard(
                title: "Pending",
                value: "\(pendingRegistrations)",
                icon: "clock.fill",
                color: .orange
            )
            
            EventStatCard(
                title: "Attendance Rate",
                value: totalRegistrations > 0 ? "\(Int((Double(confirmedAttendees) / Double(totalRegistrations)) * 100))%" : "0%",
                icon: "chart.bar.fill",
                color: .purple
            )
        }
    }
    
    // MARK: - Registrations List
    
    private var registrationsList: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Registrations (\(registrations.count))")
                .font(.headline)
                .fontWeight(.semibold)
            
            if isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding()
            } else if registrations.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "person.crop.circle.badge.questionmark")
                        .font(.system(size: 50))
                        .foregroundColor(.secondary)
                    Text("No registrations yet")
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
            } else {
                ForEach(registrations) { registration in
                    RegistrationRow(registration: registration)
                }
            }
        }
    }
    
    private func loadRegistrations() async {
        isLoading = true
        do {
            registrations = try await repository.fetchEventRegistrations(eventId: event.id)
            isLoading = false
        } catch {
            print("Error loading registrations: \(error.localizedDescription)")
            isLoading = false
        }
    }
}

// MARK: - Stat Card (Local)

struct EventStatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
            
            Text(value)
                .font(.title)
                .fontWeight(.bold)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(color.opacity(0.1))
        .cornerRadius(12)
    }
}

// MARK: - Registration Row

struct RegistrationRow: View {
    let registration: RegistrationModel
    
    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(statusColor.opacity(0.2))
                .frame(width: 40, height: 40)
                .overlay(
                    Image(systemName: statusIcon)
                        .foregroundColor(statusColor)
                )
            
            VStack(alignment: .leading, spacing: 4) {
                Text(registration.userName)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                
                Text(registration.userEmail)
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Text(registrationDate)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Text((registration.status ?? "pending").capitalized)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(statusColor)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(statusColor.opacity(0.1))
                .cornerRadius(8)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    private var statusColor: Color {
        switch registration.status {
        case "confirmed": return .green
        case "pending": return .orange
        case "cancelled": return .red
        default: return .gray
        }
    }
    
    private var statusIcon: String {
        switch registration.status {
        case "confirmed": return "checkmark.circle.fill"
        case "pending": return "clock.fill"
        case "cancelled": return "xmark.circle.fill"
        default: return "person.fill"
        }
    }
    
    private var registrationDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: registration.registeredAt)
    }
}

#Preview {
    EventInsightsDetailView(
        event: EventModel(
            eventId: "1",
            title: "SwiftUI Workshop",
            category: "Tech and Innovation",
            attendanceCount: 45,
            organizerName: "Tech Events",
            date: "Dec 25, 2025",
            time: "10:00 AM",
            location: "Tech Hub",
            imageName: "event1"
        )
    )
}
