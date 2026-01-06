//
//  OrganizerEventsView.swift
//  ThriveUp
//
//  "PREMIUM QUIRKY & LIVELY" - Final Polish
//  - Tilted Background Icons (Quirky)
//  - High-Fidelity Glassmorphism (Premium)
//  - Status Filtering (Dropdown - Black Card)
//  - Action Button on Cards
//

import SwiftUI

struct OrganizerEventsView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var eventRepository = EventRepository()
    
    @State private var myEvents: [EventModel] = []
    @State private var isLoading = false
    @State private var selectedEvent: EventModel?
    @State private var showEventInsights = false
    
    // Filtering State
    @State private var selectedStatusFilter: StatusFilter = .all
    @State private var isSelectorExpanded = false
    
    enum StatusFilter: String, CaseIterable {
        case all = "All Events"
        case reviewing = "Reviewing"
        case live = "Live Events"
        
        var icon: String {
            switch self {
            case .all: return "tray.full.fill"
            case .reviewing: return "hourglass"
            case .live: return "antenna.radiowaves.left.and.right"
            }
        }
    }
    
    // Lively Animation States
    @State private var animateEntry = false
    
    // Derived Data
    private var filteredEvents: [EventModel] {
        switch selectedStatusFilter {
        case .all:
            return myEvents
        case .reviewing:
            return myEvents.filter { ($0.status?.lowercased() ?? "") == "inprocess" }
        case .live:
            return myEvents.filter { ["accepted", "approved"].contains($0.status?.lowercased() ?? "") }
        }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Canvas Background
                Color(uiColor: .systemGroupedBackground)
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // 1. LIVELY HEADER
                    headerSection
                        .padding(.bottom, 20)
                        
                    if isLoading {
                        Spacer()
                        VStack(spacing: 16) {
                            ProgressView().scaleEffect(1.5).tint(.primary)
                            Text("Loading your magic...")
                                .font(.caption.bold())
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    } else if myEvents.isEmpty {
                        emptyState
                    } else {
                        ScrollView(showsIndicators: false) {
                            VStack(spacing: 24) {
                                // 2. BLACK CARD STATUS SELECTOR (From Insights)
                                statusSelectorSection
                                    .offset(y: animateEntry ? 0 : 30)
                                    .opacity(animateEntry ? 1 : 0)
                                    .zIndex(1) // Keep dropdown on top
                                
                                // 3. EVENT LIST (Lively Cards)
                                LazyVStack(spacing: 24) {
                                    ForEach(Array(filteredEvents.enumerated()), id: \.element.id) { index, event in
                                        OrganizerQuirkyCard(event: event)
                                            .contextMenu {
                                                Button(role: .destructive) {
                                                    Task {
                                                        await deleteEvent(event)
                                                    }
                                                } label: {
                                                    Label("Delete Event", systemImage: "trash")
                                                }
                                            }
                                            .onTapGesture {
                                                let generator = UIImpactFeedbackGenerator(style: .light)
                                                generator.impactOccurred()
                                                selectedEvent = event
                                                showEventInsights = true
                                            }
                                            // Scroll Transition Simulation (Entry Stagger)
                                            .offset(y: animateEntry ? 0 : 50)
                                            .opacity(animateEntry ? 1 : 0)
                                            .animation(
                                                .spring(response: 0.6, dampingFraction: 0.7).delay(Double(index) * 0.08),
                                                value: animateEntry
                                            )
                                    }
                                }
                            }
                            .padding(.horizontal, 20)
                            .padding(.bottom, 120) // Spacing for Navigation Bar
                        }
                    }
                }
            }
            .navigationBarHidden(true)
            .task {
                await loadMyEvents()
                withAnimation { animateEntry = true }
            }
            .refreshable { await loadMyEvents() }
            .sheet(isPresented: $showEventInsights) {
                if let event = selectedEvent {
                    OrganizerRegistrationsView(
                        title: "Event Details",
                        showStats: true,
                        singleEventMode: event
                    )
                }
            }
        }
    }
    
    // MARK: - COMPONENTS
    
    private var headerSection: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: -4) {
                Text("ORGANIZER")
                    .font(.system(size: 14, weight: .heavy))
                    .tracking(2)
                    .foregroundStyle(.secondary)
                
                Text("Dashboard") // Title Case
                    .font(.system(size: 42, weight: .black))
                    .foregroundStyle(Color.primary)
            }
            
            Spacer()
            
            // Refresh Action
            Button {
                Task { await loadMyEvents() }
            } label: {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(14)
                    .background(Color.black)
                    .clipShape(Circle())
                    .shadow(color: Color.black.opacity(0.1), radius: 8, x: 0, y: 4)
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 20)
        .background(Color(uiColor: .systemGroupedBackground))
    }
    
    // MARK: - BLACK CARD SELECTOR (Replaces Pills)
    private var statusSelectorSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                let generator = UIImpactFeedbackGenerator(style: .medium)
                generator.impactOccurred()
                withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                    isSelectorExpanded.toggle()
                }
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("FILTER BY")
                            .font(.system(size: 10, weight: .heavy))
                            .tracking(1)
                            .foregroundStyle(.white.opacity(0.6))
                        
                        Text(selectedStatusFilter.rawValue.uppercased())
                            .font(.system(size: 20, weight: .black))
                            .foregroundStyle(.white)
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
                    
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(StatusFilter.allCases, id: \.self) { filter in
                            Button {
                                let generator = UIImpactFeedbackGenerator(style: .light)
                                generator.impactOccurred()
                                selectedStatusFilter = filter
                                withAnimation { isSelectorExpanded = false }
                            } label: {
                                HStack {
                                    Image(systemName: filter.icon)
                                        .font(.system(size: 14))
                                        .foregroundStyle(selectedStatusFilter == filter ? .white : .white.opacity(0.5))
                                        .frame(width: 24)
                                    
                                    Text(filter.rawValue)
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundStyle(selectedStatusFilter == filter ? .white : .white.opacity(0.7))
                                    Spacer()
                                    if selectedStatusFilter == filter {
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
    }
    
    private var emptyState: some View {
        VStack(spacing: 24) {
            Spacer()
            ZStack {
                Circle()
                    .fill(Color.white)
                    .frame(width: 140, height: 140)
                    .shadow(color: .black.opacity(0.05), radius: 15)
                
                Image(systemName: "hand.wave.fill")
                    .font(.system(size: 60))
                    .foregroundStyle(.thriveOrange)
            }
            
            Text("It's quiet here...\nToo quiet.")
                .font(.title3.bold())
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            
            Spacer()
        }
    }
    
    private func loadMyEvents() async {
        isLoading = true
        defer { isLoading = false }
        
        guard let userId = authViewModel.currentUser?.id else {
            // Wait briefly to see if auth state updates, or just return empty
            try? await Task.sleep(nanoseconds: 500_000_000)
             if let delayedUserId = authViewModel.currentUser?.id {
                 await fetchEvents(userId: delayedUserId)
             }
            return
        }
        
        await fetchEvents(userId: userId)
    }
    
    private func fetchEvents(userId: String) async {
        do {
            let fetchedEvents = try await eventRepository.fetchEventsByOrganizer(userId: userId)
            // Sort by latest
            myEvents = fetchedEvents.sorted {
                 if let d1 = $0.createdAt, let d2 = $1.createdAt { return d1 > d2 }
                 return $0.eventId > $1.eventId
            }
        } catch {
            print("Error loading events: \(error.localizedDescription)")
        }
    }
    
    private func deleteEvent(_ event: EventModel) async {
        do {
            try await eventRepository.deleteEvent(eventId: event.eventId)
            // Remove from local list
            if let index = myEvents.firstIndex(where: { $0.eventId == event.eventId }) {
                withAnimation {
                    myEvents.remove(at: index)
                }
            }
            // Haptic
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.success)
        } catch {
            print("Error deleting event: \(error)")
        }
    }
}

// MARK: - QUIRKY EVENT CARD (The "Lively" Signature)
struct OrganizerQuirkyCard: View {
    let event: EventModel
    @State private var isPressed = false
    
    var body: some View {
        ZStack(alignment: .bottomLeading) {
            // 1. FULL IMAGE
            GeometryReader { geo in
                AsyncImage(url: URL(string: event.imageName)) { phase in
                    if let image = phase.image {
                        image.resizable().aspectRatio(contentMode: .fill)
                    } else {
                        Rectangle().fill(Color(uiColor: .systemGray6))
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height)
                .clipped()
            }
            
            // 2. GRADIENT OVERLAY
            LinearGradient(
                colors: [.black.opacity(0), .black.opacity(0.4), .black.opacity(0.9)],
                startPoint: .top,
                endPoint: .bottom
            )
            
            // 3. GIANT TILTED ICON (The "Quirky" Element)
            // Pushed to Top-Right
            VStack {
                HStack {
                    Spacer()
                    Image(systemName: categoryIcon(for: event.category))
                        .font(.system(size: 110))
                        .foregroundStyle(.white.opacity(0.08)) // Subtle Ghost
                        .rotationEffect(.degrees(15))
                        .offset(x: 30, y: -20)
                }
                Spacer()
            }
            
            // 4. CONTENT INFO (Updated Layout with Button)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    // Status Pill
                    Text(statusText(for: event.status ?? "").uppercased())
                        .font(.system(size: 11, weight: .black))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(statusColor(for: event.status ?? "").opacity(0.9))
                        .clipShape(Capsule())
                        .shadow(radius: 4)
                    
                    Spacer()
                }
                
                Spacer()
                
                HStack(alignment: .bottom, spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(event.title)
                            .font(.system(size: 26, weight: .black)) // Heavy & Large
                            .foregroundStyle(.white)
                            .lineLimit(2)
                            .shadow(color: .black.opacity(0.3), radius: 2, x: 0, y: 1)
                        
                        HStack(spacing: 12) {
                            Label(event.date, systemImage: "calendar")
                                .font(.system(size: 13, weight: .bold))
                            
                            Label("\(event.attendanceCount) Going", systemImage: "person.2.fill")
                                .font(.system(size: 13, weight: .bold))
                        }
                        .foregroundStyle(.white.opacity(0.9))
                    }
                    
                    Spacer()
                    
                    // Black Action Button
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 20, weight: .black))
                        .foregroundStyle(.white)
                        .frame(width: 50, height: 50)
                        .background(Color.black)
                        .clipShape(Circle())
                        .overlay(
                           Circle().strokeBorder(Color.white.opacity(0.2), lineWidth: 1)
                        )
                        .shadow(color: .black.opacity(0.3), radius: 8, x: 0, y: 4)
                }
            }
            .padding(24)
        }
        .frame(height: 260) // Tall & Impactful
        .clipShape(RoundedRectangle(cornerRadius: 32))
        .shadow(color: Color.black.opacity(0.2), radius: 15, x: 0, y: 8)
        .scaleEffect(isPressed ? 0.98 : 1)
        .onLongPressGesture(minimumDuration: 100, pressing: { pressing in
            withAnimation(.easeInOut(duration: 0.1)) { isPressed = pressing }
        }, perform: {})
    }
    
    // Helpers
    private func categoryIcon(for category: String) -> String {
        switch category.lowercased() {
        case "tech": return "laptopcomputer"
        case "social": return "party.popper.fill"
        default: return "star.fill"
        }
    }
    
    private func statusColor(for status: String) -> Color {
        switch status.lowercased() {
        case "accepted", "approved": return .green
        case "inprocess": return .thriveOrange
        case "rejected": return .red
        default: return .blue
        }
    }
    
    private func statusText(for status: String) -> String {
        switch status.lowercased() {
        case "inprocess": return "Reviewing"
        case "accepted", "approved": return "Live"
        default: return status
        }
    }
}

#Preview {
    OrganizerEventsView()
        .environmentObject(AuthViewModel())
}
