//
//  OrganizerRegistrationsView.swift
//  ThriveUp
//
//  Premium "Quirky" Design
//  - Pending at Top
//  - Reversible Actions
//  - Profile-style Aesthetics
//

import SwiftUI

struct OrganizerRegistrationsView: View {
    @StateObject private var eventRepository = EventRepository()
    @StateObject private var registrationRepository = RegistrationRepository()
    @EnvironmentObject var authViewModel: AuthViewModel
    
    // Data State
    @State private var allRegistrations: [RegistrationModel] = []
    @State private var events: [EventModel] = []
    @State private var eventTitles: [String: String] = [:]
    @State private var filteredRegistrations: [RegistrationModel] = []
    
    // UI State
    @State private var isLoading = false
    @State private var selectedFilter: RegistrationFilter = .all
    @State private var selectedEvent: EventModel? = nil
    @State private var isSelectorExpanded = false
    @State private var searchText = ""
    
    // Animation
    @State private var animateEntry = false
    @Namespace private var animation // For list transitions
    
    // Export State
    @State private var showExportSheet = false
    @State private var csvFileURL: URL? = nil
    
    enum RegistrationFilter: String, CaseIterable {
        case all = "All"
        case pending = "Pending"
        case confirmed = "Confirmed"
        case cancelled = "Cancelled"
    }
    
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
                        
                        // 1. Black Card Selector (Event Filter)
                        selectorView
                            .padding(.top, 10)
                            .offset(y: animateEntry ? 0 : 20)
                            .opacity(animateEntry ? 1 : 0)
                        
                        // 2. Quirky Stats Row
                        statsRow
                            .offset(y: animateEntry ? 0 : 30)
                            .opacity(animateEntry ? 1 : 0)
                        
                        // 3. Search & Filter
                        filterSection
                            .offset(y: animateEntry ? 0 : 40)
                            .opacity(animateEntry ? 1 : 0)
                        
                        // 4. List Content
                        listContent
                            .offset(y: animateEntry ? 0 : 50)
                            .opacity(animateEntry ? 1 : 0)
                        
                        Spacer(minLength: 100)
                    }
                    .padding(.top, 10)
                }
            }
        }
        .onAppear {
            Task { await loadRegistrations() }
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                animateEntry = true
            }
        }
    }
    
    // MARK: - Subviews
    
    private var headerView: some View {
        HStack(alignment: .bottom) {
            Text("Registrations")
                .font(.system(size: 38, weight: .black))
                .foregroundStyle(Color.primary)
            
            Spacer()
            
            // Export CSV Button
            Button {
                let generator = UIImpactFeedbackGenerator(style: .medium)
                generator.impactOccurred()
                exportToCSV()
            } label: {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(Color.blue)
                    .clipShape(Circle())
                    .shadow(color: Color.blue.opacity(0.3), radius: 5, x: 0, y: 2)
            }
            .sheet(isPresented: $showExportSheet) {
                if let url = csvFileURL {
                    ShareSheet(items: [url])
                }
            }
            
            Button {
                let generator = UIImpactFeedbackGenerator(style: .medium)
                generator.impactOccurred()
                Task { await loadRegistrations() }
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(Color.black)
                    .clipShape(Circle())
                    .rotationEffect(.degrees(isLoading ? 360 : 0))
                    .shadow(color: Color.black.opacity(0.1), radius: 5, x: 0, y: 2)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .padding(.bottom, 10)
        .background(Color(uiColor: .systemGroupedBackground))
    }
    
    private var selectorView: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                toggleSelector()
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(selectedEvent == nil ? "ALL EVENTS" : "FILTERED BY")
                            .font(.system(size: 11, weight: .heavy))
                            .tracking(1)
                            .foregroundStyle(.white.opacity(0.6))
                        
                        Text(selectedEvent?.title ?? "Global View")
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
                            Button {
                                selectEvent(nil)
                            } label: {
                                HStack {
                                    Text("Show All")
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundStyle(selectedEvent == nil ? .white : .white.opacity(0.6))
                                    Spacer()
                                    if selectedEvent == nil {
                                        Image(systemName: "checkmark")
                                            .foregroundStyle(Color.green)
                                    }
                                }
                                .padding(.vertical, 8)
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
        .clipShape(RoundedRectangle(cornerRadius: 28)) // Slightly more rounded
        .shadow(color: Color.black.opacity(0.2), radius: 12, x: 0, y: 6)
        .padding(.horizontal, 20)
        .animation(.spring(response: 0.35, dampingFraction: 0.7), value: isSelectorExpanded)
    }
    
    private var statsRow: some View {
        HStack(spacing: 16) {
            // Quirky Pending
            Button {
                withAnimation { selectedFilter = .pending; applyFilters() }
            } label: {
                QuirkyBentoCard(
                    value: "\(getCount(for: .pending))",
                    label: "Waiting",
                    icon: "hourglass",
                    gradient: [.thriveOrange, .red],
                    textColor: .white,
                    rotation: -15
                )
            }
            .buttonStyle(PlainButtonStyle())
            
            // Quirky Confirmed
            Button {
                 withAnimation { selectedFilter = .confirmed; applyFilters() }
            } label: {
                QuirkyBentoCard(
                    value: "\(getCount(for: .confirmed))",
                    label: "Going",
                    icon: "checkmark.seal.fill",
                    gradient: [.green, .mint],
                    textColor: .white,
                    rotation: 15
                )
            }
            .buttonStyle(PlainButtonStyle())
        }
        .frame(height: 110) // Fixed height for alignment
        .padding(.horizontal, 20)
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
            
            // Filter Pills
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(RegistrationFilter.allCases, id: \.self) { filter in
                        Button {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                selectedFilter = filter
                                applyFilters()
                            }
                        } label: {
                            Text(filter.rawValue)
                                .font(.system(size: 14, weight: .bold))
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .foregroundStyle(selectedFilter == filter ? .white : .primary)
                                .background(selectedFilter == filter ? Color.black : Color.white)
                                .clipShape(Capsule())
                                .shadow(color: Color.black.opacity(0.05), radius: 3, x: 0, y: 3)
                                .scaleEffect(selectedFilter == filter ? 1.05 : 1.0)
                        }
                    }
                }
                .padding(.horizontal, 4)
                .padding(.vertical, 4) // Shadow space
            }
        }
        .padding(.horizontal, 20)
    }
    
    private var listContent: some View {
        LazyVStack(spacing: 16) {
            if filteredRegistrations.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "clipboard")
                        .font(.system(size: 44))
                        .foregroundStyle(.gray.opacity(0.3))
                    Text("No registrations match")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.gray.opacity(0.7))
                }
                .padding(.top, 40)
            } else {
                ForEach(filteredRegistrations) { registration in
                    RegistrationVIPCard(
                        registration: registration,
                        eventName: eventTitles[registration.eventId] ?? "Unknown Event",
                        onAccept: {
                            Task { await updateStatus(registration, "confirmed") }
                        },
                        onReject: {
                            Task { await updateStatus(registration, "cancelled") }
                        },
                        onStatusChange: { newStatus in
                            Task { await updateStatus(registration, newStatus) }
                        }
                    )
                    // Animations
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
        .padding(.horizontal, 20)
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: filteredRegistrations)
    }
    
    // MARK: - Logic
    
    private func loadRegistrations() async {
        guard let userId = authViewModel.currentUser?.id else { return }
        isLoading = true
        defer { isLoading = false }
        
        do {
            self.events = try await eventRepository.fetchEventsByOrganizer(userId: userId)
            
            var titles: [String: String] = [:]
            for event in self.events { titles[event.id] = event.title }
            self.eventTitles = titles
            
            var allRegs: [RegistrationModel] = []
            for event in events {
                let regs = try await registrationRepository.fetchEventRegistrations(eventId: event.id)
                allRegs.append(contentsOf: regs)
            }
            
            await MainActor.run {
                self.allRegistrations = sortRegistrations(allRegs)
                applyFilters()
            }
        } catch {
            print("Error: \(error)")
        }
    }
    
    // STRICT SORTING: PENDING -> CONFIRMED -> CANCELLED -> DATE
    private func sortRegistrations(_ regs: [RegistrationModel]) -> [RegistrationModel] {
        return regs.sorted {
            let status1 = ($0.status?.lowercased() ?? "pending")
            let status2 = ($1.status?.lowercased() ?? "pending")
            
            let rank1 = rankForStatus(status1)
            let rank2 = rankForStatus(status2)
            
            if rank1 != rank2 {
                return rank1 < rank2 // Lower rank (0) is top
            }
            return $0.registeredAt > $1.registeredAt // Newest first
        }
    }
    
    private func rankForStatus(_ status: String) -> Int {
        switch status {
        case "pending": return 0
        case "confirmed": return 1
        case "cancelled", "refused": return 2
        default: return 3
        }
    }
    
    private func applyFilters() {
        var results = allRegistrations
        
        // 1. Event Filter
        if let event = selectedEvent {
            results = results.filter { $0.eventId == event.id }
        }
        
        let normalize = { (s: String?) in (s?.lowercased() ?? "pending") }
        
        // 2. Status Filter
        if selectedFilter != .all {
            results = results.filter {
                let status = normalize($0.status)
                if selectedFilter == .pending { return status == "pending" }
                if selectedFilter == .confirmed { return status == "confirmed" }
                if selectedFilter == .cancelled { return status == "cancelled" }
                return true
            }
        }
        
        // 3. Search
        if !searchText.isEmpty {
            results = results.filter {
                $0.userName.localizedCaseInsensitiveContains(searchText) ||
                $0.userEmail.localizedCaseInsensitiveContains(searchText)
            }
        }
        
        // Always maintain strict sort
        withAnimation {
            filteredRegistrations = sortRegistrations(results)
        }
    }
    
    private func getCount(for filter: RegistrationFilter) -> Int {
        var pool = allRegistrations
        if let event = selectedEvent {
            pool = pool.filter { $0.eventId == event.id }
        }
        
        let normalize = { (s: String?) in (s?.lowercased() ?? "pending") }
        
        if filter == .all { return pool.count }
        return pool.filter {
            let status = normalize($0.status)
            if filter == .pending { return status == "pending" }
            if filter == .confirmed { return status == "confirmed" }
            if filter == .cancelled { return status == "cancelled" }
            return false
        }.count
    }
    
    // Actions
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
        withAnimation {
            selectedEvent = event
            isSelectorExpanded = false
            applyFilters()
        }
    }
    
    private func updateStatus(_ registration: RegistrationModel, _ newStatus: String) async {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(newStatus == "confirmed" ? .success : .warning)
        
        do {
            try await registrationRepository.updateRegistrationStatus(registrationId: registration.id, status: newStatus)
            
            // Local Update
            if let index = allRegistrations.firstIndex(where: { $0.id == registration.id }) {
                var updated = allRegistrations[index]
                updated.status = newStatus
                allRegistrations[index] = updated
                
                // Re-sort and Re-filter
                await MainActor.run {
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                        allRegistrations = sortRegistrations(allRegistrations)
                        applyFilters()
                    }
                }
            }
        } catch {
            print("Failed to update status: \(error)")
        }
    }
    
    // MARK: - CSV Export
    private func exportToCSV() {
        // Build CSV header with all fields
        var csvString = "Event Name,User Name,User Email,Status,Contact Number,Course,Department,Year of Study,Section,Registration No,College Email,Faculty Advisor,FA Number,Specialization,Ticket Number,Registration Date\n"
        
        // Use FILTERED registrations (respects applied filters)
        for reg in filteredRegistrations {
            let eventName = escapeCSV(eventTitles[reg.eventId] ?? "Unknown Event")
            let name = escapeCSV(reg.userName)
            let email = escapeCSV(reg.userEmail)
            let status = escapeCSV(reg.status ?? "pending")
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
            
            let dateFormatter = DateFormatter()
            dateFormatter.dateStyle = .medium
            dateFormatter.timeStyle = .short
            let dateString = dateFormatter.string(from: reg.registeredAt)
            
            csvString += "\(eventName),\(name),\(email),\(status),\(contact),\(course),\(department),\(year),\(section),\(regNo),\(collegeEmail),\(facultyAdvisor),\(faNumber),\(specialization),\(ticketNumber),\(dateString)\n"
        }
        
        // Generate filename with filter info
        let filterInfo = selectedEvent?.title ?? "all_events"
        let sanitizedFilter = filterInfo.replacingOccurrences(of: " ", with: "_").lowercased()
        let fileName = "registrations_\(sanitizedFilter)_\(Int(Date().timeIntervalSince1970)).csv"
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        
        do {
            try csvString.write(to: tempURL, atomically: true, encoding: .utf8)
            csvFileURL = tempURL
            showExportSheet = true
        } catch {
            print("Failed to write CSV: \(error)")
        }
    }
    
    // Helper to escape CSV fields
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

// MARK: - Premium Quirky Components

struct QuirkyBentoCard: View {
    let value: String
    let label: String
    let icon: String
    let gradient: [Color]
    let textColor: Color
    let rotation: Double
    
    var body: some View {
        ZStack(alignment: .bottomLeading) {
            // Background Icon (Zoomed and Tilted)
            GeometryReader { geo in
                Image(systemName: icon)
                    .font(.system(size: 80)) // Huge
                    .foregroundStyle(textColor.opacity(0.15))
                    .rotationEffect(.degrees(rotation))
                    .offset(x: geo.size.width - 50, y: 10) // Push to corner
            }
            .clipShape(RoundedRectangle(cornerRadius: 24)) // Clip it
            
            VStack(alignment: .leading, spacing: 4) {
                Text(value)
                    .font(.system(size: 36, weight: .black))
                    .foregroundStyle(textColor)
                    .contentTransition(.numericText())
                
                Text(label.uppercased())
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(textColor.opacity(0.9))
                    .tracking(1)
            }
            .padding(16)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 110)
        .background(LinearGradient(colors: gradient, startPoint: .topLeading, endPoint: .bottomTrailing))
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .shadow(color: gradient.first?.opacity(0.3) ?? .clear, radius: 8, x: 0, y: 5)
    }
}

// Refined VIP Card with Edit Actions & Transient Flash
struct RegistrationVIPCard: View {
    let registration: RegistrationModel
    let eventName: String
    let onAccept: () -> Void
    let onReject: () -> Void
    let onStatusChange: (String) -> Void
    
    // Internal Flash State
    @State private var flashColor: Color = .clear
    
    var status: String {
        return registration.status?.lowercased() ?? "pending"
    }
    
    var isPending: Bool { status == "pending" }
    var isConfirmed: Bool { status == "confirmed" }
    var isCancelled: Bool { status == "cancelled" || status == "refused" }
    
    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            // Avatar with Status Badge
            ZStack {
                Circle()
                    .fill(Color(uiColor: .systemGray6))
                    .frame(width: 52, height: 52)
                
                Text(registration.userName.prefix(1).uppercased())
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.gray)
                
                if isConfirmed {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(Color.green)
                        .background(Color.white.clipShape(Circle()))
                        .offset(x: 18, y: 18)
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
                
                Text(registration.userEmail)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            
            Spacer()
            
            // ACTIONS
            if isPending {
                HStack(spacing: 8) {
                    Button {
                        triggerFlash(.red)
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                            onReject()
                        }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.red)
                            .frame(width: 32, height: 32)
                            .background(Color.red.opacity(0.1))
                            .clipShape(Circle())
                    }
                    .buttonStyle(PlainButtonStyle())
                    
                    Button {
                        triggerFlash(.green)
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                            onAccept()
                        }
                    } label: {
                        Image(systemName: "checkmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .background(
                                LinearGradient(colors: [.green, .mint], startPoint: .topLeading, endPoint: .bottomTrailing)
                            )
                            .clipShape(Circle())
                            .shadow(color: Color.green.opacity(0.4), radius: 6, x: 0, y: 3)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            } else {
                // EDITABLE STATUS MENU
                Menu {
                    Text("Change Status")
                    
                    if !isConfirmed {
                        Button {
                            triggerFlash(.green)
                            onStatusChange("confirmed")
                        } label: {
                            Label("Mark as Confirmed", systemImage: "checkmark.seal")
                        }
                    }
                    
                    if status != "pending" {
                        Button {
                            triggerFlash(.yellow)
                            onStatusChange("pending")
                        } label: {
                            Label("Mark as Pending", systemImage: "hourglass")
                        }
                    }
                    
                    if status != "cancelled" {
                        Button(role: .destructive) {
                            triggerFlash(.red)
                            onStatusChange("cancelled")
                        } label: {
                            Label("Cancel Registration", systemImage: "xmark.circle")
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(status.uppercased())
                            .font(.system(size: 11, weight: .bold))
                        
                        Image(systemName: "chevron.down")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .foregroundStyle(isConfirmed ? .green : (isCancelled ? .red : .thriveOrange))
                    .background(
                        (isConfirmed ? Color.green : (isCancelled ? Color.red : Color.thriveOrange)).opacity(0.1)
                    )
                    .clipShape(Capsule())
                }
            }
        }
        .padding(16)
        // BACKGROUND WITH FLASH OVERLAY
        .background(
            ZStack {
                Color.white
                flashColor.opacity(0.2)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 24))
        // Flash Border if Active
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .strokeBorder(flashColor == .clear ? Color.clear : flashColor.opacity(0.5), lineWidth: 2)
        )
        .shadow(color: Color.black.opacity(0.06), radius: 10, x: 0, y: 4)
    }
    
    // Animation Logic
    private func triggerFlash(_ color: Color) {
        withAnimation(.easeIn(duration: 0.1)) {
            flashColor = color
        }
        
        // Return to clear (white)
        withAnimation(.easeOut(duration: 0.4).delay(0.2)) {
            flashColor = .clear
        }
    }
}
