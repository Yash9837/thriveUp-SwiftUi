//
//  ProfileView.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import SwiftUI
import PhotosUI

struct ProfileView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @EnvironmentObject var appState: AppState // Inject AppState
    @StateObject private var friendsViewModel = FriendsViewModel() // For friend count
    @State private var showEditProfile = false
    @State private var showTickets = false
    @State private var showScanner = false
    @State private var selectedEventForScanner: EventModel?
    @State private var isEventSelectorExpanded = false
    
    // Event Counts
    @State private var completedEventCount: Int = 0
    @State private var upcomingEventCount: Int = 0
    @State private var organizerEvents: [EventModel] = []
    
    // Animation State
    @State private var animateEntry = false

    // Account-management state
    @State private var showDeleteConfirmation = false
    @State private var showDeleteFinalConfirm = false
    @State private var isDeletingAccount = false
    @State private var deleteErrorMessage: String?
    @State private var showDeleteError = false
    @State private var showPrivacyPolicy = false

    private var isOrganizer: Bool {
        authViewModel.currentUser?.isOrganizer == true
    }
    
    var body: some View {
        ZStack {
            // MARK: - Canvas Background
            Color(uiColor: .systemGroupedBackground)
                .ignoresSafeArea()
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    
                    // MARK: - 1. Greeting & Actions Headline
                    HStack(alignment: .bottom) {
                        Text("Profile")
                            .font(.system(size: 42, weight: .black))
                            .foregroundStyle(Color.primary)
                        
                        Spacer()
                        
                        // Edit Action
                        Button {
                            showEditProfile = true
                        } label: {
                            Image(systemName: "pencil")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 50, height: 50)
                                .background(Color.black)
                                .clipShape(Circle())
                                .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: 5)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    .offset(y: animateEntry ? 0 : -20)
                    .opacity(animateEntry ? 1 : 0)
                    
                    // MARK: - 2. Bento Row 1: Identity & Stats
                    HStack(alignment: .top, spacing: 16) {
                        // Big Avatar Card (2/3 width)
                        ZStack(alignment: .bottomLeading) {
                            Color.white
                            
                            // Image
                            GeometryReader { geo in
                                if let imageUrl = authViewModel.currentUser?.profileImageURL,
                                   let url = URL(string: imageUrl) {
                                    AsyncImage(url: url) { image in
                                        image.resizable()
                                            .aspectRatio(contentMode: .fill)
                                            .frame(width: geo.size.width, height: geo.size.height)
                                            .clipped()
                                    } placeholder: {
                                        Color.gray.opacity(0.1)
                                    }
                                } else {
                                    Image(systemName: "person.fill")
                                        .resizable()
                                        .aspectRatio(contentMode: .fit)
                                        .foregroundStyle(.gray.opacity(0.3))
                                        .padding(40)
                                        .frame(width: geo.size.width, height: geo.size.height)
                                }
                            }
                            
                            // Overlay Name
                            LinearGradient(colors: [.black.opacity(0.7), .clear], startPoint: .bottom, endPoint: .top)
                                .frame(height: 140)
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text(authViewModel.currentUser?.name ?? "User")
                                    .font(.system(size: 28, weight: .bold))
                                    .foregroundStyle(.white)
                                    .lineLimit(2)
                                
                                if let bio = authViewModel.currentUser?.bio, !bio.isEmpty {
                                    Text(bio)
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundStyle(.white.opacity(0.9))
                                        .lineLimit(2)
                                }
                            }
                            .padding(20)
                        }
                        .overlay(alignment: .topTrailing) {
                            if isOrganizer {
                                HStack(spacing: 6) {
                                    Image(systemName: "checkmark.seal.fill")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundStyle(Color(red: 1.0, green: 0.85, blue: 0.3))
                                    
                                    Text("Organizer")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundStyle(.white)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background {
                                    ZStack {
                                        Rectangle().fill(.ultraThinMaterial)
                                        LinearGradient(
                                            colors: [.white.opacity(0.35), .white.opacity(0.1)],
                                            startPoint: .top, endPoint: .bottom
                                        )
                                    }
                                    .clipShape(Capsule())
                                }
                                .overlay(
                                    Capsule().strokeBorder(
                                        LinearGradient(
                                            colors: [.white.opacity(0.6), .white.opacity(0.1)],
                                            startPoint: .top, endPoint: .bottom
                                        ),
                                        lineWidth: 1
                                    )
                                )
                                .shadow(color: Color.black.opacity(0.1), radius: 5, x: 0, y: 2)
                                .padding(16)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 280)
                        .clipShape(RoundedRectangle(cornerRadius: 32))
                        .shadow(color: Color.black.opacity(0.05), radius: 15, x: 0, y: 8)
                        
                        // Vertical Stats Stack (1/3 width)
                        VStack(spacing: 16) {
                            if isOrganizer {
                                // COMPLETED EVENTS (Orange) - For Organizers
                                BentoStatCard(
                                    value: "\(completedEventCount)",
                                    label: "COMPLETED",
                                    icon: "checkmark.circle.fill",
                                    bgColor: .thriveOrange,
                                    textColor: .white,
                                    height: 132,
                                    isQuirky: false
                                )
                                
                                // UPCOMING EVENTS (Blue) - For Organizers
                                BentoStatCard(
                                    value: "\(upcomingEventCount)",
                                    label: "UPCOMING",
                                    icon: "calendar.badge.clock",
                                    bgColor: .blue,
                                    textColor: .white,
                                    height: 132,
                                    isQuirky: false
                                )
                            } else {
                                // Regular User: Events & Friends
                                BentoStatCard(
                                    value: "\(completedEventCount)",
                                    label: "EVENTS",
                                    icon: "ticket.fill",
                                    bgColor: .thriveOrange,
                                    textColor: .white,
                                    height: 132,
                                    isQuirky: false
                                )
                                
                                // Friends Stat Card with Navigation
                                Button {
                                    // Navigate to People Tab -> Friends Segment
                                    appState.selectedTab = 3
                                    appState.selectedPeopleSegment = 2
                                    let generator = UIImpactFeedbackGenerator(style: .medium)
                                    generator.impactOccurred()
                                } label: {
                                    BentoStatCard(
                                        value: "\(friendsViewModel.friends.count)",
                                        label: "FRIENDS",
                                        icon: "person.2.fill",
                                        bgColor: .blue,
                                        textColor: .white,
                                        height: 132,
                                        isQuirky: false
                                    )
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                        .frame(width: 110)
                    }
                    .padding(.horizontal, 20)
                    .offset(y: animateEntry ? 0 : 30)
                    .opacity(animateEntry ? 1 : 0)
                    
                    // MARK: - 3. Black Card: My Events (Organizer) / My Tickets (User)
                    if isOrganizer {
                        // ORGANIZER: Expanding Black Card - Event Selector → QR Scanner
                        VStack(alignment: .leading, spacing: 0) {
                            // Header (Click to Toggle)
                            Button {
                                let generator = UIImpactFeedbackGenerator(style: .medium)
                                generator.impactOccurred()
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                                    isEventSelectorExpanded.toggle()
                                }
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("MY EVENTS")
                                            .font(.system(size: 10, weight: .heavy))
                                            .tracking(1)
                                            .foregroundStyle(.white.opacity(0.6))
                                        
                                        Text(selectedEventForScanner?.title.uppercased() ?? "SELECT EVENT")
                                            .font(.system(size: 18, weight: .black))
                                            .foregroundStyle(.white)
                                            .lineLimit(1)
                                    }
                                    
                                    Spacer()
                                    
                                    HStack(spacing: 12) {
                                        Image(systemName: "qrcode.viewfinder")
                                            .font(.system(size: 20, weight: .bold))
                                            .foregroundStyle(.white.opacity(0.6))
                                        
                                        Image(systemName: "chevron.down.circle.fill")
                                            .font(.system(size: 24, weight: .bold))
                                            .foregroundStyle(.white)
                                            .rotationEffect(.degrees(isEventSelectorExpanded ? 180 : 0))
                                    }
                                }
                                .padding(24)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(PlainButtonStyle())
                            
                            // Expanded Event List
                            if isEventSelectorExpanded {
                                VStack(spacing: 0) {
                                    Divider().background(Color.white.opacity(0.15)).padding(.horizontal, 20)
                                    
                                    if organizerEvents.isEmpty {
                                        VStack(spacing: 12) {
                                            Image(systemName: "calendar.badge.exclamationmark")
                                                .font(.system(size: 32))
                                                .foregroundStyle(.white.opacity(0.4))
                                            Text("No events found")
                                                .font(.system(size: 14, weight: .medium))
                                                .foregroundStyle(.white.opacity(0.5))
                                        }
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 30)
                                    } else {
                                        ScrollView {
                                            VStack(alignment: .leading, spacing: 4) {
                                                ForEach(organizerEvents) { event in
                                                    Button {
                                                        let generator = UIImpactFeedbackGenerator(style: .light)
                                                        generator.impactOccurred()
                                                        selectedEventForScanner = event
                                                        withAnimation(.spring(response: 0.35)) {
                                                            isEventSelectorExpanded = false
                                                        }
                                                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                                            showScanner = true
                                                        }
                                                    } label: {
                                                        HStack(spacing: 12) {
                                                            // Event Image
                                                            AsyncImage(url: URL(string: event.imageName)) { image in
                                                                image.resizable()
                                                                    .aspectRatio(contentMode: .fill)
                                                                    .frame(width: 44, height: 44)
                                                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                                            } placeholder: {
                                                                RoundedRectangle(cornerRadius: 10)
                                                                    .fill(Color.white.opacity(0.1))
                                                                    .frame(width: 44, height: 44)
                                                            }
                                                            
                                                            VStack(alignment: .leading, spacing: 2) {
                                                                Text(event.title)
                                                                    .font(.system(size: 15, weight: .semibold))
                                                                    .foregroundStyle(.white)
                                                                    .lineLimit(1)
                                                                
                                                                Text(event.date)
                                                                    .font(.system(size: 12))
                                                                    .foregroundStyle(.white.opacity(0.5))
                                                            }
                                                            
                                                            Spacer()
                                                            
                                                            Image(systemName: "qrcode.viewfinder")
                                                                .font(.system(size: 16))
                                                                .foregroundStyle(.green)
                                                        }
                                                        .padding(.vertical, 10)
                                                        .padding(.horizontal, 4)
                                                    }
                                                }
                                            }
                                            .padding(20)
                                        }
                                        .frame(maxHeight: 220)
                                    }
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
                        .scaleEffect(animateEntry ? 1 : 0.95)
                        .opacity(animateEntry ? 1 : 0)
                    } else {
                        // REGULAR USER: My Tickets
                        Button {
                            showTickets = true
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("MY TICKETS")
                                        .font(.system(size: 14, weight: .heavy))
                                        .tracking(1)
                                        .foregroundStyle(.white.opacity(0.8))
                                    
                                    Text("Event Passes")
                                        .font(.system(size: 24, weight: .bold))
                                        .foregroundStyle(.white)
                                }
                                
                                Spacer()
                                
                                Image(systemName: "arrow.up.right")
                                    .font(.system(size: 24, weight: .bold))
                                    .foregroundStyle(.white)
                                    .padding(12)
                                    .background(Color.white.opacity(0.2))
                                    .clipShape(Circle())
                            }
                            .padding(24)
                            .background(Color.black)
                            .clipShape(RoundedRectangle(cornerRadius: 32))
                            .shadow(color: Color.black.opacity(0.1), radius: 15, x: 0, y: 8)
                        }
                        .padding(.horizontal, 20)
                        .scaleEffect(animateEntry ? 1 : 0.95)
                        .opacity(animateEntry ? 1 : 0)
                    }
                    
                    // MARK: - 4. Club Affiliation (Organizer Only)
                    if isOrganizer {
                        if let clubName = authViewModel.currentUser?.clubName, !clubName.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    Text("AFFILIATED CLUB")
                                        .font(.system(size: 12, weight: .heavy))
                                        .tracking(1)
                                        .foregroundStyle(.blue)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Color.blue.opacity(0.1))
                                        .clipShape(RoundedRectangle(cornerRadius: 6))
                                    Spacer()
                                }
                                
                                HStack(spacing: 16) {
                                    // Club Photo
                                    if let clubPhotoURL = authViewModel.currentUser?.clubPhotoURL,
                                       let url = URL(string: clubPhotoURL) {
                                        AsyncImage(url: url) { image in
                                            image.resizable()
                                                .aspectRatio(contentMode: .fill)
                                                .frame(width: 60, height: 60)
                                                .clipShape(RoundedRectangle(cornerRadius: 16))
                                        } placeholder: {
                                            RoundedRectangle(cornerRadius: 16)
                                                .fill(Color.gray.opacity(0.1))
                                                .frame(width: 60, height: 60)
                                        }
                                    } else {
                                        RoundedRectangle(cornerRadius: 16)
                                            .fill(Color.blue.opacity(0.1))
                                            .frame(width: 60, height: 60)
                                            .overlay(
                                                Image(systemName: "building.2.fill")
                                                    .font(.system(size: 24))
                                                    .foregroundColor(.blue)
                                            )
                                    }
                                    
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(clubName)
                                            .font(.system(size: 18, weight: .bold))
                                            .foregroundStyle(.primary)
                                        
                                        Text("Event Organizer")
                                            .font(.system(size: 14))
                                            .foregroundStyle(.secondary)
                                    }
                                    
                                    Spacer()
                                }
                            }
                            .padding(20)
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 32))
                            .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 5)
                            .padding(.horizontal, 20)
                            .offset(y: animateEntry ? 0 : 40)
                            .opacity(animateEntry ? 1 : 0)
                        }
                    } else {
                        // MARK: - 4. Regular User: College, Interests & Tech Stack
                        VStack(spacing: 16) {
                            // College/Campus
                            if let college = authViewModel.currentUser?.college, !college.isEmpty {
                                VStack(alignment: .leading, spacing: 12) {
                                    HStack {
                                        Text("CAMPUS")
                                            .font(.system(size: 12, weight: .heavy))
                                            .tracking(1)
                                            .foregroundStyle(.purple)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4)
                                            .background(Color.purple.opacity(0.1))
                                            .clipShape(RoundedRectangle(cornerRadius: 6))
                                        Spacer()
                                    }
                                    
                                    HStack(spacing: 10) {
                                        Image(systemName: "building.columns.fill")
                                            .font(.system(size: 20))
                                            .foregroundStyle(.purple)
                                        
                                        Text(college)
                                            .font(.system(size: 17, weight: .bold))
                                            .foregroundStyle(.primary)
                                    }
                                }
                                .padding(20)
                                .background(Color.white)
                                .clipShape(RoundedRectangle(cornerRadius: 24))
                                .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 5)
                            }
                            
                            if let interests = authViewModel.currentUser?.interests, !interests.isEmpty {
                                BentoFlowCard(title: "INTERESTS", items: interests, color: .thriveOrange)
                            }
                            
                            if let techStack = authViewModel.currentUser?.techStack, !techStack.isEmpty {
                                BentoFlowCard(title: "TECH STACK", items: techStack, color: .blue)
                            }
                        }
                        .padding(.horizontal, 20)
                        .offset(y: animateEntry ? 0 : 40)
                        .opacity(animateEntry ? 1 : 0)
                    }
                    
                    // Account & legal footer
                    VStack(spacing: 14) {
                        // Privacy Policy
                        Button {
                            showPrivacyPolicy = true
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "lock.shield")
                                    .font(.system(size: 11, weight: .bold))
                                Text("Privacy Policy")
                                    .font(.system(size: 13, weight: .semibold))
                            }
                            .foregroundStyle(Color.black.opacity(0.55))
                        }
                        .buttonStyle(.plain)

                        // Log Out
                        Button {
                            let g = UIImpactFeedbackGenerator(style: .light)
                            g.impactOccurred()
                            Task {
                                do {
                                    try await authViewModel.signOut()
                                } catch {
                                    print("Error signing out: \(error)")
                                }
                            }
                        } label: {
                            Text("Log Out")
                                .font(.system(size: 14, weight: .heavy))
                                .foregroundStyle(Color.thriveOrange)
                                .padding(.horizontal, 24)
                                .padding(.vertical, 11)
                                .background(Capsule().fill(Color.thriveOrange.opacity(0.10)))
                                .overlay(Capsule().stroke(Color.thriveOrange.opacity(0.30), lineWidth: 1))
                        }
                        .buttonStyle(.plain)

                        // Delete Account (destructive — required by App Store guideline 5.1.1(v))
                        Button {
                            let g = UIImpactFeedbackGenerator(style: .medium)
                            g.impactOccurred()
                            showDeleteConfirmation = true
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "trash")
                                    .font(.system(size: 11, weight: .black))
                                Text("Delete Account")
                                    .font(.system(size: 13, weight: .heavy))
                            }
                            .foregroundStyle(Color.red.opacity(0.85))
                            .padding(.top, 4)
                        }
                        .buttonStyle(.plain)
                        .disabled(isDeletingAccount)
                        .opacity(isDeletingAccount ? 0.5 : 1)
                    }
                    .padding(.top, 24)
                    .padding(.bottom, 40)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .onAppear {
            fetchEventCounts()
            if let userId = authViewModel.currentUser?.id {
                friendsViewModel.startListening(userId: userId)
            }
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
                animateEntry = true
            }
        }
        .onDisappear {
            friendsViewModel.stopListening()
        }
        .fullScreenCover(isPresented: $showEditProfile) {
            EditProfileView()
                .environmentObject(authViewModel)
        }
        .fullScreenCover(isPresented: $showTickets) {
            MyRegisteredEventsView()
                .environmentObject(authViewModel)
        }
        .sheet(isPresented: $showScanner) {
            if let event = selectedEventForScanner {
                QRCodeScannerView(event: event)
            }
        }
        .sheet(isPresented: $showPrivacyPolicy) {
            PrivacyPolicyView()
        }
        // First confirmation
        .alert("Delete Account?", isPresented: $showDeleteConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Continue", role: .destructive) {
                showDeleteFinalConfirm = true
            }
        } message: {
            Text("This will permanently delete your profile, friends, registrations, posts and chats. This action cannot be undone.")
        }
        // Second confirmation (defense against accidental taps)
        .alert("Are you absolutely sure?", isPresented: $showDeleteFinalConfirm) {
            Button("Keep Account", role: .cancel) { }
            Button("Delete Permanently", role: .destructive) {
                performDeleteAccount()
            }
        } message: {
            Text("Your account and all data will be deleted right now and cannot be recovered.")
        }
        // Error alert
        .alert("Couldn't delete account", isPresented: $showDeleteError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(deleteErrorMessage ?? "Please try again. If the problem persists, sign out and back in, then retry.")
        }
        // Loading overlay during delete
        .overlay {
            if isDeletingAccount {
                ZStack {
                    Color.black.opacity(0.5).ignoresSafeArea()
                    VStack(spacing: 14) {
                        ProgressView().tint(Color.thriveOrange).scaleEffect(1.3)
                        Text("Deleting your account…")
                            .font(.system(size: 13, weight: .heavy))
                            .foregroundStyle(Color.white)
                    }
                    .padding(28)
                    .background(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(Color.black.opacity(0.85))
                    )
                }
            }
        }
    }

    private func performDeleteAccount() {
        isDeletingAccount = true
        Task {
            do {
                try await authViewModel.deleteAccount()
                // Auth state listener handles navigation back to login
            } catch {
                await MainActor.run {
                    isDeletingAccount = false
                    deleteErrorMessage = error.localizedDescription
                    showDeleteError = true
                }
            }
        }
    }
    
    private func fetchEventCounts() {
        Task {
            do {
                if isOrganizer {
                    // Fetch organizer's events
                    let eventRepo = EventRepository()
                    if let userId = authViewModel.currentUser?.id {
                        let events = try await eventRepo.fetchEventsByOrganizer(userId: userId)
                        organizerEvents = events
                        
                        // Count completed vs upcoming
                        let today = Date()
                        let dateFormatter = DateFormatter()
                        dateFormatter.dateFormat = "MMM dd, yyyy"
                        
                        var completed = 0
                        var upcoming = 0
                        
                        for event in events {
                            if let eventDate = dateFormatter.date(from: event.date) {
                                if eventDate < today {
                                    completed += 1
                                } else {
                                    upcoming += 1
                                }
                            } else {
                                upcoming += 1 // Default to upcoming if can't parse
                            }
                        }
                        
                        await MainActor.run {
                            completedEventCount = completed
                            upcomingEventCount = upcoming
                        }
                    }
                } else {
                    // Regular user: count registrations
                    let repo = RegistrationRepository()
                    if let userId = authViewModel.currentUser?.id {
                        let registrations = try await repo.fetchUserRegistrations(userId: userId)
                        await MainActor.run {
                            completedEventCount = registrations.count
                        }
                    }
                }
            } catch {
                print("Failed to fetch event counts: \(error)")
            }
        }
    }
}

// MARK: - Bento Components

struct BentoStatCard: View {
    let value: String
    let label: String
    let icon: String
    let bgColor: Color
    let textColor: Color
    let height: CGFloat
    let isQuirky: Bool
    
    var body: some View {
        ZStack(alignment: .bottomLeading) {
            // Icon Background
            GeometryReader { geo in
                Image(systemName: icon)
                    .font(.system(size: isQuirky ? 40 : 32))
                    .foregroundStyle(textColor.opacity(0.2))
                    .rotationEffect(isQuirky ? .degrees(-15) : .degrees(0))
                    .offset(
                        x: isQuirky ? geo.size.width - 45 : geo.size.width - 40,
                        y: isQuirky ? -10 : 10
                    )
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.system(size: 32, weight: .black))
                    .foregroundStyle(textColor)
                
                Text(label)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(textColor.opacity(0.8))
            }
            .padding(16)
        }
        .frame(height: height)
        .background(bgColor)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .shadow(color: bgColor.opacity(0.3), radius: 8, x: 0, y: 4)
    }
}

struct BentoFlowCard: View {
    let title: String
    let items: [String]
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(title)
                    .font(.system(size: 12, weight: .heavy))
                    .tracking(1)
                    .foregroundStyle(color)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(color.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                Spacer()
            }
            
            FlowLayout(spacing: 8) {
                ForEach(items, id: \.self) { item in
                    Text(item)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.primary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Color(uiColor: .systemGray6))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
        }
        .padding(20)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 32))
        .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 5)
    }
}

// Extension to help layout
extension VStack {
    init(mainAxisAlignment: HorizontalAlignment, spacing: CGFloat? = nil, @ViewBuilder content: () -> Content) {
        self.init(alignment: mainAxisAlignment, spacing: spacing, content: content)
    }
}
