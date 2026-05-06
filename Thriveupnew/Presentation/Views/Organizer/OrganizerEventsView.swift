//
//  OrganizerEventsView.swift
//  ThriveUp
//
//  Organizer dashboard, matched to the new auth/event aesthetic:
//    • Two-line orange-highlight heading
//    • Capsule pill row status filter (Live / Reviewing / All)
//    • Full-bleed event cards with clean orange overlay
//    • Refresh button as a small system-gray circle
//

import SwiftUI

struct OrganizerEventsView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var eventRepository = EventRepository()

    @State private var myEvents: [EventModel] = []
    @State private var isLoading = false
    @State private var selectedEvent: EventModel?
    @State private var showEventInsights = false

    @State private var selectedStatusFilter: StatusFilter = .all
    @State private var animateEntry = false

    enum StatusFilter: String, CaseIterable {
        case all = "All"
        case live = "Live"
        case reviewing = "Reviewing"

        var icon: String {
            switch self {
            case .all: return "tray.full.fill"
            case .live: return "antenna.radiowaves.left.and.right"
            case .reviewing: return "hourglass"
            }
        }
    }

    private var filteredEvents: [EventModel] {
        switch selectedStatusFilter {
        case .all: return myEvents
        case .reviewing: return myEvents.filter { ($0.status?.lowercased() ?? "") == "inprocess" }
        case .live: return myEvents.filter { ["accepted", "approved"].contains($0.status?.lowercased() ?? "") }
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(uiColor: .systemGroupedBackground).ignoresSafeArea()

                VStack(spacing: 0) {
                    headerSection
                        .padding(.horizontal, 20)
                        .padding(.top, 8)
                        .padding(.bottom, 14)

                    filterStrip
                        .padding(.horizontal, 20)
                        .padding(.bottom, 14)

                    if isLoading {
                        Spacer()
                        VStack(spacing: 14) {
                            ProgressView().scaleEffect(1.2).tint(Color.thriveOrange)
                            Text("Loading your events…")
                                .font(.system(size: 12, weight: .heavy))
                                .tracking(0.5)
                                .foregroundStyle(Color.black.opacity(0.55))
                        }
                        Spacer()
                    } else if myEvents.isEmpty {
                        emptyState
                    } else {
                        ScrollView(showsIndicators: false) {
                            LazyVStack(spacing: 16) {
                                if filteredEvents.isEmpty {
                                    filteredEmptyState
                                        .padding(.top, 40)
                                } else {
                                    ForEach(Array(filteredEvents.enumerated()), id: \.element.id) { index, event in
                                        OrganizerEventCard(event: event)
                                            .contextMenu {
                                                Button(role: .destructive) {
                                                    Task { await deleteEvent(event) }
                                                } label: {
                                                    Label("Delete event", systemImage: "trash")
                                                }
                                            }
                                            .onTapGesture {
                                                let g = UIImpactFeedbackGenerator(style: .light)
                                                g.impactOccurred()
                                                selectedEvent = event
                                                showEventInsights = true
                                            }
                                            .offset(y: animateEntry ? 0 : 24)
                                            .opacity(animateEntry ? 1 : 0)
                                            .animation(
                                                .spring(response: 0.55, dampingFraction: 0.78)
                                                    .delay(Double(index) * 0.05),
                                                value: animateEntry
                                            )
                                    }
                                }
                            }
                            .padding(.horizontal, 20)
                            .padding(.bottom, 110)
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

    // MARK: - Header

    private var headerSection: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: -2) {
                HStack(spacing: 4) {
                    Image(systemName: "sparkle")
                        .font(.system(size: 9, weight: .black))
                    Text("ORGANIZER")
                        .font(.system(size: 10, weight: .heavy))
                        .tracking(1.5)
                }
                .foregroundStyle(Color.thriveOrange)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Capsule().fill(Color.thriveOrange.opacity(0.10)))
                .padding(.bottom, 8)

                Text("Your")
                    .font(.system(size: 30, weight: .heavy))
                    .foregroundStyle(Color.black)
                Text("dashboard.")
                    .font(.system(size: 30, weight: .heavy))
                    .foregroundStyle(Color.thriveOrange)
            }

            Spacer()

            Button {
                let g = UIImpactFeedbackGenerator(style: .light)
                g.impactOccurred()
                Task { await loadMyEvents() }
            } label: {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color.black)
                    .frame(width: 38, height: 38)
                    .background(Circle().fill(Color(uiColor: .systemGray6)))
            }
            .buttonStyle(.plain)
            .padding(.top, 24)
        }
    }

    // MARK: - Filter strip

    private var filterStrip: some View {
        HStack(spacing: 6) {
            ForEach(StatusFilter.allCases, id: \.self) { filter in
                let isSelected = selectedStatusFilter == filter
                Button {
                    let g = UIImpactFeedbackGenerator(style: .light)
                    g.impactOccurred()
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        selectedStatusFilter = filter
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: filter.icon)
                            .font(.system(size: 10, weight: .black))
                        Text(filter.rawValue)
                            .font(.system(size: 12, weight: .heavy))
                    }
                    .foregroundStyle(isSelected ? Color.white : Color.black.opacity(0.65))
                    .frame(maxWidth: .infinity)
                    .frame(height: 36)
                    .background(
                        Group {
                            if isSelected {
                                Capsule().fill(
                                    LinearGradient(
                                        colors: [Color.thriveOrange, Color.thriveOrange.opacity(0.88)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                            } else {
                                Capsule().fill(Color.clear)
                            }
                        }
                    )
                    .shadow(color: isSelected ? Color.thriveOrange.opacity(0.30) : Color.clear, radius: 8, x: 0, y: 4)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .background(Capsule().fill(Color.white))
        .overlay(Capsule().stroke(Color.black.opacity(0.06), lineWidth: 1))
        .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 3)
    }

    // MARK: - Empty states

    private var emptyState: some View {
        VStack(spacing: 18) {
            Spacer()
            ZStack {
                Circle()
                    .fill(Color.thriveOrange.opacity(0.12))
                    .frame(width: 96, height: 96)
                Image(systemName: "sparkles")
                    .font(.system(size: 38, weight: .black))
                    .foregroundStyle(Color.thriveOrange)
            }

            VStack(spacing: 4) {
                Text("No events yet.")
                    .font(.system(size: 20, weight: .black))
                    .foregroundStyle(Color.black)
                Text("Create your first event to start the magic.")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color.black.opacity(0.55))
                    .multilineTextAlignment(.center)
            }
            Spacer()
        }
        .padding(40)
    }

    private var filteredEmptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 28, weight: .black))
                .foregroundStyle(Color.thriveOrange.opacity(0.6))
            Text("No \(selectedStatusFilter.rawValue.lowercased()) events")
                .font(.system(size: 14, weight: .heavy))
                .foregroundStyle(Color.black.opacity(0.7))
            Text("Try a different filter.")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Color.black.opacity(0.5))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }

    // MARK: - Logic

    private func loadMyEvents() async {
        isLoading = true
        defer { isLoading = false }

        guard let userId = authViewModel.currentUser?.id else {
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
            let fetched = try await eventRepository.fetchEventsByOrganizer(userId: userId)
            myEvents = fetched.sorted {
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
            if let index = myEvents.firstIndex(where: { $0.eventId == event.eventId }) {
                withAnimation { myEvents.remove(at: index) }
            }
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        } catch {
            print("Error deleting event: \(error)")
        }
    }
}

// MARK: - Organizer event card (full-bleed image + clean orange overlay)

struct OrganizerEventCard: View {
    let event: EventModel
    @State private var isPressed = false

    private let cardHeight: CGFloat = 220

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            // 1. Full-bleed image
            Group {
                if let url = URL(string: event.imageName), url.scheme != nil {
                    AsyncImage(url: url) { phase in
                        if let image = phase.image {
                            image.resizable().scaledToFill()
                        } else {
                            placeholderImage
                        }
                    }
                } else {
                    Image(event.imageName)
                        .resizable()
                        .scaledToFill()
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: cardHeight)
            .clipped()

            // 2. Soft bottom gradient
            LinearGradient(
                colors: [
                    Color.black.opacity(0.78),
                    Color.black.opacity(0.30),
                    Color.clear
                ],
                startPoint: .bottom,
                endPoint: .top
            )
            .frame(height: cardHeight * 0.62)
            .frame(maxHeight: .infinity, alignment: .bottom)
            .allowsHitTesting(false)

            // 3. Top-right status pill
            VStack {
                HStack {
                    Spacer()
                    statusPill
                        .padding(14)
                }
                Spacer()
            }

            // 4. Bottom content (title + meta + arrow)
            HStack(alignment: .bottom, spacing: 10) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(event.title)
                        .font(.system(size: 22, weight: .black))
                        .foregroundStyle(Color.white)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .shadow(color: Color.black.opacity(0.4), radius: 4, x: 0, y: 2)
                        .tracking(-0.3)

                    HStack(spacing: 8) {
                        metaChip(icon: "calendar", text: event.date)
                        metaChip(icon: "person.2.fill", text: "\(event.attendanceCount)")
                    }
                }

                Spacer(minLength: 4)

                // Floating orange action circle
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 16, weight: .black))
                    .foregroundStyle(Color.white)
                    .frame(width: 42, height: 42)
                    .background(
                        Circle().fill(
                            LinearGradient(
                                colors: [Color.thriveOrange, Color.thriveOrange.opacity(0.88)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    )
                    .shadow(color: Color.thriveOrange.opacity(0.45), radius: 8, x: 0, y: 4)
            }
            .padding(14)
        }
        .frame(height: cardHeight)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: Color.black.opacity(0.10), radius: 10, x: 0, y: 5)
        .scaleEffect(isPressed ? 0.98 : 1)
        .onLongPressGesture(minimumDuration: 100, pressing: { pressing in
            withAnimation(.easeInOut(duration: 0.12)) { isPressed = pressing }
        }, perform: {})
    }

    private var placeholderImage: some View {
        ZStack {
            LinearGradient(
                colors: [Color.thriveOrange.opacity(0.30), Color.thriveOrange.opacity(0.08)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Image(systemName: "calendar")
                .font(.system(size: 64, weight: .black))
                .foregroundStyle(Color.thriveOrange.opacity(0.45))
        }
    }

    private var statusPill: some View {
        let label = statusText(for: event.status ?? "").uppercased()
        let color = statusColor(for: event.status ?? "")
        return HStack(spacing: 4) {
            Circle().fill(Color.white).frame(width: 5, height: 5)
            Text(label)
                .font(.system(size: 9, weight: .heavy))
                .tracking(1)
        }
        .foregroundStyle(Color.white)
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(Capsule().fill(color))
        .shadow(color: color.opacity(0.40), radius: 6, x: 0, y: 3)
    }

    private func metaChip(icon: String, text: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 9, weight: .black))
            Text(text)
                .font(.system(size: 11, weight: .heavy))
                .lineLimit(1)
        }
        .foregroundStyle(Color.white)
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(Color.white.opacity(0.25), lineWidth: 0.5))
    }

    private func statusColor(for status: String) -> Color {
        switch status.lowercased() {
        case "accepted", "approved": return Color.green
        case "inprocess": return Color.thriveOrange
        case "rejected": return Color.red
        default: return Color.black.opacity(0.55)
        }
    }

    private func statusText(for status: String) -> String {
        switch status.lowercased() {
        case "inprocess": return "Reviewing"
        case "accepted", "approved": return "Live"
        case "rejected": return "Rejected"
        default: return status.isEmpty ? "Draft" : status
        }
    }
}

#Preview {
    OrganizerEventsView()
        .environmentObject(AuthViewModel())
}
