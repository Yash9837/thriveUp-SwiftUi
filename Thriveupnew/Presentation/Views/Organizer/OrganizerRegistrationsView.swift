//
//  OrganizerRegistrationsView.swift
//  ThriveUp
//
//  Premium "Quirky" Design
//  - Event Selector Only (No Global View)
//  - Auto-selects Most Recent Event
//  - Academic Filters
//

import SwiftUI

struct OrganizerRegistrationsView: View {
    var title: String = "Registrations"
    var showStats: Bool = false
    var singleEventMode: EventModel? = nil // New property for locking to an event
    
    @StateObject private var eventRepository = EventRepository()
    @StateObject private var registrationRepository = RegistrationRepository()
    @StateObject private var userRepository = UserRepository()
    @EnvironmentObject var authViewModel: AuthViewModel
    
    // Data State
    @State private var allRegistrations: [RegistrationModel] = []
    @State private var events: [EventModel] = []
    @State private var filteredRegistrations: [RegistrationModel] = []
    @State private var userProfiles: [String: UserModel] = [:]
    @State private var selectedRegistration: RegistrationModel?
    @State private var eventTitles: [String: String] = [:]
    
    // Selector State
    @State private var selectedEvent: EventModel? = nil
    @State private var isSelectorExpanded = false
    
    // Filter Options
    @State private var availableYears: [String] = []
    @State private var availableDepts: [String] = []
    
    // UI State
    @State private var isLoading = false
    @State private var searchText = ""
    @State private var selectedYear: String? = nil
    @State private var selectedDept: String? = nil
    
    // Animation
    @State private var animateEntry = false
    
    // Export State
    @State private var showExportSheet = false
    @State private var csvFileURL: URL? = nil
    
    // Scanner State
    // Scanner State
    @State private var showScanner = false
    
    // Tab State
    @State private var selectedTab = "People"
    
    // Edit State
    @State private var showEditSheet = false
    @Environment(\.dismiss) var dismiss // For dismissing single event view
    @Namespace private var namespace
    
    var body: some View {
        ZStack {
            // MARK: - Canvas Background
            Color(uiColor: .systemGroupedBackground)
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header (Fixed)
                headerView
                
                // Scrollable Content
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 24) {
                        
                        // 1. Selector (Only if NOT in single event mode)
                        if singleEventMode == nil {
                            selectorView
                                .padding(.top, 10)
                                .offset(y: animateEntry ? 0 : 20)
                                .opacity(animateEntry ? 1 : 0)
                        } else {
                            // 1. Professional Stats (Single Event Mode)
                            if showStats {
                                statsSection
                                    .padding(.top, 24) // Add space below image
                                    .padding(.horizontal, 20)
                                    .offset(y: animateEntry ? 0 : 20)
                                    .opacity(animateEntry ? 1 : 0)
                            }
                        }
                        
                        // 1.5 Stats Section for Global (Conditional)
                        if singleEventMode == nil && showStats {
                             statsSection
                                .padding(.horizontal, 20)
                                .offset(y: animateEntry ? 0 : 25)
                                .opacity(animateEntry ? 1 : 0)
                        }
                        
                        // 2. Academic Filters
                        filterSection
                            .offset(y: animateEntry ? 0 : 30)
                            .opacity(animateEntry ? 1 : 0)
                        
                        // 3. List Content
                        listContent
                            .offset(y: animateEntry ? 0 : 40)
                            .opacity(animateEntry ? 1 : 0)
                            .padding(.bottom, 100) // Space for FAB
                        
                        Spacer(minLength: 50)
                    }
                }
            }
            
            // MARK: - Floating Action Button (Single Event Mode Only)
            if singleEventMode != nil {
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
                                    .font(.system(size: 13, weight: .heavy))
                                    .tracking(1)
                                    .foregroundStyle(.white.opacity(0.8))
                                
                                Text("Scan QR Code")
                                    .font(.system(size: 20, weight: .bold))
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
                        .padding(20)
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
        }
        .onAppear {
            Task { await loadRegistrations() }
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                animateEntry = true
            }
        }
        .sheet(isPresented: $showScanner) {
            if let event = selectedEvent {
                QRCodeScannerView(event: event)
            }
        }
        .sheet(item: $selectedRegistration) { registration in
            RegistrationDetailView(
                registration: registration,
                eventName: eventTitles[registration.eventId] ?? "Unknown Event",
                userImage: userProfiles[registration.uid]?.profileImageURL,
                isPresented: Binding(
                    get: { selectedRegistration != nil },
                    set: { if !$0 { selectedRegistration = nil } }
                )
            )
        }
        .sheet(isPresented: $showEditSheet) {
            if let event = singleEventMode {
                CreateEventView(eventToEdit: event)
            }
        }
    }
    
    // MARK: - Subviews
    
    // ... existing body ...
    
    // MARK: - Subviews
    
    private var headerView: some View {
        ZStack(alignment: .bottom) {
            // Background
            if let event = singleEventMode {
                // HERO HEADER MODE
                ZStack(alignment: .bottom) {
                    GeometryReader { geo in
                        AsyncImage(url: URL(string: event.imageName)) { image in
                            image.resizable().aspectRatio(contentMode: .fill)
                        } placeholder: {
                            Color.black
                        }
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()
                    }
                    
                    // Gradient
                    LinearGradient(
                        colors: [.black.opacity(0.9), .black.opacity(0.5), .clear],
                        startPoint: .bottom,
                        endPoint: .top
                    )
                }
                .frame(height: 320)
                .ignoresSafeArea(edges: .top)
            } else {
                // NORMAL MODE
                Color(uiColor: .systemGroupedBackground)
                    .frame(height: 80) // Placeholder height
            }
            
            // Content
            HStack(alignment: .bottom) {
                if let event = singleEventMode {
                    // Single Event Title
                    HStack(spacing: 16) {
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "chevron.left.circle.fill")
                                .font(.system(size: 32))
                                .foregroundStyle(.white.opacity(0.8))
                        }
                        
                        VStack(alignment: .leading, spacing: 6) {
                            Text(event.title)
                                .font(.system(size: 26, weight: .heavy))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                                .shadow(radius: 2)
                            
                            Label(event.date, systemImage: "calendar")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(.white.opacity(0.8))
                        }
                    }
                } else {
                    // Standard Title
                    Text(title)
                        .font(.system(size: 38, weight: .black))
                        .foregroundStyle(Color.primary)
                }
                
                Spacer()
                
                HStack(spacing: 12) {
                    // Export CSV Button (Visible in both modes)
                    Button {
                        let generator = UIImpactFeedbackGenerator(style: .medium)
                        generator.impactOccurred()
                        exportToCSV()
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .background(Color.blue)
                            .clipShape(Circle())
                            .shadow(color: Color.blue.opacity(0.3), radius: 5, x: 0, y: 2)
                    }
                    .sheet(isPresented: $showExportSheet) {
                        if let url = csvFileURL {
                            ShareSheet(items: [url])
                        }
                    }
                    
                    // Options Button (Single Mode) or Refresh (Normal Mode)
                    if let event = singleEventMode {
                        Menu {
                            Button {
                                showEditSheet = true
                            } label: {
                                Label("Edit Details", systemImage: "pencil")
                            }
                            
                            Button(role: .destructive) {
                                Task { await deleteCurrentEvent(event) }
                            } label: {
                                Label("Delete Event", systemImage: "trash")
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle.fill")
                                .font(.system(size: 32)) // Match back button size style
                                .foregroundStyle(.white.opacity(0.8))
                        }
                    } else {
                         // Refresh Button (Normal Mode)
                        Button {
                            let generator = UIImpactFeedbackGenerator(style: .medium)
                            generator.impactOccurred()
                            Task { await loadRegistrations() }
                        } label: {
                            Image(systemName: "arrow.clockwise")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 40, height: 40)
                                .background(Color.black)
                                .clipShape(Circle())
                                .rotationEffect(.degrees(isLoading ? 360 : 0))
                                .shadow(color: Color.black.opacity(0.1), radius: 5, x: 0, y: 2)
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, singleEventMode != nil ? 60 : 20)
            .padding(.bottom, 20)
        }
    }
    
    // ... selectorView, statsSection, filterSection, listContent ...
    
    // Logic Extension
    
    private func deleteCurrentEvent(_ event: EventModel) async {
        do {
            // Delete logic using repository
            try await eventRepository.deleteEvent(eventId: event.eventId)
            // Haptic
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.success)
            // Dismiss View
            await MainActor.run {
                dismiss()
            }
        } catch {
            print("Error deleting event: \(error)")
        }
    }
    
    // ... existing logic ...
    
    
    private var selectorView: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                toggleSelector()
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("SELECTED EVENT")
                            .font(.system(size: 11, weight: .heavy))
                            .tracking(1)
                            .foregroundStyle(.white.opacity(0.6))
                        
                        Text(selectedEvent?.title ?? "Loading...")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                    }
                    
                    Spacer()
                    
                    Image(systemName: "chevron.down.circle.fill")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(.white)
                        .rotationEffect(.degrees(isSelectorExpanded ? 180 : 0))
                }
                .padding(20)
                .contentShape(Rectangle())
            }
            .buttonStyle(PlainButtonStyle())
            
            if isSelectorExpanded {
                VStack(spacing: 0) {
                    Divider()
                        .background(Color.white.opacity(0.15))
                        .padding(.horizontal, 20)
                    
                    ScrollView {
                        VStack(alignment: .leading, spacing: 8) {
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
                                            Image(systemName: "checkmark")
                                                .foregroundStyle(Color.green)
                                        }
                                    }
                                    .padding(.vertical, 8)
                                }
                            }
                        }
                        .padding(20)
                    }
                    .frame(maxHeight: 220)
                }
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .background(
            LinearGradient(colors: [Color(white: 0.15), .black], startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: 28))
        .shadow(color: Color.black.opacity(0.2), radius: 12, x: 0, y: 6)
        .padding(.horizontal, 20)
        .animation(.spring(response: 0.35, dampingFraction: 0.7), value: isSelectorExpanded)
    }
    
    private var statsSection: some View {
        HStack(spacing: 0) {
            // Label
            HStack(spacing: 8) {
                Image(systemName: "chart.bar.doc.horizontal.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(.blue)
                
                Text("Total Registrations")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            // Value
            Text("\(filteredRegistrations.count)")
                .font(.system(size: 24, weight: .black))
                .foregroundStyle(.primary)
        }
        .padding(.vertical, 16)
        .padding(.horizontal, 20)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: Color.black.opacity(0.04), radius: 6, x: 0, y: 3)
    }
    
    private var filterSection: some View {
        VStack(spacing: 16) {
            // Search Bar
            HStack {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.gray.opacity(0.7))
                
                TextField("Search candidates...", text: $searchText)
                    .onChange(of: searchText) { _ in applyFilters() }
                
                if !searchText.isEmpty {
                    Button { searchText = "" } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(.gray)
                    }
                }
            }
            .padding(14)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .shadow(color: Color.black.opacity(0.04), radius: 6, x: 0, y: 3)
            
            // Filter Scroll: Year & Dept
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    // "All" Reset Button
                    if selectedYear != nil || selectedDept != nil {
                        Button {
                            withAnimation {
                                selectedYear = nil
                                selectedDept = nil
                                applyFilters()
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "xmark.circle.fill")
                                Text("Clear")
                            }
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Color.red)
                            .clipShape(Capsule())
                        }
                    }
                    
                    // Years Group
                    ForEach(availableYears, id: \.self) { year in
                        filterPill(title: year, isSelected: selectedYear == year) {
                            if selectedYear == year { selectedYear = nil } else { selectedYear = year }
                            applyFilters()
                        }
                    }
                    
                    // Divider if we have depts
                    if !availableYears.isEmpty && !availableDepts.isEmpty {
                        Rectangle().fill(Color.gray.opacity(0.3)).frame(width: 1, height: 24)
                    }
                    
                    // Depts Group
                    ForEach(availableDepts, id: \.self) { dept in
                        filterPill(title: dept, isSelected: selectedDept == dept) {
                            if selectedDept == dept { selectedDept = nil } else { selectedDept = dept }
                            applyFilters()
                        }
                    }
                }
                .padding(.horizontal, 4)
                .padding(.vertical, 4)
            }
        }
        .padding(.horizontal, 20)
    }
    
    private func filterPill(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: { withAnimation { action() } }) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .foregroundStyle(isSelected ? .white : .primary)
                .background(isSelected ? Color.black : Color.white)
                .clipShape(Capsule())
                .shadow(color: Color.black.opacity(0.05), radius: 3, x: 0, y: 3)
        }
    }
    
    private var listContent: some View {
        LazyVStack(spacing: 16) {
            if isLoading {
                VStack(spacing: 16) {
                    ProgressView()
                        .scaleEffect(1.2)
                        .tint(.black)
                    
                    Text("Loading registrations...")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.gray)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 60)
            } else if filteredRegistrations.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "clipboard")
                        .font(.system(size: 44))
                        .foregroundStyle(.gray.opacity(0.3))
                    Text(selectedEvent == nil ? "No events found" : "No registrations found")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.gray.opacity(0.7))
                }
                .padding(.top, 40)
            } else {
                ForEach(filteredRegistrations) { registration in
                    RegistrationVIPCard(
                        registration: registration,
                        eventName: eventTitles[registration.eventId] ?? "Event",
                        userImage: userProfiles[registration.uid]?.profileImageURL,
                        onTap: {
                            selectedRegistration = registration
                        }
                    )
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
        .padding(.horizontal, 20)
    }
    
    // MARK: - Logic
    
    private func loadRegistrations() async {
        guard let userId = authViewModel.currentUser?.id else { return }
        isLoading = true
        defer { isLoading = false }
        
        do {
            // 1. Fetch all events for organizer
            let fetchedEvents = try await eventRepository.fetchEventsByOrganizer(userId: userId)
            
            // Sort events by date (Most Recent First)
            let sortedEvents = fetchedEvents.sorted { e1, e2 in
                let d1 = dateFrom(string: e1.date) ?? Date.distantPast
                let d2 = dateFrom(string: e2.date) ?? Date.distantPast
                return d1 > d2
            }
            
            // 2. Map titles for display
            var titles: [String: String] = [:]
            for event in sortedEvents { titles[event.id] = event.title }
            self.eventTitles = titles
            
            // 3. Fetch all registrations (Pre-fetch all to allow fast switching)
            var allRegs: [RegistrationModel] = []
            for event in sortedEvents {
                let regs = try await registrationRepository.fetchEventRegistrations(eventId: event.id)
                allRegs.append(contentsOf: regs)
            }
            
            // 4. Fetch user profiles
            let userIds = Array(Set(allRegs.map { $0.uid }))
            let users = try await userRepository.fetchMultipleUsers(userIds: userIds)
            var profiles: [String: UserModel] = [:]
            for user in users { profiles[user.id] = user }
            
            await MainActor.run {
                self.events = sortedEvents
                self.userProfiles = profiles
                self.allRegistrations = allRegs.sorted(by: { $0.registeredAt > $1.registeredAt })
                
                self.allRegistrations = allRegs.sorted(by: { $0.registeredAt > $1.registeredAt })
                
                // AUTO SELECT LOGIC
                if let lockedEvent = singleEventMode {
                    // Lock to the passed event
                    self.selectedEvent = lockedEvent
                } else if self.selectedEvent == nil {
                    // Default to most recent
                    self.selectedEvent = sortedEvents.first
                }
                
                applyFilters()
            }
        } catch {
            print("Error: \(error)")
        }
    }
    
    private func applyFilters() {
        // ALWAYS filter by Selected Event
        guard let currentEvent = selectedEvent else {
            filteredRegistrations = []
            availableYears = []
            availableDepts = []
            return
        }
        
        // Start with regs for this event
        var results = allRegistrations.filter { $0.eventId == currentEvent.id }
        
        // Extract Available Filters for THIS event
        let years = Set(results.compactMap { $0.yearOfStudy }).sorted()
        let depts = Set(results.compactMap { $0.department }).sorted()
        availableYears = years
        availableDepts = depts
        
        // 1. Year Filter
        if let year = selectedYear {
            results = results.filter { $0.yearOfStudy == year }
        }
        
        // 2. Dept Filter
        if let dept = selectedDept {
            results = results.filter { $0.department == dept }
        }
        
        // 3. Search
        if !searchText.isEmpty {
            results = results.filter {
                $0.userName.localizedCaseInsensitiveContains(searchText) ||
                $0.userEmail.localizedCaseInsensitiveContains(searchText)
            }
        }
        
        withAnimation {
            filteredRegistrations = results
        }
    }
    
    private func dateFrom(string: String) -> Date? {
        let formatter = DateFormatter()
        // Try various formats
        let formats = [
            "d MMM yyyy",   // "21 Dec 2025"
            "dd MMM yyyy",  // "01 Dec 2025"
            "MMM d, yyyy",  // "Dec 21, 2025"
            "yyyy-MM-dd"    // ISO
        ]
        
        for format in formats {
            formatter.dateFormat = format
            if let date = formatter.date(from: string) { return date }
        }
        return nil
    }
    
    // Actions
    private func toggleSelector() {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
            isSelectorExpanded.toggle()
        }
    }
    
    private func selectEvent(_ event: EventModel) {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
        withAnimation {
            selectedEvent = event
            isSelectorExpanded = false
            applyFilters()
        }
    }
    
    // MARK: - CSV Export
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
            showExportSheet = true
        } catch {
            print("Failed to write CSV: \(error)")
        }
    }
    
    private func escapeCSV(_ string: String) -> String {
        let escaped = string.replacingOccurrences(of: "\"", with: "\"\"")
        return "\"\(escaped)\""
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

// MARK: - Simplified VIP Card
struct RegistrationVIPCard: View {
    let registration: RegistrationModel
    let eventName: String
    var userImage: String?
    let onTap: () -> Void
    
    var body: some View {
        Button {
            onTap()
        } label: {
            HStack(alignment: .center, spacing: 16) {
                // Avatar
                ZStack {
                    if let imageUrl = userImage, !imageUrl.isEmpty {
                        AsyncImage(url: URL(string: imageUrl)) { image in
                            image
                                .resizable()
                                .scaledToFill()
                                .frame(width: 52, height: 52)
                                .clipShape(Circle())
                        } placeholder: {
                            Circle()
                                .fill(Color(uiColor: .systemGray6))
                                .frame(width: 52, height: 52)
                        }
                    } else {
                        Circle()
                            .fill(Color(uiColor: .systemGray6))
                            .frame(width: 52, height: 52)
                        
                        Text(registration.userName.prefix(1).uppercased())
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(.gray)
                    }
                }
                
                // Info
                VStack(alignment: .leading, spacing: 4) {
                    Text(eventName.uppercased())
                        .font(.system(size: 10, weight: .black))
                        .foregroundStyle(.blue)
                        .tracking(0.5)
                        .lineLimit(1)
                    
                    Text(registration.userName)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(.primary)
                    
                    HStack(spacing: 6) {
                        Text(registration.department ?? "Unknown Dept")
                        if let year = registration.yearOfStudy {
                            Text("•")
                            Text(year)
                        }
                    }
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                }
                
                Spacer()
                
                // Chevron
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.gray.opacity(0.4))
            }
            .padding(16)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .shadow(color: Color.black.opacity(0.06), radius: 10, x: 0, y: 4)
        }
        .buttonStyle(PlainButtonStyle())
    }
}
