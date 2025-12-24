//
//  EventInsightsDetailView.swift
//  ThriveUp
//
//  Premium Bento Grid Design (EventDetailView Inspired)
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
    @State private var animateEntry = false
    @State private var scrollOffset: CGFloat = 0
    
    var totalRegistrations: Int { registrations.count }
    var confirmedAttendees: Int { registrations.filter { $0.status == "confirmed" }.count }
    var pendingRegistrations: Int { registrations.filter { $0.status == "pending" }.count }
    var rate: Int { totalRegistrations > 0 ? Int((Double(confirmedAttendees) / Double(totalRegistrations)) * 100) : 0 }
    
    var body: some View {
        ZStack {
            // MARK: - Canvas Background
            Color(uiColor: .systemGroupedBackground)
                .ignoresSafeArea()
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    
                    // MARK: - 1. Immersive Hero (Like EventDetailView)
                    ZStack(alignment: .bottomLeading) {
                        Color.white
                        
                        // Image
                        GeometryReader { geo in
                            if let url = URL(string: event.imageName) {
                                AsyncImage(url: url) { image in
                                    image.resizable()
                                        .aspectRatio(contentMode: .fill)
                                        .frame(width: geo.size.width, height: geo.size.height)
                                        .clipped()
                                } placeholder: {
                                    Rectangle().fill(Color.gray.opacity(0.1))
                                }
                            } else {
                                Rectangle().fill(Color.gray.opacity(0.1))
                            }
                        }
                        
                        // Deep Gradient
                        LinearGradient(colors: [.black.opacity(0.8), .clear], startPoint: .bottom, endPoint: .center)
                        
                        // Event Info Overlay
                        VStack(alignment: .leading, spacing: 8) {
                            Text("INSIGHTS")
                                .font(.system(size: 12, weight: .heavy))
                                .tracking(1)
                                .foregroundStyle(Color.thriveOrange)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.black.opacity(0.6))
                                .clipShape(Capsule())
                            
                            Text(event.title)
                                .font(.system(size: 32, weight: .black))
                                .foregroundStyle(.white)
                                .lineLimit(2)
                                .shadow(color: .black.opacity(0.3), radius: 10, x: 0, y: 5)
                            
                            HStack {
                                Image(systemName: "mappin.and.ellipse")
                                    .foregroundStyle(.white.opacity(0.9))
                                Text(event.location)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(.white.opacity(0.95))
                            }
                        }
                        .padding(24)
                        .padding(.bottom, 20)
                    }
                    .frame(height: 350)
                    .overlay(alignment: .topTrailing) {
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundStyle(.primary)
                                .frame(width: 36, height: 36)
                                .background(.thinMaterial)
                                .clipShape(Circle())
                                .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: 5)
                        }
                        .padding(.trailing, 20)
                        .padding(.top, 60)
                    }
                    
                    // MARK: - 2. Bento Content
                    VStack(spacing: 24) {
                        
                        // MARK: - Bento Stats Grid (Asymmetric)
                        HStack(spacing: 14) {
                            // LEFT: Main Registrations Card
                            ZStack(alignment: .bottomLeading) {
                                // Background icon
                                GeometryReader { geo in
                                    Image(systemName: "person.3.fill")
                                        .font(.system(size: 50))
                                        .foregroundStyle(.white.opacity(0.15))
                                        .offset(x: geo.size.width - 70, y: 15)
                                }
                                
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("\(totalRegistrations)")
                                        .font(.system(size: 42, weight: .black))
                                        .foregroundStyle(.white)
                                    
                                    Text("REGISTERED")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundStyle(.white.opacity(0.8))
                                }
                                .padding(18)
                            }
                            .frame(height: 190)
                            .background(
                                LinearGradient(colors: [.thriveOrange, .thriveOrange.opacity(0.85)], startPoint: .topLeading, endPoint: .bottomTrailing)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 24))
                            .shadow(color: .thriveOrange.opacity(0.3), radius: 8, x: 0, y: 4)
                            
                            // RIGHT: 2 Stacked Cards
                            VStack(spacing: 10) {
                                BentoStatCard(
                                    value: "\(confirmedAttendees)",
                                    label: "CHECKED IN",
                                    icon: "checkmark.circle.fill",
                                    bgColor: .green,
                                    textColor: .white,
                                    height: 90,
                                    isQuirky: false
                                )
                                
                                BentoStatCard(
                                    value: "\(pendingRegistrations)",
                                    label: "PENDING",
                                    icon: "clock.fill",
                                    bgColor: .blue,
                                    textColor: .white,
                                    height: 90,
                                    isQuirky: false
                                )
                            }
                            .frame(width: 130)
                        }
                        
                        // MARK: - Registrations Card (Like ABOUT Card)
                        VStack(alignment: .leading, spacing: 16) {
                            HStack {
                                Text("ATTENDEES")
                                    .font(.system(size: 12, weight: .heavy))
                                    .tracking(1)
                                    .foregroundStyle(Color.black)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.black.opacity(0.1))
                                    .clipShape(RoundedRectangle(cornerRadius: 6))
                                
                                Spacer()
                                
                                Text("\(registrations.count) total")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(.secondary)
                            }
                            
                            if isLoading {
                                HStack {
                                    Spacer()
                                    ProgressView()
                                    Spacer()
                                }
                                .padding(.vertical, 40)
                            } else if registrations.isEmpty {
                                VStack(spacing: 12) {
                                    Image(systemName: "person.crop.circle.badge.questionmark")
                                        .font(.system(size: 40))
                                        .foregroundStyle(.gray.opacity(0.4))
                                    Text("No registrations yet")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 30)
                            } else {
                                VStack(spacing: 8) {
                                    ForEach(registrations.prefix(5)) { registration in
                                        InsightRegistrationRow(registration: registration)
                                    }
                                    
                                    if registrations.count > 5 {
                                        Text("+ \(registrations.count - 5) more")
                                            .font(.system(size: 13, weight: .medium))
                                            .foregroundStyle(.secondary)
                                            .padding(.top, 8)
                                    }
                                }
                            }
                        }
                        .padding(24)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 32))
                        .shadow(color: Color.black.opacity(0.05), radius: 15, x: 0, y: 8)
                        
                        Spacer(minLength: 120)
                    }
                    .padding(.top, 24)
                    .padding(.horizontal, 20)
                    .offset(y: animateEntry ? 0 : 50)
                    .opacity(animateEntry ? 1 : 0)
                }
            }
            .ignoresSafeArea(edges: .top)
            
            // MARK: - Floating Action Button (Like EventDetailView)
            VStack {
                Spacer()
                
                Button {
                    let generator = UIImpactFeedbackGenerator(style: .heavy)
                    generator.impactOccurred()
                    showScanner = true
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("CHECK-IN")
                                .font(.system(size: 14, weight: .heavy))
                                .tracking(1)
                                .foregroundStyle(.white.opacity(0.8))
                            
                            Text("Scan QR Code")
                                .font(.system(size: 24, weight: .bold))
                                .foregroundStyle(.white)
                        }
                        
                        Spacer()
                        
                        Image(systemName: "qrcode.viewfinder")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(.black)
                            .padding(12)
                            .background(Color.white)
                            .clipShape(Circle())
                    }
                    .padding(24)
                    .background(Color.black)
                    .clipShape(RoundedRectangle(cornerRadius: 32))
                    .shadow(color: Color.black.opacity(0.3), radius: 15, x: 0, y: 8)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
                .offset(y: animateEntry ? 0 : 100)
                .opacity(animateEntry ? 1 : 0)
            }
        }
        .task { await loadRegistrations() }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
                animateEntry = true
            }
        }
        .sheet(isPresented: $showScanner) {
            QRCodeScannerView(event: event)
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

// MARK: - Registration Row

struct InsightRegistrationRow: View {
    let registration: RegistrationModel
    
    private var statusColor: Color {
        switch registration.status ?? "pending" {
        case "confirmed": return .green
        case "pending": return .thriveOrange
        case "cancelled": return .red
        default: return .gray
        }
    }
    
    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(statusColor.opacity(0.15))
                .frame(width: 40, height: 40)
                .overlay(
                    Text(registration.userName.prefix(1).uppercased())
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(statusColor)
                )
            
            VStack(alignment: .leading, spacing: 2) {
                Text(registration.userName)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.primary)
                
                Text(registration.userEmail)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            
            Spacer()
            
            Text((registration.status ?? "pending").uppercased())
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(statusColor)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(statusColor.opacity(0.12))
                .clipShape(Capsule())
        }
        .padding(.vertical, 6)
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
