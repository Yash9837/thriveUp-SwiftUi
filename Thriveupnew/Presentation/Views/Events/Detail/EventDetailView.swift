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
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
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
    @State private var showPosterFullscreen = false
    
    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                let screenSize = proxy.size
                
                ZStack {
                    backgroundLayer
                    
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 0) {
                            heroSection(screenSize: screenSize)
                                .frame(maxWidth: screenSize.width)
                            contentSection
                                .frame(maxWidth: screenSize.width)
                        }
                    }
                    .ignoresSafeArea(edges: .top)
                    
                    stickyHeader
                    
                    VStack {
                        Spacer()
                        actionButton
                            .padding(.horizontal, 20)
                            .padding(.bottom, 20)
                            .offset(y: animateEntry ? 0 : 100)
                            .opacity(animateEntry ? 1 : 0)
                    }
                }
                .frame(width: screenSize.width, height: screenSize.height, alignment: .top)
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
                    ChatDetailScreenV2(
                        chatId: chatId,
                        otherUserId: organizerId,
                        otherUserName: event.organizerName
                    )
                }
            }
            .fullScreenCover(isPresented: $showPosterFullscreen) {
                EventPosterFullScreenView(imageName: event.imageName)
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
    
    private var backgroundLayer: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 1.0, green: 0.98, blue: 0.96),
                    Color(uiColor: .systemGroupedBackground)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            
            Circle()
                .fill(Color.thriveOrange.opacity(0.14))
                .frame(width: 260, height: 260)
                .blur(radius: 30)
                .offset(x: -150, y: -350)
            
            Circle()
                .fill(Color.orange.opacity(0.08))
                .frame(width: 220, height: 220)
                .blur(radius: 20)
                .offset(x: 170, y: -180)
        }
        .ignoresSafeArea()
    }
    
    private func heroSection(screenSize: CGSize) -> some View {
        let heroHeight = heroHeight(for: screenSize)
        
        return ZStack(alignment: .bottomLeading) {
            Color.black
            
            heroImageLayer(heroWidth: screenSize.width, heroHeight: heroHeight)
                .contentShape(Rectangle())
                .onTapGesture { showPosterFullscreen = true }
                .frame(maxWidth: .infinity, maxHeight: heroHeight, alignment: .center)
            
            LinearGradient(
                colors: [.black.opacity(0.88), .black.opacity(0.35), .clear],
                startPoint: .bottom,
                endPoint: .top
            )
            .allowsHitTesting(false)
            
            VStack(alignment: .leading, spacing: 12) {
                sectionBadge(event.category.uppercased(), isHero: true)
                
                Text(event.title)
                    .font(.system(size: 28, weight: .black))
                    .foregroundStyle(.white)
                    .lineLimit(3)
                    .shadow(color: .black.opacity(0.35), radius: 12, x: 0, y: 5)
                
                HStack(spacing: 8) {
                    HeroMetaChip(icon: "calendar", text: event.date)
                    HeroMetaChip(icon: "clock", text: event.time)
                }
                
                HStack(spacing: 6) {
                    Image(systemName: "mappin.and.ellipse")
                        .foregroundStyle(.white.opacity(0.9))
                    Text(event.location)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.95))
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 44)
            .allowsHitTesting(false)
        }
        .frame(maxWidth: .infinity)
        .frame(height: heroHeight)
        .clipped()
        .overlay(alignment: .top) {
            heroControls
        }
        .overlay(alignment: .bottom) {
            heroStatsStrip
                .padding(.horizontal, 20)
                .offset(y: 14)
        }
        .background(
            GeometryReader { proxy in
                Color.clear.preference(
                    key: ScrollOffsetPreferenceKey.self,
                    value: proxy.frame(in: .named("scroll")).minY
                )
            }
        )
    }
    
    @ViewBuilder
    private func heroImageLayer(heroWidth: CGFloat, heroHeight: CGFloat) -> some View {
        if let url = URL(string: event.imageName), url.scheme != nil {
            AsyncImage(url: url) { image in
                image
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: heroWidth * 0.95, maxHeight: heroHeight)
                    .clipped()
            } placeholder: {
                Rectangle().fill(Color.gray.opacity(0.12))
                    .frame(width: heroWidth, height: heroHeight)
            }
        } else {
            Image(event.imageName)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: heroWidth * 0.95, maxHeight: heroHeight)
                .clipped()
        }
    }
    
    private func heroHeight(for size: CGSize) -> CGFloat {
        // Use min dimension so landscape devices don't overshoot height; clamp for consistency.
        let base = min(size.width, size.height) * 0.8
        return min(max(base, 340), 520)
    }
    
    private var heroControls: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 38, height: 38)
                    .background(Color.black.opacity(0.35))
                    .clipShape(Circle())
                    .overlay(
                        Circle()
                            .stroke(Color.white.opacity(0.18), lineWidth: 1)
                    )
            }
            
            Spacer()
            
            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                    isBookmarked.toggle()
                }
            } label: {
                Image(systemName: isBookmarked ? "bookmark.fill" : "bookmark")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 38, height: 38)
                    .background(Color.black.opacity(0.35))
                    .clipShape(Circle())
                    .overlay(
                        Circle()
                            .stroke(Color.white.opacity(0.18), lineWidth: 1)
                    )
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 10 + (viewModel_safeAreaTop ?? 47))
    }
    
    private var heroStatsStrip: some View {
        HStack(spacing: 10) {
            EventMetaTile(icon: "calendar", title: "Date", value: event.date)
            EventMetaTile(icon: "clock", title: "Time", value: event.time)
            EventMetaTile(icon: "person.2.fill", title: "Going", value: "\(event.attendanceCount)")
        }
        .padding(10)
        .background(
            LinearGradient(
                colors: [Color.thriveOrange, Color.thriveOrange],
                startPoint: .leading,
                endPoint: .trailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.white.opacity(0.22), lineWidth: 1)
        )
        .shadow(color: Color.thriveOrange.opacity(0.35), radius: 14, x: 0, y: 8)
    }
    
    private var contentSection: some View {
        VStack(spacing: 18) {
            aboutCard
            highlightsCard
            organizerAndLocationCards
            Spacer(minLength: 120)
        }
        .padding(.top, 32)
        .padding(.horizontal, 16)
        .offset(y: animateEntry ? 0 : 45)
        .opacity(animateEntry ? 1 : 0)
    }
    
    private var aboutCard: some View {
        panelCard(
            colors: [Color(red: 1.0, green: 0.975, blue: 0.95), Color.white],
            stroke: Color.thriveOrange.opacity(0.24),
            shadowColor: Color.thriveOrange.opacity(0.16)
        ) {
            VStack(alignment: .leading, spacing: 16) {
                SectionHeadline(
                    icon: "sparkles",
                    title: "About This Event",
                    subtitle: event.category
                )
                
                if let description = event.description, !description.isEmpty {
                    Text(description)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(Color.primary.opacity(0.85))
                        .lineSpacing(6)
                } else {
                    Text("No description provided.")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(Color.secondary)
                        .italic()
                }
                
                if !event.tags.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Topics")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.secondary)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(event.tags, id: \.self) { tag in
                                    Text(tag)
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 9)
                                        .background(Color.thriveOrange)
                                        .clipShape(Capsule())
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }
            }
        }
    }
    
    private var highlightsCard: some View {
        panelCard(
            colors: [Color.white, Color(red: 0.97, green: 0.985, blue: 1.0)],
            stroke: Color.blue.opacity(0.12),
            shadowColor: Color.blue.opacity(0.1)
        ) {
            VStack(alignment: .leading, spacing: 16) {
                SectionHeadline(
                    icon: "square.grid.2x2.fill",
                    title: "Event Snapshot"
                )
                
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    SnapshotMetricTile(
                        icon: "person.3.fill",
                        label: "Interested",
                        value: "\(event.attendanceCount)"
                    )
                    SnapshotMetricTile(
                        icon: "tag.fill",
                        label: "Category",
                        value: event.category
                    )
                    SnapshotMetricTile(
                        icon: isOnlineLocation ? "wifi" : "mappin.and.ellipse",
                        label: "Mode",
                        value: isOnlineLocation ? "Online" : "In Person"
                    )
                    SnapshotMetricTile(
                        icon: "clock.fill",
                        label: "Starts",
                        value: event.time
                    )
                }
            }
        }
    }
    
    @ViewBuilder
    private var organizerAndLocationCards: some View {
        if isOnlineLocation {
            organizerCard
        } else if horizontalSizeClass == .regular {
            HStack(alignment: .top, spacing: 16) {
                organizerCard
                    .frame(maxWidth: .infinity, alignment: .top)
                locationCard
                    .frame(maxWidth: .infinity, alignment: .top)
            }
        } else {
            VStack(spacing: 18) {
                organizerCard
                locationCard
            }
        }
    }
    
    private var organizerCard: some View {
        panelCard(
            colors: [Color.white, Color(red: 0.985, green: 0.985, blue: 0.995)],
            stroke: Color.thriveOrange.opacity(0.15),
            shadowColor: Color.black.opacity(0.1)
        ) {
            VStack(alignment: .leading, spacing: 16) {
                SectionHeadline(
                    icon: "person.crop.circle.badge.checkmark",
                    title: "Organizer"
                )
                
                HStack(spacing: 14) {
                    AsyncImage(url: URL(string: organizerPhotoURL ?? "")) { image in
                        image
                            .resizable()
                            .scaledToFill()
                    } placeholder: {
                        Image(systemName: "person.circle.fill")
                            .resizable()
                            .foregroundStyle(.gray.opacity(0.28))
                    }
                    .frame(width: 68, height: 68)
                    .clipShape(Circle())
                    .overlay(
                        Circle()
                            .stroke(Color.thriveOrange.opacity(0.3), lineWidth: 1.5)
                    )
                    
                    VStack(alignment: .leading, spacing: 5) {
                        Text(event.organizerName)
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(.primary)
                            .lineLimit(2)
                        
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.system(size: 13))
                                .foregroundStyle(.thriveOrange)
                            Text("Verified Organizer")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(.secondary)
                        }
                    }
                    
                    Spacer(minLength: 0)
                }
                
                HStack(spacing: 8) {
                    InlineTag(icon: "person.2.fill", text: "Community Host")
                    InlineTag(icon: "sparkles", text: "Active")
                }
                
                if event.organizerId != authViewModel.currentUser?.id {
                    Button {
                        Task {
                            await startChatWithOrganizer()
                        }
                    } label: {
                        HStack {
                            if isCreatingChat {
                                ProgressView()
                                    .tint(.thriveOrange)
                            } else {
                                Image(systemName: "bubble.left.and.bubble.right.fill")
                                    .font(.system(size: 14, weight: .semibold))
                                Text("Message Organizer")
                                    .font(.system(size: 14, weight: .semibold))
                            }
                        }
                        .foregroundStyle(.thriveOrange)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            LinearGradient(
                                colors: [Color.thriveOrange.opacity(0.18), Color.orange.opacity(0.08)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .disabled(isCreatingChat)
                }
            }
        }
    }
    
    private var locationCard: some View {
        panelCard(
            colors: [Color.white, Color(red: 0.96, green: 0.98, blue: 1.0)],
            stroke: Color.blue.opacity(0.14),
            shadowColor: Color.blue.opacity(0.08)
        ) {
            VStack(alignment: .leading, spacing: 16) {
                SectionHeadline(
                    icon: "location.fill",
                    title: "Venue"
                )
                
                if let lat = event.latitude, let lon = event.longitude {
                    ZStack(alignment: .topLeading) {
                        Map(
                            coordinateRegion: .constant(
                                MKCoordinateRegion(
                                    center: CLLocationCoordinate2D(latitude: lat, longitude: lon),
                                    span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
                                )
                            ),
                            annotationItems: [MapPin(coordinate: CLLocationCoordinate2D(latitude: lat, longitude: lon))]
                        ) { pin in
                            MapMarker(coordinate: pin.coordinate, tint: .thriveOrange)
                        }
                        
                        Text("IN PERSON")
                            .font(.system(size: 10, weight: .bold))
                            .tracking(1)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .background(Color.thriveOrange)
                            .clipShape(Capsule())
                            .padding(10)
                    }
                    .frame(height: 208)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.white.opacity(0.55), lineWidth: 1)
                    )
                    .shadow(color: Color.black.opacity(0.08), radius: 10, x: 0, y: 6)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(event.location)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(2)
                        
                        if !event.locationDetails.isEmpty {
                            Text(event.locationDetails)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 2)
                    .padding(.vertical, 2)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.white.opacity(0.75))
                    )
                    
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
                        .background(
                            LinearGradient(
                                colors: [Color.thriveOrange.opacity(0.18), Color.orange.opacity(0.08)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                } else {
                    HStack {
                        Spacer()
                        VStack(spacing: 8) {
                            Image(systemName: "map")
                                .font(.system(size: 32))
                                .foregroundStyle(.gray.opacity(0.45))
                            Text("Map not available")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    .frame(height: 130)
                    .background(Color.gray.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
            }
        }
    }
    
    private var stickyHeader: some View {
        ZStack(alignment: .top) {
            ZStack {
                Rectangle()
                    .fill(.regularMaterial)
                LinearGradient(
                    colors: [Color.white.opacity(0.45), Color.clear],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .ignoresSafeArea()
            .frame(height: 100)
            .opacity(headerOpacity)
            
            Text(event.title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Color.primary)
                .lineLimit(1)
                .frame(maxWidth: .infinity)
                .padding(.top, 10 + (viewModel_safeAreaTop ?? 47))
                .opacity(headerOpacity)
                .offset(y: headerTitleOffset)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
    
    private func sectionBadge(_ text: String, isHero: Bool = false) -> some View {
        Text(text)
            .font(.system(size: 12, weight: .heavy))
            .tracking(1)
            .foregroundStyle(isHero ? Color.white : Color.thriveOrange)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(isHero ? Color.thriveOrange.opacity(0.88) : Color.thriveOrange.opacity(0.14))
            .clipShape(Capsule())
    }
    
    @ViewBuilder
    private func panelCard<Content: View>(
        colors: [Color],
        stroke: Color,
        shadowColor: Color,
        @ViewBuilder content: () -> Content
    ) -> some View {
        content()
            .padding(22)
            .background(
                LinearGradient(
                    colors: colors,
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 28))
            .overlay(
                RoundedRectangle(cornerRadius: 28)
                    .stroke(stroke, lineWidth: 1)
            )
            .shadow(color: shadowColor, radius: 16, x: 0, y: 8)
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
        // Hero + floating strip pushes perceived start lower, so fade slightly later.
        let startFadeOffset: CGFloat = -80
        let endFadeOffset: CGFloat = -250
        
        if scrollOffset > startFadeOffset {
            return 0
        } else if scrollOffset < endFadeOffset {
            return 1
        } else {
            return Double((scrollOffset - startFadeOffset) / (endFadeOffset - startFadeOffset))
        }
    }
    
    private var headerTitleOffset: CGFloat {
        let startFadeOffset: CGFloat = -80
        let endFadeOffset: CGFloat = -250
        
        if scrollOffset > startFadeOffset {
            return 20 // Start lower
        } else if scrollOffset < endFadeOffset {
            return 0 // Settled
        } else {
            let progress = (scrollOffset - startFadeOffset) / (endFadeOffset - startFadeOffset)
            return 20 * (1 - progress)
        }
    }
    
    private var isOnlineLocation: Bool {
        let locationText = event.location.lowercased()
        let detailsText = event.locationDetails.lowercased()
        let combined = "\(locationText) \(detailsText)"
        
        let onlineKeywords = [
            "online",
            "virtual",
            "remote",
            "zoom",
            "google meet",
            "teams",
            "webinar"
        ]
        
        return onlineKeywords.contains { combined.contains($0) }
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
            .padding(18)
            .background(
                isAlreadyRegistered
                ? LinearGradient(
                    colors: [Color.green, Color.mint],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                : LinearGradient(
                    colors: [Color.thriveOrange, Color.orange],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 32))
            .shadow(color: (isAlreadyRegistered ? Color.green : Color.thriveOrange).opacity(0.35), radius: 20, x: 0, y: 10)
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

private struct HeroMetaChip: View {
    let icon: String
    let text: String
    
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
            Text(text)
                .lineLimit(1)
        }
        .font(.system(size: 11, weight: .semibold))
        .foregroundStyle(.white)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color.black.opacity(0.35))
        .clipShape(Capsule())
        .overlay(
            Capsule()
                .stroke(Color.white.opacity(0.2), lineWidth: 1)
        )
    }
}

private struct EventMetaTile: View {
    let icon: String
    let title: String
    let value: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 11, weight: .semibold))
                Text(title)
                    .font(.system(size: 10, weight: .semibold))
                    .textCase(.uppercase)
                    .lineLimit(1)
            }
            .foregroundStyle(.white.opacity(0.82))
            
            Text(value)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(.white)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .background(Color.white.opacity(0.18))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.white.opacity(0.2), lineWidth: 1)
        )
    }
}

private struct SectionHeadline: View {
    let icon: String
    let title: String
    var subtitle: String? = nil
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.thriveOrange)
                .frame(width: 26, height: 26)
                .background(Color.thriveOrange.opacity(0.12))
                .clipShape(Circle())
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title.uppercased())
                    .font(.system(size: 12, weight: .heavy))
                    .tracking(0.8)
                    .foregroundStyle(Color.primary.opacity(0.88))
                
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            
            Spacer()
        }
    }
}

private struct SnapshotMetricTile: View {
    let icon: String
    let label: String
    let value: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .semibold))
                Text(label.uppercased())
                    .font(.system(size: 10, weight: .bold))
                    .tracking(0.7)
                    .lineLimit(1)
            }
            .foregroundStyle(.thriveOrange)
            
            Text(value)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.black.opacity(0.9))
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 70, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.white.opacity(0.78))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.black.opacity(0.04), lineWidth: 1)
        )
    }
}

private struct InlineTag: View {
    let icon: String
    let text: String
    
    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
            Text(text)
                .font(.system(size: 12, weight: .semibold))
                .lineLimit(1)
        }
        .foregroundStyle(.secondary)
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(Color.white.opacity(0.75))
        .clipShape(Capsule())
    }
}

private struct EventPosterFullScreenView: View {
    @Environment(\.dismiss) private var dismiss
    
    let imageName: String
    
    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()
            
            Group {
                if let url = URL(string: imageName), url.scheme != nil {
                    AsyncImage(url: url) { image in
                        image
                            .resizable()
                            .scaledToFit()
                    } placeholder: {
                        ProgressView()
                            .tint(.white)
                    }
                } else {
                    Image(imageName)
                        .resizable()
                        .scaledToFit()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onTapGesture {
                dismiss()
            }
            
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 38, height: 38)
                    .background(Color.white.opacity(0.16))
                    .clipShape(Circle())
            }
            .padding(.top, 54)
            .padding(.trailing, 20)
        }
    }
}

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
