//
//  MyRegisteredEventsView.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import SwiftUI
import CoreImage.CIFilterBuiltins

// Helper struct to pair data
struct EventRegistrationPair: Identifiable {
    let id = UUID()
    let event: EventModel
    let registration: RegistrationModel
}

struct MyRegisteredEventsView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @Environment(\.dismiss) var dismiss
    
    // Repositories
    @StateObject private var registrationRepository = RegistrationRepository()
    @StateObject private var eventRepository = EventRepository()
    
    // Data State
    @State private var registrationPairs: [EventRegistrationPair] = []
    @State private var isLoading = true
    
    // Filter State
    @State private var selectedFilter: TicketStatusFilter = .all
    
    enum TicketStatusFilter: String, CaseIterable {
        case all = "All"
        case pending = "Pending"
        case confirmed = "Confirmed"
        case cancelled = "Cancelled"
    }
    
    var filteredPairs: [EventRegistrationPair] {
        switch selectedFilter {
        case .all:
            return registrationPairs
        case .pending:
            return registrationPairs.filter { $0.registration.status == "pending" }
        case .confirmed:
            return registrationPairs.filter { $0.registration.status == "confirmed" }
        case .cancelled:
            return registrationPairs.filter { 
                $0.registration.status == "cancelled" || $0.registration.status == "rejected" 
            }
        }
    }
    
    // Navigation State
    @State private var selectedPair: EventRegistrationPair?
    
    // Animation State
    @State private var animateBlob = false
    
    // QR Code Context
    private let context = CIContext()
    private let filter = CIFilter.qrCodeGenerator()
    
    var body: some View {
        ZStack {
            // MARK: - Background
            Color(uiColor: .systemGroupedBackground)
                .ignoresSafeArea()
            
            // "District" Blob
            GeometryReader { proxy in
                Circle()
                    .fill(Color.blue.opacity(0.1)) // Blue for Events
                    .frame(width: 350, height: 350)
                    .blur(radius: 90)
                    .offset(x: -100, y: proxy.size.height - 250)
                    .opacity(animateBlob ? 0.8 : 0.5)
            }
            .ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 0) {
                    // MARK: - 1. Professional Header
                    HStack(alignment: .center) {
                        Text("Your Tickets")
                            .font(.system(size: 32, weight: .black))
                            .foregroundStyle(Color.primary)
                        
                        Spacer()
                        
                        // Close Button
                        Button {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                dismiss()
                            }
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 36, height: 36)
                                .background(Color.black.opacity(0.85))
                                .clipShape(Circle())
                        }
                        .buttonStyle(ScaleButtonStyle())
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 20)
                    .padding(.bottom, 20)
                    
                    // MARK: - Premium Filter Row
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(TicketStatusFilter.allCases, id: \.self) { filterOption in
                                Button {
                                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                                        selectedFilter = filterOption
                                    }
                                } label: {
                                    HStack(spacing: 6) {
                                        // Status indicator dot
                                        Circle()
                                            .fill(getStatusColor(for: filterOption))
                                            .frame(width: 6, height: 6)
                                        
                                        Text(filterOption.rawValue)
                                            .font(.system(size: 13, weight: .medium, design: .rounded))
                                        
                                        // Count badge
                                        Text("\(getCount(for: filterOption))")
                                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                                            .padding(.horizontal, 5)
                                            .padding(.vertical, 2)
                                            .background(
                                                Capsule()
                                                    .fill(selectedFilter == filterOption ? Color.white.opacity(0.25) : Color(.systemGray5))
                                            )
                                    }
                                    .foregroundColor(selectedFilter == filterOption ? .white : .primary)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(
                                        Capsule()
                                            .fill(selectedFilter == filterOption ? Color.black : Color(uiColor: .systemBackground))
                                            .shadow(color: Color.black.opacity(selectedFilter == filterOption ? 0.15 : 0.05), radius: 4, x: 0, y: 2)
                                    )
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                        .padding(.horizontal, 24)
                    }
                    .padding(.bottom, 20)
                    
                    // MARK: - 2. Content
                    if isLoading {
                        QuirkyLoadingView()
                            .frame(height: 300)
                    } else if registrationPairs.isEmpty {
                        VStack(spacing: 16) {
                            Image(systemName: "ticket")
                                .font(.system(size: 50))
                                .foregroundStyle(.tertiary)
                            Text("No Tickets Yet")
                                .font(.system(size: 20, weight: .bold, design: .rounded))
                                .foregroundStyle(.secondary)
                        }
                        .padding(.top, 50)
                    } else if filteredPairs.isEmpty {
                        VStack(spacing: 16) {
                            Image(systemName: "ticket")
                                .font(.system(size: 50))
                                .foregroundStyle(.tertiary)
                            Text("No \(selectedFilter.rawValue) Tickets")
                                .font(.system(size: 20, weight: .bold, design: .rounded))
                                .foregroundStyle(.secondary)
                        }
                        .padding(.top, 50)
                    } else {
                        VStack(spacing: 20) {
                            ForEach(filteredPairs) { pair in
                                Button {
                                    selectedPair = pair
                                } label: {
                                    DistrictEventTicket(
                                        eventName: pair.event.title,
                                        date: formatDate(pair.event.date),
                                        location: pair.event.location,
                                        status: pair.registration.status?.capitalized ?? "Confirmed",
                                        eventImageName: pair.event.imageName
                                    )
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                        .padding(.horizontal, 24)
                        .padding(.bottom, 40)
                    }
                }
            }
            .scrollIndicators(.hidden)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 4).repeatForever(autoreverses: true)) {
                animateBlob = true
            }
            Task {
                await fetchRegisteredEvents()
            }
        }
        .sheet(item: $selectedPair) { pair in
            RegisteredEventDetailView(registration: pair.registration, event: pair.event)
        }
    }
    
    // MARK: - Data Fetching
    
    private func fetchRegisteredEvents() async {
        guard let userId = authViewModel.currentUser?.id else {
            isLoading = false
            return
        }
        
        do {
            // 1. Fetch Registrations
            let registrations = try await registrationRepository.fetchUserRegistrations(userId: userId)
            
            // 2. Fetch Events & Create Pairs
            var fetchedPairs: [EventRegistrationPair] = []
            
            for registration in registrations {
                if let event = try await eventRepository.fetchEvent(eventId: registration.eventId) {
                    fetchedPairs.append(EventRegistrationPair(event: event, registration: registration))
                }
            }
            
            // Update State
            await MainActor.run {
                self.registrationPairs = fetchedPairs
                self.isLoading = false
            }
            
        } catch {
            print("Error fetching events: \(error)")
            await MainActor.run {
                self.isLoading = false
            }
        }
    }
    
    // MARK: - Helpers
    
    private func formatDate(_ dateString: String) -> String {
        return dateString
    }
    
    private func getCount(for filter: TicketStatusFilter) -> Int {
        switch filter {
        case .all:
            return registrationPairs.count
        case .pending:
            return registrationPairs.filter { $0.registration.status == "pending" }.count
        case .confirmed:
            return registrationPairs.filter { $0.registration.status == "confirmed" }.count
        case .cancelled:
            return registrationPairs.filter { 
                $0.registration.status == "cancelled" || $0.registration.status == "rejected" 
            }.count
        }
    }
    
    private func getStatusColor(for filter: TicketStatusFilter) -> Color {
        switch filter {
        case .all:
            return .blue
        case .pending:
            return .thriveOrange
        case .confirmed:
            return .green
        case .cancelled:
            return .red
        }
    }
    
    // Generic QR Generator (Kept if needed for other uses, though removed from Ticket view)
    private func generateQRCode(from string: String) -> UIImage? {
        let data = string.data(using: .utf8)
        filter.setValue(data, forKey: "inputMessage")
        filter.setValue("H", forKey: "inputCorrectionLevel") // High error correction
        
        if let outputImage = filter.outputImage {
             // Scale up the low-res QR image
            let transform = CGAffineTransform(scaleX: 10, y: 10)
            let scaledImage = outputImage.transformed(by: transform)
            
            if let cgImage = context.createCGImage(scaledImage, from: scaledImage.extent) {
                return UIImage(cgImage: cgImage)
            }
        }
        return nil
    }
}

// MARK: - District Components

struct DistrictEventTicket: View {
    let eventName: String
    let date: String
    let location: String
    let status: String
    let eventImageName: String?
    
    var statusColor: Color {
        switch status.lowercased() {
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
    
    var body: some View {
        ZStack {
            // Shadow Layer - Subtler
            DistrictTicketShape()
                .fill(Color.black.opacity(0.04)) // Reduced shadow opacity
                .offset(y: 4)
                .blur(radius: 4)
            
            // Ticket Base
            DistrictTicketShape()
                .fill(Color(uiColor: .systemBackground))
            
            // Content
            HStack(spacing: 0) {
                // Left: Info
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("ADMIT ONE")
                            .font(.system(size: 11, weight: .semibold, design: .default))
                            .tracking(1)
                            .foregroundStyle(.secondary)
                        
                        Spacer()
                        
                        Circle().fill(statusColor).frame(width: 6, height: 6)
                        Text(status.uppercased())
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(statusColor)
                    }
                    
                    Spacer()
                    
                    Text(eventName)
                        .font(.system(size: 22, weight: .bold, design: .rounded)) // Professional Bold
                        .lineLimit(2)
                        .minimumScaleFactor(0.9)
                        .multilineTextAlignment(.leading)
                    
                    HStack(spacing: 12) {
                        Label(date, systemImage: "calendar")
                        Label(location, systemImage: "mappin.circle.fill")
                    }
                    .font(.system(size: 13, weight: .medium, design: .default))
                    .foregroundStyle(.secondary)
                }
                .padding(20)
                
                // Divider Line (Dashed) - Thinner and subtler
                Line()
                    .stroke(style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                    .fill(Color(uiColor: .systemGray4))
                    .frame(width: 1)
                    .padding(.vertical, 16)
                
                // Right: Image Stub (Replaces QR)
                VStack(alignment: .center, spacing: 12) {
                    if let imageName = eventImageName, let url = URL(string: imageName) {
                        AsyncImage(url: url) { image in
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        } placeholder: {
                            Color.gray.opacity(0.1)
                        }
                        .frame(width: 50, height: 50)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    } else {
                        Image(systemName: "photo")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 30, height: 30) // Smaller placeholder
                            .foregroundStyle(Color.gray.opacity(0.5))
                            .frame(width: 50, height: 50)
                            .background(Color.gray.opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    
                    Text("DETAILS")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .tracking(1)
                }
                .frame(width: 90) // Slightly narrower stub
                .padding(.vertical, 20)
            }
        }
        .frame(height: 160) // Slightly more compact height
    }
}

// Custom Ticket Shape with Perforations
struct DistrictTicketShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        
        let cornerRadius: CGFloat = 16 // More standard corner radius
        let holeRadius: CGFloat = 8 // Smaller notches
        let stubWidth: CGFloat = 90
        
        // Start top left
        path.move(to: CGPoint(x: rect.minX + cornerRadius, y: rect.minY))
        
        // Top Edge
        path.addLine(to: CGPoint(x: rect.maxX - stubWidth - holeRadius, y: rect.minY))
        
        // Top Notch (Half Circle)
        path.addArc(center: CGPoint(x: rect.maxX - stubWidth, y: rect.minY),
                    radius: holeRadius,
                    startAngle: .degrees(180),
                    endAngle: .degrees(0),
                    clockwise: true)
        
        path.addLine(to: CGPoint(x: rect.maxX - cornerRadius, y: rect.minY))
        
        // Top Right Corner
        path.addArc(center: CGPoint(x: rect.maxX - cornerRadius, y: rect.minY + cornerRadius),
                    radius: cornerRadius,
                    startAngle: .degrees(-90),
                    endAngle: .degrees(0),
                    clockwise: false)
        
        // Right Edge
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - cornerRadius))
        
        // Bottom Right Corner
        path.addArc(center: CGPoint(x: rect.maxX - cornerRadius, y: rect.maxY - cornerRadius),
                    radius: cornerRadius,
                    startAngle: .degrees(0),
                    endAngle: .degrees(90),
                    clockwise: false)
        
        // Bottom Edge
        path.addLine(to: CGPoint(x: rect.maxX - stubWidth + holeRadius, y: rect.maxY))
        
        // Bottom Notch
        path.addArc(center: CGPoint(x: rect.maxX - stubWidth, y: rect.maxY),
                    radius: holeRadius,
                    startAngle: .degrees(0),
                    endAngle: .degrees(180),
                    clockwise: true)
        
        path.addLine(to: CGPoint(x: rect.minX + cornerRadius, y: rect.maxY))
        
        // Bottom Left Corner
        path.addArc(center: CGPoint(x: rect.minX + cornerRadius, y: rect.maxY - cornerRadius),
                    radius: cornerRadius,
                    startAngle: .degrees(90),
                    endAngle: .degrees(180),
                    clockwise: false)
        
        // Left Edge
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + cornerRadius))
        
        // Top Left Corner
        path.addArc(center: CGPoint(x: rect.minX + cornerRadius, y: rect.minY + cornerRadius),
                    radius: cornerRadius,
                    startAngle: .degrees(180),
                    endAngle: .degrees(270),
                    clockwise: false)
        
        return path
    }
}

// Dash Line Helper
struct Line: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: 0))
        path.addLine(to: CGPoint(x: 0, y: rect.height))
        return path
    }
}
