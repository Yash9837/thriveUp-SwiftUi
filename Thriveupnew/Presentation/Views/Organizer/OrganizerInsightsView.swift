//
//  OrganizerInsightsView.swift
//  ThriveUp
//
//  Organizer Analytics Dashboard (Refined Layout)
//

import SwiftUI
import Charts

struct OrganizerInsightsView: View {
    @StateObject private var eventRepository = EventRepository()
    @StateObject private var registrationRepository = RegistrationRepository()
    @EnvironmentObject var authViewModel: AuthViewModel
    
    // Data State
    @State private var events: [EventModel] = []
    @State private var allRegistrations: [RegistrationModel] = []
    @State private var selectedEvent: EventModel? = nil
    @State private var isSelectorExpanded = false
    @State private var isLoading = false
    
    // Animation States (Staggered Waterfall)
    @State private var showHeader = false
    @State private var showSelector = false
    @State private var showGrid = false
    @State private var showContent = false
    
    // Computed Stats
    private var currentStats: InsightStats {
        if let event = selectedEvent {
            let measures = allRegistrations.filter { $0.eventId == event.id }
            let attendance = event.attendanceCount
            return InsightStats(
                totalEvents: 1,
                registrations: measures.count,
                confirmed: measures.filter { $0.status == "confirmed" }.count,
                pending: measures.filter { $0.status == "pending" }.count,
                attendance: attendance,
                revenue: 0.0
            )
        } else {
            return InsightStats(
                totalEvents: events.count,
                registrations: allRegistrations.count,
                confirmed: allRegistrations.filter { $0.status == "confirmed" }.count,
                pending: allRegistrations.filter { $0.status == "pending" }.count,
                attendance: events.reduce(0) { $0 + $1.attendanceCount },
                revenue: 0.0
            )
        }
    }
    
    // Computed Lists
    private var recentRegistrations: [RegistrationModel] {
        let filtered = selectedEvent == nil ? allRegistrations : allRegistrations.filter { $0.eventId == selectedEvent?.id }
        return Array(filtered.sorted { $0.registeredAt > $1.registeredAt }.prefix(5)) // Limit to 5
    }
    
    private var topEvents: [EventModel] {
        return Array(events.sorted { $0.attendanceCount > $1.attendanceCount }.prefix(2)) // Limit to 2
    }
    
    struct InsightStats {
        let totalEvents: Int
        let registrations: Int
        let confirmed: Int
        let pending: Int
        let attendance: Int
        let revenue: Double
    }
    
    var body: some View {
        ZStack {
            // MARK: - Canvas Background
            Color(uiColor: .systemGroupedBackground)
                .ignoresSafeArea()
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 32) {
                    headerView
                    selectorView
                    statsGridView
                    topEventsView
                    recentActivityView
                    Spacer(minLength: 120)
                }
            }
        }
        .task {
            withAnimation(.snappy(duration: 0.5)) { showHeader = true }
            try? await Task.sleep(nanoseconds: 100_000_000)
            withAnimation(.snappy(duration: 0.5)) { showSelector = true }
            try? await Task.sleep(nanoseconds: 100_000_000)
            withAnimation(.snappy(duration: 0.5, extraBounce: 0.1)) { showGrid = true }
            try? await Task.sleep(nanoseconds: 200_000_000)
            withAnimation(.easeOut(duration: 0.5)) { showContent = true }
            
            await loadData()
        }
    }
    
    // MARK: - Subviews (Refactored for Performance)
    
    private var headerView: some View {
        HStack(alignment: .bottom) {
            Text("Insights")
                .font(.system(size: 42, weight: .black))
                .foregroundStyle(Color.primary)
            
            Spacer()
            
            Button {
                headerHaptic()
                Task { await loadData() }
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 50, height: 50)
                    .background(
                        LinearGradient(colors: [.black, Color(white: 0.2)], startPoint: .top, endPoint: .bottom)
                    )
                    .clipShape(Circle())
                    .shadow(color: Color.black.opacity(0.15), radius: 10, x: 0, y: 5)
                    .rotationEffect(.degrees(isLoading ? 360 : 0))
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .offset(y: showHeader ? 0 : -20)
        .opacity(showHeader ? 1 : 0)
    }
    
    private var selectorView: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                toggleSelector()
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(selectedEvent == nil ? "GLOBAL ANALYTICS" : "EVENT INSIGHTS")
                            .font(.system(size: 14, weight: .heavy))
                            .tracking(1)
                            .foregroundStyle(.white.opacity(0.7))
                        
                        Text(selectedEvent?.title ?? "All Events")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.9)
                    }
                    
                    Spacer()
                    
                    Image(systemName: "chevron.down.circle.fill")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(.white)
                        .rotationEffect(.degrees(isSelectorExpanded ? 180 : 0))
                }
                .padding(24)
                .contentShape(Rectangle())
            }
            .buttonStyle(PlainButtonStyle())
            
            if isSelectorExpanded {
                VStack(spacing: 0) {
                    Divider()
                        .background(Color.white.opacity(0.2))
                        .padding(.horizontal, 24)
                    
                    ScrollView {
                        VStack(alignment: .leading, spacing: 12) {
                            Button {
                                selectEvent(nil)
                            } label: {
                                HStack {
                                    Text("All Events")
                                        .font(.system(size: 18, weight: .bold))
                                        .foregroundStyle(selectedEvent == nil ? .white : .white.opacity(0.6))
                                    Spacer()
                                    if selectedEvent == nil {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(Color.green)
                                    }
                                }
                                .padding(.vertical, 10)
                            }
                            
                            ForEach(events) { event in
                                Button {
                                    selectEvent(event)
                                } label: {
                                    HStack {
                                        Text(event.title)
                                            .font(.system(size: 16, weight: .medium))
                                            .foregroundStyle(selectedEvent?.id == event.id ? .white : .white.opacity(0.7))
                                        Spacer()
                                        if selectedEvent?.id == event.id {
                                            Image(systemName: "checkmark.circle.fill")
                                                .foregroundStyle(Color.green)
                                        }
                                    }
                                    .padding(.vertical, 10)
                                }
                            }
                        }
                        .padding(24)
                    }
                    .frame(maxHeight: 280)
                }
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .background(
            LinearGradient(colors: [Color(white: 0.12), .black], startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: 32))
        .overlay(
            RoundedRectangle(cornerRadius: 32)
                .strokeBorder(Color.white.opacity(0.1), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.2), radius: 15, x: 0, y: 8)
        .padding(.horizontal, 20)
        .offset(y: showSelector ? 0 : 20)
        .opacity(showSelector ? 1 : 0)
    }
    
    private var statsGridView: some View {
        VStack(spacing: 16) {
            HStack(alignment: .top, spacing: 16) {
                // Left Column: Stacked Side Stats
                VStack(spacing: 16) {
                    InsightBentoCard(
                        value: "\(currentStats.registrations)",
                        label: "REGS",
                        icon: "doc.text.fill",
                        gradient: [.thriveOrange, .red],
                        textColor: .white,
                        height: 82
                    )
                    
                    InsightBentoCard(
                        value: "\(currentStats.totalEvents)",
                        label: "EVENTS",
                        icon: "calendar",
                        gradient: [.purple, .indigo],
                        textColor: .white,
                        height: 82
                    )
                }
                .frame(width: 120)
                .offset(y: showGrid ? 0 : 30)
                .opacity(showGrid ? 1 : 0)
                
                // Right Column: Big Attendance (Hero)
                ZStack(alignment: .bottomLeading) {
                    LinearGradient(colors: [.blue, Color(red: 0, green: 0, blue: 0.5)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    
                    GeometryReader { geo in
                        Image(systemName: "person.3.fill")
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .foregroundStyle(.white.opacity(0.1))
                            .frame(width: 150)
                            .offset(x: geo.size.width - 80, y: 20)
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(currentStats.attendance)")
                            .font(.system(size: 48, weight: .black))
                            .foregroundStyle(.white)
                            .contentTransition(.numericText())
                        
                        Text("ATTENDANCE")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white.opacity(0.9))
                    }
                    .padding(24)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 180)
                .clipShape(RoundedRectangle(cornerRadius: 32))
                .shadow(color: Color.blue.opacity(0.3), radius: 12, x: 0, y: 6)
                .offset(y: showGrid ? 0 : 30)
                .opacity(showGrid ? 1 : 0)
            }
            
            // Secondary Row
            HStack(spacing: 16) {
                InsightBentoCard(
                    value: "\(currentStats.confirmed)",
                    label: "CONFIRMED",
                    icon: "checkmark.circle.fill",
                    gradient: [.green, .mint],
                    textColor: .white,
                    height: 120
                )
                
                // Basic color for Pending
                ZStack(alignment: .bottomLeading) {
                    Color(uiColor: .systemGray6)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(currentStats.pending)")
                            .font(.system(size: 32, weight: .black))
                            .foregroundStyle(.primary)
                        Text("PENDING")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.secondary)
                    }
                    .padding(16)
                }
                .frame(height: 120)
                .clipShape(RoundedRectangle(cornerRadius: 24))
            }
            .offset(y: showGrid ? 0 : 30)
            .opacity(showGrid ? 1 : 0)
        }
        .padding(.horizontal, 20)
    }
    
    private var topEventsView: some View {
        Group {
            if selectedEvent == nil && !topEvents.isEmpty {
                VStack(alignment: .leading, spacing: 16) {
                    Text("TOP PERFORMING")
                        .font(.system(size: 16, weight: .heavy))
                        .foregroundStyle(Color.primary)
                        .padding(.horizontal, 24)
                    
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 20) {
                            ForEach(Array(zip(topEvents.indices, topEvents)), id: \.1.id) { index, event in
                                TopEventCard(event: event, rank: index + 1)
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 20) // Initial shadow space
                    }
                }
                .offset(y: showContent ? 0 : 30)
                .opacity(showContent ? 1 : 0)
            }
        }
    }
    
    private var recentActivityView: some View {
        Group {
            if !recentRegistrations.isEmpty {
                VStack(alignment: .leading, spacing: 16) {
                    Text("RECENT REGISTRATIONS")
                        .font(.system(size: 16, weight: .heavy))
                        .foregroundStyle(Color.primary)
                        .padding(.horizontal, 24)
                    
                    VStack(spacing: 0) {
                        ForEach(Array(zip(recentRegistrations.indices, recentRegistrations)), id: \.1.id) { index, registration in
                            RecentRegistrationCard(registration: registration)
                            
                            if index < recentRegistrations.count - 1 {
                                Divider()
                                    .padding(.leading, 80)
                            }
                        }
                    }
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                    .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 5)
                    .padding(.horizontal, 20)
                }
                .offset(y: showContent ? 0 : 30)
                .opacity(showContent ? 1 : 0)
            }
        }
    }
    
    // Logic
    private func toggleSelector() {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
            isSelectorExpanded.toggle()
        }
    }
    
    private func selectEvent(_ event: EventModel?) {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
            selectedEvent = event
            isSelectorExpanded = false
        }
    }
    
    private func headerHaptic() {
        let generator = UIImpactFeedbackGenerator(style: .soft)
        generator.impactOccurred()
    }
    
    @MainActor
    private func loadData() async {
        guard let userId = authViewModel.currentUser?.id else { return }
        isLoading = true
        defer { isLoading = false }
        
        do {
            self.events = try await eventRepository.fetchEventsByOrganizer(userId: userId)
            
            var allRegs: [RegistrationModel] = []
            for event in events {
                let regs = try await registrationRepository.fetchEventRegistrations(eventId: event.id)
                allRegs.append(contentsOf: regs)
            }
            self.allRegistrations = allRegs
            
        } catch {
            print("Error: \(error)")
        }
    }
}

// MARK: - Helper Components

struct InsightBentoCard: View {
    let value: String
    let label: String
    let icon: String
    let gradient: [Color]
    let textColor: Color
    let height: CGFloat
    
    var body: some View {
        ZStack(alignment: .bottomLeading) {
            GeometryReader { geo in
                Image(systemName: icon)
                    .font(.system(size: 32))
                    .foregroundStyle(textColor.opacity(0.15))
                    .offset(x: geo.size.width - 40, y: 10)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.system(size: 32, weight: .black))
                    .foregroundStyle(textColor)
                
                Text(label)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(textColor.opacity(0.85))
            }
            .padding(16)
        }
        .frame(height: height)
        .background(LinearGradient(colors: gradient, startPoint: .topLeading, endPoint: .bottomTrailing))
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .shadow(color: gradient.first?.opacity(0.3) ?? .clear, radius: 8, x: 0, y: 4)
    }
}

// REDESIGNED: Big "Poster Style" Event Card with AsyncImage
struct TopEventCard: View {
    let event: EventModel
    let rank: Int
    
    var body: some View {
        ZStack(alignment: .bottomLeading) {
            // Background Image (Async Loading)
            AsyncImage(url: URL(string: event.imageName)) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 330, height: 240) // Increased Width to 330
                        .clipped()
                case .empty, .failure:
                    // Gradient Placeholder
                    Rectangle()
                        .fill(LinearGradient(
                            colors: [.purple, .blue],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ))
                        .frame(width: 330, height: 240)
                        .overlay(
                            Image(systemName: "tent.fill")
                                .font(.system(size: 50))
                                .foregroundStyle(.white.opacity(0.3))
                        )
                @unknown default:
                    EmptyView()
                }
            }
            
            // Gradient Overlay for Text Visibility
            LinearGradient(
                colors: [.clear, .black.opacity(0.8)],
                startPoint: .top,
                endPoint: .bottom
            )
            
            // Content
            VStack(alignment: .leading, spacing: 4) {
                Text(event.title)
                    .font(.system(size: 20, weight: .heavy))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                
                HStack(spacing: 6) {
                    Image(systemName: "person.2.fill")
                        .font(.caption2)
                    Text("\(event.attendanceCount) Attendees")
                        .font(.caption)
                        .fontWeight(.bold)
                }
                .foregroundStyle(.white.opacity(0.9))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.white.opacity(0.2))
                .clipShape(Capsule())
            }
            .padding(16)
            
            // Rank Badge
            VStack {
                HStack {
                    ZStack {
                        Circle()
                            .fill(Material.ultraThinMaterial)
                            .frame(width: 44, height: 44)
                        
                        Text(rank == 1 ? "👑" : "🥈")
                            .font(.system(size: 28))
                    }
                    Spacer()
                }
                Spacer()
            }
            .padding(12)
        }
        .frame(width: 330, height: 240) // Increased Width to 330
        .clipShape(RoundedRectangle(cornerRadius: 24))
        // Winner Border
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .strokeBorder(
                    LinearGradient(
                        colors: rank == 1 ? [.yellow, .thriveOrange] : [.gray, .white],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 3
                )
        )
        .shadow(color: Color.black.opacity(0.15), radius: 12, x: 0, y: 6)
    }
}

// REDESIGNED: Clean "VIP List" Row
struct RecentRegistrationCard: View {
    let registration: RegistrationModel
    
    var body: some View {
        HStack(spacing: 16) {
            // Avatar
            Circle()
                .fill(Color(uiColor: .systemGray6))
                .frame(width: 50, height: 50)
                .overlay(
                    Text(registration.userName.prefix(1).uppercased())
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(.gray)
                )
                .overlay(
                    Circle()
                        .strokeBorder(Color.gray.opacity(0.1), lineWidth: 1)
                )
            
            VStack(alignment: .leading, spacing: 4) {
                Text(registration.userName)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.primary)
                
                HStack(spacing: 6) {
                    if let department = registration.department, !department.isEmpty {
                        Text(department)
                            .lineLimit(1)
                    } else if let course = registration.course, !course.isEmpty {
                         Text(course)
                             .lineLimit(1)
                    } else {
                        Text(registration.registeredAt.formatted(date: .abbreviated, time: .omitted))
                    }
                }
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            // Status Tag
            Text((registration.status ?? "Pending").uppercased())
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(registration.status == "confirmed" ? .green : .thriveOrange)
        }
        .padding(16)
        .background(Color.white) // Unified background for list appearance
    }
}
