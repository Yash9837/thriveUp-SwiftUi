//
//  OrganizerRegistrationsView.swift
//  ThriveUp
//
//  Data-dashboard layout — built for organizers who actually need
//  to scan, filter, and manage attendees. No giant hero image.
//
//    • Sticky top bar with back / export / more
//    • Compact event-info card (single mode) or event selector (normal mode)
//    • 3-card stats grid (Total / Confirmed / Pending) — visual headline
//    • Capsule search + orange chip filters
//    • Dense attendee list (the actual content)
//    • Floating orange Scan-QR CTA in single mode
//

import SwiftUI

struct OrganizerRegistrationsView: View {
    var title: String = "Registrations"
    var showStats: Bool = false
    var singleEventMode: EventModel? = nil

    @StateObject private var eventRepository = EventRepository()
    @StateObject private var registrationRepository = RegistrationRepository()
    @StateObject private var userRepository = UserRepository()
    @EnvironmentObject var authViewModel: AuthViewModel

    // Data
    @State private var allRegistrations: [RegistrationModel] = []
    @State private var events: [EventModel] = []
    @State private var filteredRegistrations: [RegistrationModel] = []
    @State private var userProfiles: [String: UserModel] = [:]
    @State private var eventTitles: [String: String] = [:]

    // Selector
    @State private var selectedEvent: EventModel? = nil
    @State private var isSelectorExpanded = false

    // Filters
    @State private var availableYears: [String] = []
    @State private var availableDepts: [String] = []
    @State private var selectedYear: String? = nil
    @State private var selectedDept: String? = nil

    // UI
    @State private var isLoading = false
    @State private var searchText = ""
    @State private var animateEntry = false

    @FocusState private var isSearchFocused: Bool

    // Single sheet enum (collapses 5 sheet modifiers into 1)
    @State private var activeSheet: RegistrationsSheet?
    @State private var csvFileURL: URL? = nil

    @Environment(\.dismiss) var dismiss

    // Stats
    private var totalCount: Int {
        guard let event = selectedEvent else { return 0 }
        return allRegistrations.filter { $0.eventId == event.id }.count
    }
    private var confirmedCount: Int {
        guard let event = selectedEvent else { return 0 }
        return allRegistrations.filter { $0.eventId == event.id && ($0.status == "confirmed") }.count
    }
    private var todayCount: Int {
        guard let event = selectedEvent else { return 0 }
        let calendar = Calendar.current
        return allRegistrations.filter {
            $0.eventId == event.id && calendar.isDateInToday($0.registeredAt)
        }.count
    }

    var body: some View {
        mainContent
            .navigationBarHidden(true)
            .onAppear {
                Task { await loadRegistrations() }
                withAnimation(.spring(response: 0.6, dampingFraction: 0.82).delay(0.05)) {
                    animateEntry = true
                }
            }
            .sheet(item: $activeSheet) { sheet in
                sheetContent(for: sheet)
            }
    }

    // MARK: - Main content (extracted to keep body type-checkable)

    @ViewBuilder
    private var mainContent: some View {
        ZStack {
            Color(uiColor: .systemGroupedBackground).ignoresSafeArea()
            mainScrollLayout

            // Floating Scan CTA — single event mode only
            if singleEventMode != nil {
                VStack {
                    Spacer()
                    scanCTA
                        .padding(.horizontal, 20)
                        .padding(.bottom, 18)
                        .opacity(animateEntry ? 1 : 0)
                        .offset(y: animateEntry ? 0 : 60)
                }
            }
        }
    }

    private var mainScrollLayout: some View {
        VStack(spacing: 0) {
            topBar
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 12)
                .background(Color(uiColor: .systemGroupedBackground))

            ScrollView(showsIndicators: false) {
                scrollContent
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
                    .padding(.bottom, 24)
                    .opacity(animateEntry ? 1 : 0)
                    .offset(y: animateEntry ? 0 : 14)
            }
        }
    }

    @ViewBuilder
    private var scrollContent: some View {
        VStack(spacing: 14) {
            if let event = singleEventMode {
                eventInfoCard(event: event)
            } else {
                eventSelector
            }

            if showStats || singleEventMode != nil {
                statsGrid
            }

            searchAndFilterRow
            attendeesSection

            Color.clear.frame(height: singleEventMode != nil ? 110 : 32)
        }
    }

    // MARK: - Sheet content router

    @ViewBuilder
    private func sheetContent(for sheet: RegistrationsSheet) -> some View {
        switch sheet {
        case .scanner:
            if let event = selectedEvent {
                QRCodeScannerView(event: event)
            }
        case .registration(let registration):
            RegistrationDetailView(
                registration: registration,
                eventName: eventTitles[registration.eventId] ?? "Unknown Event",
                userImage: userProfiles[registration.uid]?.profileImageURL,
                isPresented: Binding(
                    get: { activeSheet != nil },
                    set: { if !$0 { activeSheet = nil } }
                )
            )
        case .edit:
            if let event = singleEventMode {
                CreateEventView(eventToEdit: event)
            }
        case .export:
            if let url = csvFileURL {
                ShareSheet(items: [url])
            }
        case .filter:
            RegistrationFilterSheet(
                availableYears: availableYears,
                availableDepts: availableDepts,
                initialYear: selectedYear,
                initialDept: selectedDept,
                onApply: { newYear, newDept in
                    selectedYear = newYear
                    selectedDept = newDept
                    applyFilters()
                }
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
    }

    // MARK: - Top bar

    @ViewBuilder
    private var topBar: some View {
        HStack(spacing: 12) {
            if singleEventMode != nil {
                backButton
            }

            topBarHeading

            Spacer()

            topBarActions
        }
    }

    @ViewBuilder
    private var topBarHeading: some View {
        if singleEventMode != nil {
            singleModeHeading
        } else {
            normalModeHeading
        }
    }

    private var singleModeHeading: some View {
        VStack(alignment: .leading, spacing: -1) {
            kickerPill(icon: "person.2.fill", text: "ATTENDEES")
            Text("Manage")
                .font(.system(size: 18, weight: .heavy))
                .foregroundStyle(Color.black)
                .padding(.top, 2)
        }
    }

    private var normalModeHeading: some View {
        VStack(alignment: .leading, spacing: -2) {
            kickerPill(icon: "chart.bar.fill", text: title.uppercased())
                .padding(.bottom, 4)
            Text("Your attendees.")
                .font(.system(size: 22, weight: .heavy))
                .foregroundStyle(Color.black)
        }
    }

    private func kickerPill(icon: String, text: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 8, weight: .black))
            Text(text)
                .font(.system(size: 9, weight: .heavy))
                .tracking(1.4)
        }
        .foregroundStyle(Color.thriveOrange)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Capsule().fill(Color.thriveOrange.opacity(0.10)))
    }

    private var backButton: some View {
        Button { dismiss() } label: {
            chromeCircle(icon: "chevron.left", size: 14, frame: 38)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var topBarActions: some View {
        HStack(spacing: 8) {
            exportButton
            if let event = singleEventMode {
                moreMenu(event: event)
            } else {
                refreshButton
            }
        }
    }

    private var exportButton: some View {
        Button {
            let g = UIImpactFeedbackGenerator(style: .light)
            g.impactOccurred()
            exportToCSV()
        } label: {
            chromeCircle(icon: "square.and.arrow.up", size: 13, frame: 36)
        }
        .buttonStyle(.plain)
    }

    private var refreshButton: some View {
        Button {
            let g = UIImpactFeedbackGenerator(style: .light)
            g.impactOccurred()
            Task { await loadRegistrations() }
        } label: {
            chromeCircle(icon: "arrow.triangle.2.circlepath", size: 13, frame: 36)
        }
        .buttonStyle(.plain)
    }

    private func moreMenu(event: EventModel) -> some View {
        Menu {
            Button { activeSheet = .edit } label: {
                Label("Edit details", systemImage: "pencil")
            }
            Button(role: .destructive) {
                Task { await deleteCurrentEvent(event) }
            } label: {
                Label("Delete event", systemImage: "trash")
            }
        } label: {
            chromeCircle(icon: "ellipsis", size: 13, frame: 36)
        }
    }

    private func chromeCircle(icon: String, size: CGFloat, frame: CGFloat) -> some View {
        Image(systemName: icon)
            .font(.system(size: size, weight: .black))
            .foregroundStyle(Color.black)
            .frame(width: frame, height: frame)
            .background(Circle().fill(Color.white))
            .overlay(Circle().stroke(Color.black.opacity(0.06), lineWidth: 1))
            .shadow(color: Color.black.opacity(0.04), radius: 4, x: 0, y: 2)
    }

    // MARK: - Event info card (single mode)

    private func eventInfoCard(event: EventModel) -> some View {
        HStack(spacing: 12) {
            Group {
                if let url = URL(string: event.imageName), url.scheme != nil {
                    AsyncImage(url: url) { image in
                        image.resizable().scaledToFill()
                    } placeholder: {
                        eventThumbPlaceholder
                    }
                } else {
                    Image(event.imageName).resizable().scaledToFill()
                }
            }
            .frame(width: 56, height: 56)
            .clipped()
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                Text(event.title)
                    .font(.system(size: 15, weight: .black))
                    .foregroundStyle(Color.black)
                    .lineLimit(2)
                    .tracking(-0.2)

                HStack(spacing: 8) {
                    HStack(spacing: 3) {
                        Image(systemName: "calendar")
                            .font(.system(size: 9, weight: .heavy))
                        Text(event.date)
                            .font(.system(size: 11, weight: .heavy))
                    }
                    HStack(spacing: 3) {
                        Image(systemName: "clock")
                            .font(.system(size: 9, weight: .heavy))
                        Text(event.time)
                            .font(.system(size: 11, weight: .heavy))
                    }
                }
                .foregroundStyle(Color.thriveOrange)
            }

            Spacer(minLength: 0)
        }
        .padding(12)
        .background(unifiedCard)
    }

    private var eventThumbPlaceholder: some View {
        ZStack {
            LinearGradient(
                colors: [Color.thriveOrange.opacity(0.20), Color.thriveOrange.opacity(0.06)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Image(systemName: "calendar")
                .font(.system(size: 22, weight: .black))
                .foregroundStyle(Color.thriveOrange.opacity(0.45))
        }
    }

    // MARK: - Event selector (normal mode)

    private var eventSelector: some View {
        VStack(spacing: 0) {
            Button {
                let g = UIImpactFeedbackGenerator(style: .light)
                g.impactOccurred()
                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                    isSelectorExpanded.toggle()
                }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "calendar")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.black.opacity(0.55))
                        .frame(width: 22)

                    VStack(alignment: .leading, spacing: 1) {
                        Text("EVENT")
                            .font(.system(size: 9, weight: .heavy))
                            .tracking(1.2)
                            .foregroundStyle(Color.thriveOrange)
                        Text(selectedEvent?.title ?? "Loading…")
                            .font(.system(size: 15, weight: .heavy))
                            .foregroundStyle(Color.black)
                            .lineLimit(1)
                    }

                    Spacer()

                    Image(systemName: "chevron.down")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color.black.opacity(0.55))
                        .rotationEffect(.degrees(isSelectorExpanded ? 180 : 0))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if isSelectorExpanded {
                Divider().padding(.horizontal, 14)

                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(events) { event in
                            Button {
                                selectEvent(event)
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: selectedEvent?.id == event.id ? "circle.inset.filled" : "circle")
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundStyle(selectedEvent?.id == event.id ? Color.thriveOrange : Color.black.opacity(0.25))

                                    Text(event.title)
                                        .font(.system(size: 13, weight: .heavy))
                                        .foregroundStyle(selectedEvent?.id == event.id ? Color.thriveOrange : Color.black.opacity(0.85))
                                        .lineLimit(1)

                                    Spacer()
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .frame(maxHeight: 200)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .background(unifiedCard)
    }

    // MARK: - Stats grid (3-card row)

    private var statsGrid: some View {
        HStack(spacing: 8) {
            statCard(
                value: "\(totalCount)",
                label: "TOTAL",
                icon: "person.3.fill",
                accent: Color.thriveOrange
            )
            statCard(
                value: "\(confirmedCount)",
                label: "CONFIRMED",
                icon: "checkmark.seal.fill",
                accent: Color.green
            )
            statCard(
                value: "\(todayCount)",
                label: "TODAY",
                icon: "sparkles",
                accent: Color.black
            )
        }
    }

    private func statCard(value: String, label: String, icon: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                ZStack {
                    Circle().fill(accent.opacity(0.12)).frame(width: 28, height: 28)
                    Image(systemName: icon)
                        .font(.system(size: 11, weight: .black))
                        .foregroundStyle(accent)
                }
                Spacer()
            }

            Text(value)
                .font(.system(size: 26, weight: .black))
                .foregroundStyle(Color.black)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
                .padding(.top, 2)

            Text(label)
                .font(.system(size: 9, weight: .heavy))
                .tracking(0.8)
                .foregroundStyle(Color.black.opacity(0.55))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(unifiedCard)
    }

    // MARK: - Search + Filter button row

    private var searchAndFilterRow: some View {
        HStack(spacing: 8) {
            searchField
            filterButton
        }
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Color.black.opacity(0.55))

            TextField("Search candidates…", text: $searchText)
                .font(.system(size: 14, weight: .medium))
                .focused($isSearchFocused)
                .autocapitalization(.none)
                .autocorrectionDisabled()
                .onChange(of: searchText) { _, _ in applyFilters() }
                .tint(Color.thriveOrange)

            if !searchText.isEmpty {
                searchClearButton
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(searchFieldBackground)
        .animation(.easeOut(duration: 0.18), value: isSearchFocused)
    }

    private var searchClearButton: some View {
        Button {
            searchText = ""
            applyFilters()
        } label: {
            Image(systemName: "xmark.circle.fill")
                .font(.system(size: 14))
                .foregroundStyle(Color.black.opacity(0.35))
        }
        .buttonStyle(.plain)
    }

    private var searchFieldBackground: some View {
        let strokeColor = isSearchFocused ? Color.thriveOrange.opacity(0.6) : Color.black.opacity(0.06)
        let strokeWidth: CGFloat = isSearchFocused ? 1.5 : 1
        return Capsule()
            .fill(Color.white)
            .overlay(Capsule().stroke(strokeColor, lineWidth: strokeWidth))
            .shadow(color: Color.black.opacity(0.03), radius: 4, x: 0, y: 2)
    }

    private var filterActiveCount: Int {
        (selectedYear != nil ? 1 : 0) + (selectedDept != nil ? 1 : 0)
    }

    private var filterButton: some View {
        Button {
            let g = UIImpactFeedbackGenerator(style: .light)
            g.impactOccurred()
            activeSheet = .filter
        } label: {
            filterButtonLabel
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var filterButtonLabel: some View {
        let isActive = filterActiveCount > 0
        HStack(spacing: 6) {
            Image(systemName: "line.3.horizontal.decrease")
                .font(.system(size: 13, weight: .black))

            if isActive {
                filterCountBadge
            }
        }
        .foregroundStyle(isActive ? Color.thriveOrange : Color.black.opacity(0.65))
        .padding(.horizontal, 14)
        .frame(height: 42)
        .background(filterButtonBackground)
    }

    private var filterCountBadge: some View {
        Text("\(filterActiveCount)")
            .font(.system(size: 11, weight: .heavy))
            .foregroundStyle(Color.white)
            .frame(minWidth: 18, minHeight: 18)
            .background(Circle().fill(Color.thriveOrange))
    }

    private var filterButtonBackground: some View {
        let isActive = filterActiveCount > 0
        let strokeColor = isActive ? Color.thriveOrange.opacity(0.4) : Color.black.opacity(0.06)
        let strokeWidth: CGFloat = isActive ? 1.5 : 1
        return Capsule()
            .fill(Color.white)
            .overlay(Capsule().stroke(strokeColor, lineWidth: strokeWidth))
            .shadow(color: Color.black.opacity(0.03), radius: 4, x: 0, y: 2)
    }

    // MARK: - Attendees section

    private var attendeesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Section header row
            HStack {
                HStack(spacing: 4) {
                    Image(systemName: "person.2.fill")
                        .font(.system(size: 9, weight: .black))
                    Text("ATTENDEES")
                        .font(.system(size: 11, weight: .heavy))
                        .tracking(1.2)
                }
                .foregroundStyle(Color.thriveOrange)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Capsule().fill(Color.thriveOrange.opacity(0.10)))

                Spacer()

                if !filteredRegistrations.isEmpty {
                    Text("\(filteredRegistrations.count)")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundStyle(Color.thriveOrange)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color.thriveOrange.opacity(0.10)))
                }
            }
            .padding(.top, 2)

            attendeesList
        }
    }

    @ViewBuilder
    private var attendeesList: some View {
        if isLoading {
            attendeesLoadingState
        } else if filteredRegistrations.isEmpty {
            attendeesEmptyState
        } else {
            attendeesListContent
        }
    }

    private var attendeesLoadingState: some View {
        VStack(spacing: 12) {
            ProgressView().scaleEffect(1.1).tint(Color.thriveOrange)
            Text("Loading registrations…")
                .font(.system(size: 12, weight: .heavy))
                .foregroundStyle(Color.black.opacity(0.55))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 50)
    }

    private var attendeesEmptyState: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle().fill(Color.thriveOrange.opacity(0.12)).frame(width: 64, height: 64)
                Image(systemName: "person.crop.circle.badge.questionmark")
                    .font(.system(size: 24, weight: .black))
                    .foregroundStyle(Color.thriveOrange)
            }
            Text(selectedEvent == nil ? "No event selected" : "No registrations found")
                .font(.system(size: 14, weight: .heavy))
                .foregroundStyle(Color.black.opacity(0.7))
            Text("Try adjusting your filters.")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color.black.opacity(0.45))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
    }

    private var attendeesListContent: some View {
        LazyVStack(spacing: 8) {
            ForEach(filteredRegistrations) { registration in
                attendeeRow(for: registration)
            }
        }
    }

    private func attendeeRow(for registration: RegistrationModel) -> some View {
        RegistrationVIPCard(
            registration: registration,
            eventName: eventTitles[registration.eventId] ?? "Event",
            userImage: userProfiles[registration.uid]?.profileImageURL,
            onTap: {
                let g = UIImpactFeedbackGenerator(style: .light)
                g.impactOccurred()
                activeSheet = .registration(registration)
            }
        )
    }

    // MARK: - Scan CTA

    private var scanCTA: some View {
        Button {
            let g = UIImpactFeedbackGenerator(style: .heavy)
            g.impactOccurred()
            activeSheet = .scanner
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "qrcode.viewfinder")
                    .font(.system(size: 16, weight: .black))
                Text("Scan QR Code")
                    .font(.system(size: 17, weight: .bold))
                Spacer(minLength: 0)
                Image(systemName: "arrow.right")
                    .font(.system(size: 14, weight: .black))
            }
            .padding(.horizontal, 20)
            .foregroundStyle(Color.white)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(
                Capsule().fill(
                    LinearGradient(
                        colors: [Color.thriveOrange, Color.thriveOrange.opacity(0.88)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            )
            .shadow(color: Color.thriveOrange.opacity(0.40), radius: 14, x: 0, y: 8)
        }
        .buttonStyle(RegPressableStyle())
    }

    // MARK: - Unified card background

    private var unifiedCard: some View {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
            .fill(Color.white)
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.black.opacity(0.05), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.03), radius: 6, x: 0, y: 3)
    }

    // MARK: - Logic (preserved)

    private func loadRegistrations() async {
        guard let userId = authViewModel.currentUser?.id else { return }
        isLoading = true
        defer { isLoading = false }

        do {
            let fetchedEvents = try await eventRepository.fetchEventsByOrganizer(userId: userId)
            let sortedEvents = fetchedEvents.sorted { e1, e2 in
                let d1 = dateFrom(string: e1.date) ?? Date.distantPast
                let d2 = dateFrom(string: e2.date) ?? Date.distantPast
                return d1 > d2
            }

            var titles: [String: String] = [:]
            for event in sortedEvents { titles[event.id] = event.title }
            self.eventTitles = titles

            var allRegs: [RegistrationModel] = []
            for event in sortedEvents {
                let regs = try await registrationRepository.fetchEventRegistrations(eventId: event.id)
                allRegs.append(contentsOf: regs)
            }

            let userIds = Array(Set(allRegs.map { $0.uid }))
            let users = try await userRepository.fetchMultipleUsers(userIds: userIds)
            var profiles: [String: UserModel] = [:]
            for user in users { profiles[user.id] = user }

            await MainActor.run {
                self.events = sortedEvents
                self.userProfiles = profiles
                self.allRegistrations = allRegs.sorted(by: { $0.registeredAt > $1.registeredAt })

                if let lockedEvent = singleEventMode {
                    self.selectedEvent = lockedEvent
                } else if self.selectedEvent == nil {
                    self.selectedEvent = sortedEvents.first
                }

                applyFilters()
            }
        } catch {
            print("Error: \(error)")
        }
    }

    private func applyFilters() {
        guard let currentEvent = selectedEvent else {
            filteredRegistrations = []
            availableYears = []
            availableDepts = []
            return
        }

        var results = allRegistrations.filter { $0.eventId == currentEvent.id }

        let years = Set(results.compactMap { $0.yearOfStudy }).sorted()
        let depts = Set(results.compactMap { $0.department }).sorted()
        availableYears = years
        availableDepts = depts

        if let year = selectedYear {
            results = results.filter { $0.yearOfStudy == year }
        }

        if let dept = selectedDept {
            results = results.filter { $0.department == dept }
        }

        if !searchText.isEmpty {
            results = results.filter {
                $0.userName.localizedCaseInsensitiveContains(searchText) ||
                $0.userEmail.localizedCaseInsensitiveContains(searchText)
            }
        }

        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
            filteredRegistrations = results
        }
    }

    private func dateFrom(string: String) -> Date? {
        let formatter = DateFormatter()
        let formats = ["d MMM yyyy", "dd MMM yyyy", "MMM d, yyyy", "yyyy-MM-dd"]
        for format in formats {
            formatter.dateFormat = format
            if let date = formatter.date(from: string) { return date }
        }
        return nil
    }

    private func selectEvent(_ event: EventModel) {
        let g = UIImpactFeedbackGenerator(style: .light)
        g.impactOccurred()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            selectedEvent = event
            isSelectorExpanded = false
            selectedYear = nil
            selectedDept = nil
            applyFilters()
        }
    }

    private func deleteCurrentEvent(_ event: EventModel) async {
        do {
            try await eventRepository.deleteEvent(eventId: event.eventId)
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            await MainActor.run { dismiss() }
        } catch {
            print("Error deleting event: \(error)")
        }
    }

    // MARK: - CSV export

    private func exportToCSV() {
        var csvString = "Event Name,User Name,User Email,Contact Number,Course,Department,Year of Study,Section,Registration No,College Email,Faculty Advisor,FA Number,Specialization,Ticket Number,Registration Date\n"

        for reg in filteredRegistrations {
            let eventName = escapeCSV(eventTitles[reg.eventId] ?? "")
            let name = escapeCSV(reg.userName)
            let email = escapeCSV(reg.userEmail)
            let contact = escapeCSV(reg.contactNumber ?? "")
            let course = escapeCSV(reg.course ?? "")
            let department = escapeCSV(reg.department ?? "")
            let year = escapeCSV(reg.yearOfStudy ?? "")
            let section = escapeCSV(reg.section ?? "")
            let regNo = escapeCSV(reg.registrationNo ?? "")
            let collegeEmail = escapeCSV(reg.collegeEmailID ?? "")
            let facultyAdvisor = escapeCSV(reg.facultyAdvisor ?? "")
            let faNumber = escapeCSV(reg.faNumber ?? "")
            let specialization = escapeCSV(reg.specialization ?? "")
            let ticketNumber = escapeCSV(reg.ticketNumber ?? "")
            let dateString = reg.registeredAt.formatted(date: .numeric, time: .shortened)

            csvString += "\(eventName),\(name),\(email),\(contact),\(course),\(department),\(year),\(section),\(regNo),\(collegeEmail),\(facultyAdvisor),\(faNumber),\(specialization),\(ticketNumber),\(dateString)\n"
        }

        let fileName = "registrations_export_\(Int(Date().timeIntervalSince1970)).csv"
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)

        do {
            try csvString.write(to: tempURL, atomically: true, encoding: .utf8)
            csvFileURL = tempURL
            activeSheet = .export
        } catch {
            print("Failed to write CSV: \(error)")
        }
    }

    private func escapeCSV(_ string: String) -> String {
        let escaped = string.replacingOccurrences(of: "\"", with: "\"\"")
        return "\"\(escaped)\""
    }
}

// MARK: - Sheet enum (collapses 5 sheet modifiers into 1)

enum RegistrationsSheet: Identifiable {
    case scanner
    case registration(RegistrationModel)
    case edit
    case export
    case filter

    var id: String {
        switch self {
        case .scanner: return "scanner"
        case .registration(let r): return "registration-\(r.id)"
        case .edit: return "edit"
        case .export: return "export"
        case .filter: return "filter"
        }
    }
}

// MARK: - Pressable style

private struct RegPressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.easeOut(duration: 0.18), value: configuration.isPressed)
    }
}

// MARK: - Filter sheet

struct RegistrationFilterSheet: View {
    let availableYears: [String]
    let availableDepts: [String]
    let initialYear: String?
    let initialDept: String?
    let onApply: (String?, String?) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var tempYear: String?
    @State private var tempDept: String?

    init(
        availableYears: [String],
        availableDepts: [String],
        initialYear: String?,
        initialDept: String?,
        onApply: @escaping (String?, String?) -> Void
    ) {
        self.availableYears = availableYears
        self.availableDepts = availableDepts
        self.initialYear = initialYear
        self.initialDept = initialDept
        self.onApply = onApply
        _tempYear = State(initialValue: initialYear)
        _tempDept = State(initialValue: initialDept)
    }

    private var activeCount: Int {
        (tempYear != nil ? 1 : 0) + (tempDept != nil ? 1 : 0)
    }

    var body: some View {
        ZStack {
            Color(uiColor: .systemGroupedBackground).ignoresSafeArea()
            sheetLayout
        }
    }

    private var sheetLayout: some View {
        VStack(spacing: 0) {
            header
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 12)

            scrollableSections

            bottomBar
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 18)
                .background(bottomBarFade)
        }
    }

    private var scrollableSections: some View {
        ScrollView(showsIndicators: false) {
            sectionsContent
                .padding(.horizontal, 16)
                .padding(.top, 4)
        }
    }

    @ViewBuilder
    private var sectionsContent: some View {
        VStack(spacing: 18) {
            if !availableYears.isEmpty {
                yearSection
            }
            if !availableDepts.isEmpty {
                deptSection
            }
            if availableYears.isEmpty && availableDepts.isEmpty {
                emptyState
            }
            Color.clear.frame(height: 12)
        }
    }

    private var yearSection: some View {
        section(
            title: "YEAR OF STUDY",
            icon: "calendar",
            options: availableYears,
            selected: tempYear
        ) { year in
            let g = UIImpactFeedbackGenerator(style: .light)
            g.impactOccurred()
            withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                tempYear = (tempYear == year) ? nil : year
            }
        }
    }

    private var deptSection: some View {
        section(
            title: "DEPARTMENT",
            icon: "building.2",
            options: availableDepts,
            selected: tempDept
        ) { dept in
            let g = UIImpactFeedbackGenerator(style: .light)
            g.impactOccurred()
            withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                tempDept = (tempDept == dept) ? nil : dept
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "line.3.horizontal.decrease")
                .font(.system(size: 32, weight: .black))
                .foregroundStyle(Color.thriveOrange.opacity(0.5))
            Text("No filters available")
                .font(.system(size: 14, weight: .heavy))
                .foregroundStyle(Color.black.opacity(0.7))
            Text("Add registrations first.")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color.black.opacity(0.45))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }

    private var bottomBarFade: LinearGradient {
        LinearGradient(
            colors: [
                Color(uiColor: .systemGroupedBackground).opacity(0),
                Color(uiColor: .systemGroupedBackground)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: -2) {
                HStack(spacing: 4) {
                    Image(systemName: "line.3.horizontal.decrease")
                        .font(.system(size: 8, weight: .black))
                    Text("FILTERS")
                        .font(.system(size: 9, weight: .heavy))
                        .tracking(1.4)
                }
                .foregroundStyle(Color.thriveOrange)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Capsule().fill(Color.thriveOrange.opacity(0.10)))
                .padding(.bottom, 6)

                Text("Refine.")
                    .font(.system(size: 24, weight: .heavy))
                    .foregroundStyle(Color.black)
            }

            Spacer()

            Button {
                let g = UIImpactFeedbackGenerator(style: .light)
                g.impactOccurred()
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .black))
                    .foregroundStyle(Color.black)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(Color.white))
                    .overlay(Circle().stroke(Color.black.opacity(0.06), lineWidth: 1))
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Section

    private func section(
        title: String,
        icon: String,
        options: [String],
        selected: String?,
        onTap: @escaping (String) -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeaderPill(title: title, icon: icon)
            chipsFlow(options: options, selected: selected, onTap: onTap)
        }
        .padding(16)
        .background(sectionCardBackground)
    }

    private func sectionHeaderPill(title: String, icon: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 9, weight: .black))
            Text(title)
                .font(.system(size: 11, weight: .heavy))
                .tracking(1.4)
        }
        .foregroundStyle(Color.thriveOrange)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Capsule().fill(Color.thriveOrange.opacity(0.10)))
    }

    private func chipsFlow(
        options: [String],
        selected: String?,
        onTap: @escaping (String) -> Void
    ) -> some View {
        FilterFlowLayout(spacing: 8) {
            ForEach(options, id: \.self) { option in
                filterChip(option: option, isSelected: selected == option, onTap: onTap)
            }
        }
    }

    private func filterChip(
        option: String,
        isSelected: Bool,
        onTap: @escaping (String) -> Void
    ) -> some View {
        Button {
            onTap(option)
        } label: {
            filterChipLabel(option: option, isSelected: isSelected)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func filterChipLabel(option: String, isSelected: Bool) -> some View {
        let textColor: Color = isSelected ? Color.white : Color.thriveOrange
        let fillColor: Color = isSelected ? Color.thriveOrange : Color.thriveOrange.opacity(0.08)
        let strokeColor: Color = isSelected ? Color.clear : Color.thriveOrange.opacity(0.20)

        HStack(spacing: 5) {
            if isSelected {
                Image(systemName: "checkmark")
                    .font(.system(size: 9, weight: .black))
            }
            Text(option)
                .font(.system(size: 13, weight: .heavy))
        }
        .foregroundStyle(textColor)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Capsule().fill(fillColor))
        .overlay(Capsule().stroke(strokeColor, lineWidth: 1))
    }

    private var sectionCardBackground: some View {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
            .fill(Color.white)
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.black.opacity(0.05), lineWidth: 1)
            )
    }

    // MARK: - Bottom bar (Reset + Apply)

    private var bottomBar: some View {
        HStack(spacing: 10) {
            resetButton
            applyButton
        }
    }

    private var resetButton: some View {
        Button {
            let g = UIImpactFeedbackGenerator(style: .light)
            g.impactOccurred()
            withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                tempYear = nil
                tempDept = nil
            }
        } label: {
            resetButtonLabel
        }
        .buttonStyle(.plain)
        .disabled(activeCount == 0)
    }

    private var resetButtonLabel: some View {
        HStack(spacing: 6) {
            Image(systemName: "arrow.counterclockwise")
                .font(.system(size: 13, weight: .black))
            Text("Reset")
                .font(.system(size: 14, weight: .heavy))
        }
        .foregroundStyle(Color.black.opacity(activeCount == 0 ? 0.30 : 0.75))
        .frame(height: 50)
        .padding(.horizontal, 18)
        .background(Capsule().fill(Color.white))
        .overlay(Capsule().stroke(Color.black.opacity(0.08), lineWidth: 1))
    }

    private var applyButton: some View {
        Button {
            let g = UIImpactFeedbackGenerator(style: .heavy)
            g.impactOccurred()
            onApply(tempYear, tempDept)
            dismiss()
        } label: {
            applyButtonLabel
        }
        .buttonStyle(RegPressableStyle())
    }

    @ViewBuilder
    private var applyButtonLabel: some View {
        HStack(spacing: 8) {
            Text("Apply")
                .font(.system(size: 16, weight: .bold))
            if activeCount > 0 {
                Text("(\(activeCount))")
                    .font(.system(size: 13, weight: .heavy))
                    .opacity(0.85)
            }
            Spacer(minLength: 0)
            Image(systemName: "checkmark")
                .font(.system(size: 14, weight: .black))
        }
        .padding(.horizontal, 18)
        .foregroundStyle(Color.white)
        .frame(maxWidth: .infinity)
        .frame(height: 50)
        .background(applyButtonBackground)
        .shadow(color: Color.thriveOrange.opacity(0.40), radius: 12, x: 0, y: 6)
    }

    private var applyButtonBackground: some View {
        Capsule().fill(
            LinearGradient(
                colors: [Color.thriveOrange, Color.thriveOrange.opacity(0.88)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
    }
}

// MARK: - FlowLayout for filter chips

private struct FilterFlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = computeRows(proposal: proposal, subviews: subviews)
        let height = rows.last?.maxY ?? 0
        return CGSize(width: proposal.width ?? 0, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = computeRows(proposal: proposal, subviews: subviews)
        for row in rows {
            for element in row.elements {
                element.subview.place(at: CGPoint(x: bounds.minX + element.x, y: bounds.minY + element.y), proposal: .unspecified)
            }
        }
    }

    struct Row { var elements: [Element]; var maxY: CGFloat }
    struct Element { var subview: LayoutSubview; var x: CGFloat; var y: CGFloat }

    func computeRows(proposal: ProposedViewSize, subviews: Subviews) -> [Row] {
        var rows: [Row] = []
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var currentRowHeight: CGFloat = 0
        var currentElements: [Element] = []

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX + size.width > (proposal.width ?? 0) {
                rows.append(Row(elements: currentElements, maxY: currentY + currentRowHeight))
                currentX = 0
                currentY += currentRowHeight + spacing
                currentRowHeight = 0
                currentElements = []
            }
            currentElements.append(Element(subview: subview, x: currentX, y: currentY))
            currentX += size.width + spacing
            currentRowHeight = max(currentRowHeight, size.height)
        }
        if !currentElements.isEmpty {
            rows.append(Row(elements: currentElements, maxY: currentY + currentRowHeight))
        }
        return rows
    }
}

// MARK: - ShareSheet UIKit Wrapper

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - Compact attendee row

struct RegistrationVIPCard: View {
    let registration: RegistrationModel
    let eventName: String
    var userImage: String?
    let onTap: () -> Void

    private var statusColor: Color {
        switch (registration.status ?? "pending").lowercased() {
        case "confirmed": return Color.green
        case "pending": return Color.thriveOrange
        case "cancelled": return Color.red
        default: return Color.black.opacity(0.4)
        }
    }

    private var statusLabel: String {
        (registration.status ?? "pending").uppercased()
    }

    private var subtitleText: String {
        let dept = registration.department ?? ""
        let year = registration.yearOfStudy ?? ""
        if !dept.isEmpty && !year.isEmpty {
            return "\(dept) · \(year)"
        }
        if !dept.isEmpty { return dept }
        if !year.isEmpty { return year }
        return registration.userEmail
    }

    var body: some View {
        Button(action: onTap) {
            cardContent
        }
        .buttonStyle(.plain)
    }

    private var cardContent: some View {
        HStack(spacing: 12) {
            avatar
            infoColumn
            Spacer(minLength: 8)
            statusPill
            chevron
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(cardBackground)
    }

    private var avatar: some View {
        ZStack {
            if let imageUrl = userImage, !imageUrl.isEmpty, let url = URL(string: imageUrl) {
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    avatarFallback
                }
            } else {
                avatarFallback
            }
        }
        .frame(width: 42, height: 42)
        .clipShape(Circle())
    }

    private var infoColumn: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(registration.userName)
                .font(.system(size: 14, weight: .heavy))
                .foregroundStyle(Color.black)
                .lineLimit(1)

            Text(subtitleText)
                .font(.system(size: 11, weight: .heavy))
                .foregroundStyle(Color.black.opacity(0.5))
                .lineLimit(1)
                .truncationMode(.middle)
        }
    }

    private var statusPill: some View {
        HStack(spacing: 3) {
            Circle().fill(statusColor).frame(width: 5, height: 5)
            Text(statusLabel)
                .font(.system(size: 9, weight: .heavy))
                .tracking(0.6)
                .lineLimit(1)
        }
        .foregroundStyle(statusColor)
        .padding(.horizontal, 7)
        .padding(.vertical, 4)
        .background(Capsule().fill(statusColor.opacity(0.10)))
    }

    private var chevron: some View {
        Image(systemName: "chevron.right")
            .font(.system(size: 11, weight: .black))
            .foregroundStyle(Color.black.opacity(0.30))
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(Color.white)
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.black.opacity(0.04), lineWidth: 1)
            )
    }

    private var avatarFallback: some View {
        ZStack {
            Circle().fill(Color.thriveOrange.opacity(0.12))
            Text(registration.userName.prefix(1).uppercased())
                .font(.system(size: 16, weight: .black))
                .foregroundStyle(Color.thriveOrange)
        }
    }
}
