//
//  EventDetailView.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import SwiftUI
import FirebaseCore
import FirebaseFirestore
import MapKit

struct EventDetailView: View {
    
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var registrationRepository = RegistrationRepository()
    
    let event: EventModel
    
    @State private var showRegistration = false
    @State private var isBookmarked = false
    @State private var isAlreadyRegistered = false
    @State private var isCheckingRegistration = true
    @State private var existingRegistration: RegistrationModel?
    @State private var showRegistrationDetails = false
    @State private var animateEntry = false
    @State private var isPressed = false
    @State private var organizerPhotoURL: String?
    @State private var scrollOffset: CGFloat = 0
    @State private var showChat = false
    @State private var chatId: String?
    @State private var isCreatingChat = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                // MARK: - Canvas Background
                Color(uiColor: .systemGroupedBackground)
                    .ignoresSafeArea()
                
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        
                        // MARK: - 1. Immersive Hero (Top)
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
                            
                            // Deep Gradient for Text Legibility
                            LinearGradient(colors: [.black.opacity(0.7), .clear], startPoint: .bottom, endPoint: .center)
                            
                            // Event Info Overlay
                            VStack(alignment: .leading, spacing: 8) {
                                Text(event.category.uppercased())
                                    .font(.system(size: 12, weight: .heavy))
                                    .tracking(1)
                                    .foregroundStyle(Color.thriveOrange)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Color.black.opacity(0.6)) // Subtle but visible background
                                    .clipShape(Capsule())
                                    .overlay(
                                        Capsule()
                                            .stroke(Color.thriveOrange.opacity(0.5), lineWidth: 1)
                                    )
                                
                                Text(event.title)
                                    .font(.system(size: 36, weight: .black)) // Larger Title
                                    .foregroundStyle(.white)
                                    .lineLimit(3)
                                    .shadow(color: .black.opacity(0.3), radius: 10, x: 0, y: 5)
                                
                                HStack {
                                    Image(systemName: "mappin.and.ellipse")
                                        .foregroundStyle(.white.opacity(0.9))
                                    Text(event.location)
                                        .font(.system(size: 16, weight: .semibold))
                                        .foregroundStyle(.white.opacity(0.95))
                                }
                            }
                            .padding(24)
                            .padding(.bottom, 20) // Extra padding for rounded corner clearance
                        }
                        .frame(height: 450) // Taller, more dramatic
                        .clipShape(Rectangle()) // Square as requested
                        .shadow(color: Color.black.opacity(0.05), radius: 15, x: 0, y: 8)
                        .background(
                            GeometryReader { proxy in
                                Color.clear.preference(
                                    key: ScrollOffsetPreferenceKey.self,
                                    value: proxy.frame(in: .named("scroll")).minY
                                )
                            }
                        )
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
                            .padding(.top, 10 + (viewModel_safeAreaTop ?? 47)) // Match Sticky Header Top
                        }
                        
                        // MARK: - 2. Content Body
                        VStack(spacing: 24) {
                            
                            // Bento Stats Row (Create Event Style)
                            EventScheduleRow(date: event.date, time: event.time)
                            
                            // Description Card
                            VStack(alignment: .leading, spacing: 16) {
                                HStack {
                                    Text("ABOUT")
                                        .font(.system(size: 12, weight: .heavy))
                                        .tracking(1)
                                        .foregroundStyle(Color.black)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Color.black.opacity(0.1))
                                        .clipShape(RoundedRectangle(cornerRadius: 6))
                                    Spacer()
                                }
                                
                                if let description = event.description, !description.isEmpty {
                                    Text(description)
                                        .font(.system(size: 16, weight: .medium))
                                        .foregroundStyle(Color.primary.opacity(0.8))
                                        .lineSpacing(6)
                                } else {
                                    Text("No description provided.")
                                        .font(.system(size: 16, weight: .medium))
                                        .foregroundStyle(Color.secondary)
                                        .italic()
                                }
                                
                                // Tags
                                if !event.tags.isEmpty {
                                    FlowLayout(spacing: 8) {
                                        ForEach(event.tags, id: \.self) { tag in
                                            Text("\(tag)")
                                                .font(.system(size: 15, weight: .semibold))
                                                .foregroundStyle(.primary)
                                                .padding(.horizontal, 14)
                                                .padding(.vertical, 10)
                                                .background(Color(uiColor: .systemGray6))
                                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                        }
                                    }
                                    .padding(.top, 8)
                                }
                            }
                            .padding(24)
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 32))
                            .shadow(color: Color.black.opacity(0.05), radius: 15, x: 0, y: 8)
                            
                            // MARK: - Organizer Card
                            VStack(alignment: .leading, spacing: 16) {
                                HStack {
                                    Text("ORGANIZER")
                                        .font(.system(size: 12, weight: .heavy))
                                        .tracking(1)
                                        .foregroundStyle(Color.black)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Color.black.opacity(0.1))
                                        .clipShape(RoundedRectangle(cornerRadius: 6))
                                    Spacer()
                                }
                                
                                HStack(spacing: 16) {
                                    // Organizer Photo
                                    AsyncImage(url: URL(string: organizerPhotoURL ?? "")) { image in
                                        image.resizable()
                                            .scaledToFill()
                                    } placeholder: {
                                        Image(systemName: "person.circle.fill")
                                            .resizable()
                                            .foregroundStyle(.gray.opacity(0.5))
                                    }
                                    .frame(width: 56, height: 56)
                                    .clipShape(Circle())
                                    .overlay(
                                        Circle()
                                            .stroke(Color.thriveOrange.opacity(0.3), lineWidth: 2)
                                    )
                                    
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(event.organizerName)
                                            .font(.system(size: 18, weight: .bold))
                                            .foregroundStyle(.primary)
                                        
                                        // Organizer Badge
                                        HStack(spacing: 4) {
                                            Image(systemName: "checkmark.seal.fill")
                                                .font(.system(size: 12))
                                                .foregroundStyle(.thriveOrange)
                                            Text("Event Organizer")
                                                .font(.system(size: 12, weight: .semibold))
                                                .foregroundStyle(.thriveOrange)
                                        }
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Color.thriveOrange.opacity(0.1))
                                        .clipShape(Capsule())
                                    }
                                    
                                    Spacer()
                                    
                                    // Message Organizer Button
                                    if event.organizerId != authViewModel.currentUser?.id {
                                        Button {
                                            Task {
                                                await startChatWithOrganizer()
                                            }
                                        } label: {
                                            HStack(spacing: 6) {
                                                if isCreatingChat {
                                                    ProgressView()
                                                        .tint(.thriveOrange)
                                                } else {
                                                    Image(systemName: "message.fill")
                                                        .font(.system(size: 14))
                                                }
                                                Text("Message")
                                                    .font(.system(size: 14, weight: .semibold))
                                            }
                                            .foregroundColor(.white)
                                            .padding(.horizontal, 16)
                                            .padding(.vertical, 10)
                                            .background(Color.thriveOrange)
                                            .clipShape(Capsule())
                                        }
                                        .disabled(isCreatingChat)
                                    }
                                }
                            }
                            .padding(24)
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 32))
                            .shadow(color: Color.black.opacity(0.05), radius: 15, x: 0, y: 8)
                            
                            // MARK: - Location Map Card
                            VStack(alignment: .leading, spacing: 16) {
                                HStack {
                                    Text("LOCATION")
                                        .font(.system(size: 12, weight: .heavy))
                                        .tracking(1)
                                        .foregroundStyle(Color.black)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Color.black.opacity(0.1))
                                        .clipShape(RoundedRectangle(cornerRadius: 6))
                                    Spacer()
                                }
                                
                                // Location Details
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack(spacing: 12) {
                                        Image(systemName: "mappin.circle.fill")
                                            .font(.system(size: 24))
                                            .foregroundStyle(.thriveOrange)
                                        
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(event.location)
                                                .font(.system(size: 16, weight: .semibold))
                                                .foregroundStyle(.primary)
                                            
                                            if !event.locationDetails.isEmpty {
                                                Text(event.locationDetails)
                                                    .font(.system(size: 14, weight: .medium))
                                                    .foregroundStyle(.secondary)
                                            }
                                        }
                                    }
                                }
                                
                                // Map View
                                if let lat = event.latitude, let lon = event.longitude {
                                    Map(coordinateRegion: .constant(MKCoordinateRegion(
                                        center: CLLocationCoordinate2D(latitude: lat, longitude: lon),
                                        span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
                                    )), annotationItems: [MapPin(coordinate: CLLocationCoordinate2D(latitude: lat, longitude: lon))]) { pin in
                                        MapMarker(coordinate: pin.coordinate, tint: .thriveOrange)
                                    }
                                    .frame(height: 180)
                                    .clipShape(RoundedRectangle(cornerRadius: 16))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16)
                                            .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                                    )
                                    
                                    // Open in Maps Button
                                    Button {
                                        openInMaps(latitude: lat, longitude: lon)
                                    } label: {
                                        HStack {
                                            Image(systemName: "arrow.triangle.turn.up.right.circle.fill")
                                            Text("Open in Maps")
                                                .font(.system(size: 14, weight: .semibold))
                                        }
                                        .foregroundStyle(.thriveOrange)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                        .background(Color.thriveOrange.opacity(0.1))
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                    }
                                } else {
                                    // No coordinates - show placeholder
                                    HStack {
                                        Spacer()
                                        VStack(spacing: 8) {
                                            Image(systemName: "map")
                                                .font(.system(size: 32))
                                                .foregroundStyle(.gray.opacity(0.4))
                                            Text("Map not available")
                                                .font(.system(size: 14, weight: .medium))
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                    }
                                    .frame(height: 120)
                                    .background(Color.gray.opacity(0.1))
                                    .clipShape(RoundedRectangle(cornerRadius: 16))
                                }
                            }
                            .padding(24)
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 32))
                            .shadow(color: Color.black.opacity(0.05), radius: 15, x: 0, y: 8)
                            
                            // Spacer for floating button
                            Spacer(minLength: 120)
                        }
                        .padding(.top, 24) // Spacing between Hero and Content
                        .padding(.horizontal, 20)
                        .offset(y: animateEntry ? 0 : 50)
                        .opacity(animateEntry ? 1 : 0)
                    }
                }
                .ignoresSafeArea(edges: .top)
                
                // MARK: - Floating Sticky Header (Title Only)
                ZStack(alignment: .top) {
                    // Glass Background (Fades in)
                    Rectangle()
                        .fill(.regularMaterial)
                        .ignoresSafeArea()
                        .frame(height: 100) // Covers top area
                        .opacity(headerOpacity)
                    
                    // Sticky Title (Fades in)
                    Text(event.title)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Color.primary)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity) // True Center
                        .padding(.top, 10 + (viewModel_safeAreaTop ?? 47)) // Dynamic or approximate safe area
                        .opacity(headerOpacity)
                        .offset(y: headerTitleOffset) // Slide up animation
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .ignoresSafeArea()
                .alignmentGuide(.top) { _ in 0 }
                .allowsHitTesting(false) // Let touches pass through to list if header is invisible, though it's visibly only title now
                
                // MARK: - Floating Action Button
                
                // MARK: - Floating Action Button
                VStack {
                    Spacer()
                    actionButton
                        .padding(.horizontal, 20)
                        .padding(.bottom, 20)
                        .offset(y: animateEntry ? 0 : 100)
                        .opacity(animateEntry ? 1 : 0)
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showRegistration) {
                EventRegistrationFormView(event: event)
                    .environmentObject(authViewModel)
            }
            .sheet(isPresented: $showRegistrationDetails) {
                if let registration = existingRegistration {
                    RegisteredEventDetailView(
                        registration: registration,
                        event: event
                    )
                }
            }
            .navigationDestination(isPresented: $showChat) {
                if let chatId = chatId, let organizerId = event.organizerId {
                    ChatDetailView(
                        chatId: chatId,
                        otherUserId: organizerId,
                        otherUserName: event.organizerName
                    )
                }
            }
            .task {
                await checkExistingRegistration()
                await fetchOrganizerPhoto()
            }
            .onAppear {
                withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
                    animateEntry = true
                }
            }
            .coordinateSpace(name: "scroll")
            .onPreferenceChange(ScrollOffsetPreferenceKey.self) { value in
                self.scrollOffset = value
            }
        }
    }
    
    // MARK: - Computed Properties
    
    // Simple mock for safe area since we don't have GeometryReader covering everything conveniently for that value
    // In a real app, use @Environment(\.safeAreaInsets) or similar if available/setup
    private var viewModel_safeAreaTop: CGFloat? {
        // This is a rough fallback. Ideally we'd measure it.
        // For now, hardcoding a standard Island/Notch offset approx 47-50
        return nil // Let padding handle it naturally if ignoring safe area
    }
    
    private var headerOpacity: Double {
        // Hero height is 450.
        // Start fading in VERY EARLY (-50) to ensure visibility
        let startFadeOffset: CGFloat = -50
        let endFadeOffset: CGFloat = -200
        
        if scrollOffset > startFadeOffset {
            return 0
        } else if scrollOffset < endFadeOffset {
            return 1
        } else {
            return Double((scrollOffset - startFadeOffset) / (endFadeOffset - startFadeOffset))
        }
    }
    
    private var headerTitleOffset: CGFloat {
        // Slide up effect from -50
        let startFadeOffset: CGFloat = -50
        let endFadeOffset: CGFloat = -200
        
        if scrollOffset > startFadeOffset {
            return 20 // Start lower
        } else if scrollOffset < endFadeOffset {
            return 0 // Settled
        } else {
            let progress = (scrollOffset - startFadeOffset) / (endFadeOffset - startFadeOffset)
            return 20 * (1 - progress)
        }
    }
    
    // MARK: - Components
    
    private var actionButton: some View {
        Button {
            if !isCheckingRegistration && !isAlreadyRegistered {
                let generator = UIImpactFeedbackGenerator(style: .medium)
                generator.impactOccurred()
                showRegistration = true
            } else if isAlreadyRegistered {
                showRegistrationDetails = true
            }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(isAlreadyRegistered ? "REGISTERED" : "GET TICKETS")
                        .font(.system(size: 14, weight: .heavy))
                        .tracking(1)
                        .foregroundStyle(.white.opacity(0.8))
                    
                    Text(isAlreadyRegistered ? "View Pass" : "Register Now")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(.white)
                }
                
                Spacer()
                
                if isCheckingRegistration {
                    ProgressView().tint(.white)
                } else {
                    Image(systemName: isAlreadyRegistered ? "ticket.fill" : "arrow.up.right")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(isAlreadyRegistered ? .black : .white) // Black icon on green
                        .padding(12)
                        .background(isAlreadyRegistered ? Color.white : Color.white.opacity(0.2))
                        .clipShape(Circle())
                }
            }
            .padding(24)
            .background(isAlreadyRegistered ? Color.green : Color.black)
            .clipShape(RoundedRectangle(cornerRadius: 32))
            .shadow(color: (isAlreadyRegistered ? Color.green : Color.black).opacity(0.3), radius: 15, x: 0, y: 8)
        }
        .disabled(isCheckingRegistration)
        .scaleEffect(isPressed ? 0.98 : 1)
        .animation(.spring(response: 0.3), value: isPressed)
    }
    
    // MARK: - Logic
    
    private func checkExistingRegistration() async {
        guard let userId = authViewModel.currentUser?.id else {
            await MainActor.run { isCheckingRegistration = false }
            return
        }
        
        do {
            let registration = try await registrationRepository.checkUserRegistration(userId: userId, eventId: event.id)
            await MainActor.run {
                existingRegistration = registration
                isAlreadyRegistered = (registration != nil)
                isCheckingRegistration = false
            }
        } catch {
            print("Error: \(error.localizedDescription)")
            await MainActor.run { isCheckingRegistration = false }
        }
    }
    
    private func openInMaps(latitude: Double, longitude: Double) {
        let coordinate = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        let placemark = MKPlacemark(coordinate: coordinate)
        let mapItem = MKMapItem(placemark: placemark)
        mapItem.name = event.location
        mapItem.openInMaps(launchOptions: [
            MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDefault
        ])
    }
    
    private func fetchOrganizerPhoto() async {
        guard let organizerId = event.organizerId else { return }
        
        do {
            let db = Firestore.firestore()
            let doc = try await db.collection("users").document(organizerId).getDocument()
            
            if let data = doc.data(), let photoURL = data["profileImageURL"] as? String {
                await MainActor.run {
                    organizerPhotoURL = photoURL
                }
            }
        } catch {
            print("Error fetching organizer photo: \(error)")
        }
    }
    
    private func startChatWithOrganizer() async {
        guard let currentUserId = authViewModel.currentUser?.id,
              let organizerId = event.organizerId,
              organizerId != currentUserId else { return }
        
        isCreatingChat = true
        
        do {
            let chatRepository = ChatRepository()
            let foundChatId = try await chatRepository.findOrCreateDirectChat(
                currentUserId: currentUserId,
                otherUserId: organizerId
            )
            
            await MainActor.run {
                self.chatId = foundChatId
                self.showChat = true
                self.isCreatingChat = false
            }
        } catch {
            print("Error creating chat: \(error)")
            await MainActor.run {
                isCreatingChat = false
            }
        }
    }
}

// MARK: - Local Bento Components (Profile Replicas)

// MARK: - Local Bento Components (Profile Replicas)

    // MARK: - Preference Keys
    
    struct ScrollOffsetPreferenceKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

#Preview {
    EventDetailView(
        event: EventModel(
            eventId: "1",
            title: "SwiftUI Workshop 2025",
            category: "Technology",
            attendanceCount: 45,
            organizerName: "Tech Events Inc.",
            date: "2025-12-18",
            time: "10:00 AM",
            location: "San Francisco Convention Center",
            locationDetails: "Room 305, 3rd Floor",
            imageName: "event1",
            speakers: [],
            userId: "organizer1",
            description: "Join us for an intensive SwiftUI workshop where you'll learn modern iOS development techniques and best practices.",
            tags: ["SwiftUI", "iOS", "Development", "Mobile"]
        )
    )
    .environmentObject(AuthViewModel())
}

