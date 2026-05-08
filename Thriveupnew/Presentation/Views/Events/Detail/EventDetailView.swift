//
//  EventDetailView.swift
//  ThriveUp
//
//  Cinematic event page matching the new auth/people aesthetic:
//    • Full-bleed hero image with floating chrome buttons
//    • White content sheet that overlaps the hero
//    • Unified white cards with orange section pills
//    • Capsule chips for tags
//    • Orange-gradient capsule register CTA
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
    @State private var organizerPhotoURL: String?
    @State private var showChat = false
    @State private var chatId: String?
    @State private var isCreatingChat = false
    @State private var showPosterFullscreen = false
    @State private var showCollegeEmailGate = false

    // True only if the signed-in user has a verified college email
    private var canRegisterForEvents: Bool {
        authViewModel.currentUser?.hasCollegeEmail == true
    }

    // Fixed hero size — evaluated once at view creation so the image
    // never re-measures or "zooms" during scroll bounce or sheet detents.
    private let heroHeight: CGFloat = max(380, UIScreen.main.bounds.height * 0.50)
    private let screenWidth: CGFloat = UIScreen.main.bounds.width

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                Color(uiColor: .systemGroupedBackground).ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        heroSection
                        contentSheet
                            .offset(y: -32)
                        Color.clear.frame(height: 110) // room for floating CTA
                    }
                }
                .ignoresSafeArea(.container, edges: .top)
                .scrollBounceBehavior(.basedOnSize)

                // Floating chrome (back + bookmark)
                floatingChrome
                    .padding(.top, 8)
                    .padding(.horizontal, 18)

                // Floating CTA
                VStack {
                    Spacer()
                    actionButton
                        .padding(.horizontal, 20)
                        .padding(.bottom, 18)
                        .opacity(animateEntry ? 1 : 0)
                        .offset(y: animateEntry ? 0 : 60)
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showRegistration) {
                EventRegistrationFormView(event: event)
                    .environmentObject(authViewModel)
            }
            .sheet(isPresented: $showRegistrationDetails) {
                if let registration = existingRegistration {
                    RegisteredEventDetailView(registration: registration, event: event)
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
                withAnimation(.spring(response: 0.65, dampingFraction: 0.78).delay(0.05)) {
                    animateEntry = true
                }
            }
        }
    }

    // MARK: - Hero

    private var heroSection: some View {
        ZStack(alignment: .bottomLeading) {
            // Solid backing
            Color(uiColor: .systemGray6)
                .frame(width: screenWidth, height: heroHeight)

            // Image
            Group {
                if let url = URL(string: event.imageName), url.scheme != nil {
                    AsyncImage(url: url) { image in
                        image.resizable().scaledToFill()
                    } placeholder: {
                        heroPlaceholder
                    }
                } else {
                    Image(event.imageName)
                        .resizable()
                        .scaledToFill()
                }
            }
            .frame(width: screenWidth, height: heroHeight)
            .clipped()
            .contentShape(Rectangle())
            .onTapGesture { showPosterFullscreen = true }

            // Bottom gradient
            LinearGradient(
                colors: [
                    Color.black.opacity(0.78),
                    Color.black.opacity(0.30),
                    Color.clear
                ],
                startPoint: .bottom,
                endPoint: .top
            )
            .frame(width: screenWidth, height: heroHeight * 0.62)
            .frame(maxHeight: .infinity, alignment: .bottom)
            .allowsHitTesting(false)

            // Title overlay
            VStack(alignment: .leading, spacing: 12) {
                // Category pill
                HStack(spacing: 5) {
                    Image(systemName: "sparkle")
                        .font(.system(size: 9, weight: .black))
                    Text(event.category.uppercased())
                        .font(.system(size: 10, weight: .heavy))
                        .tracking(1.2)
                        .lineLimit(1)
                }
                .foregroundStyle(Color.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Capsule().fill(Color.thriveOrange))

                // Title
                Text(event.title)
                    .font(.system(size: 32, weight: .black))
                    .foregroundStyle(Color.white)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
                    .shadow(color: Color.black.opacity(0.45), radius: 6, x: 0, y: 3)
                    .tracking(-0.5)

                // Date / time / location chips
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        heroChip(icon: "calendar", text: event.date)
                        heroChip(icon: "clock", text: event.time)
                    }
                    HStack(spacing: 6) {
                        Image(systemName: "mappin.and.ellipse")
                            .font(.system(size: 11, weight: .heavy))
                            .foregroundStyle(Color.white.opacity(0.92))
                        Text(event.location)
                            .font(.system(size: 13, weight: .heavy))
                            .foregroundStyle(Color.white.opacity(0.95))
                            .lineLimit(1)
                    }
                    .shadow(color: Color.black.opacity(0.35), radius: 4, x: 0, y: 2)
                }
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 48)
            .opacity(animateEntry ? 1 : 0)
            .offset(y: animateEntry ? 0 : 12)
            .allowsHitTesting(false)
        }
        .frame(width: screenWidth, height: heroHeight)
        .clipped()
    }

    private var heroPlaceholder: some View {
        ZStack {
            LinearGradient(
                colors: [Color.thriveOrange.opacity(0.30), Color.thriveOrange.opacity(0.08)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Image(systemName: "calendar")
                .font(.system(size: 88, weight: .black))
                .foregroundStyle(Color.thriveOrange.opacity(0.45))
        }
    }

    private func heroChip(icon: String, text: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .black))
            Text(text)
                .font(.system(size: 11, weight: .heavy))
                .lineLimit(1)
        }
        .foregroundStyle(Color.white)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(Color.white.opacity(0.25), lineWidth: 0.5))
    }

    // MARK: - Floating chrome

    private var floatingChrome: some View {
        HStack {
            Button { dismiss() } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 14, weight: .black))
                    .foregroundStyle(Color.black)
                    .frame(width: 38, height: 38)
                    .background(.ultraThinMaterial, in: Circle())
                    .overlay(Circle().stroke(Color.white.opacity(0.5), lineWidth: 0.5))
            }
            .buttonStyle(.plain)

            Spacer()

            Button {
                let g = UIImpactFeedbackGenerator(style: .light)
                g.impactOccurred()
                withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                    isBookmarked.toggle()
                }
            } label: {
                Image(systemName: isBookmarked ? "bookmark.fill" : "bookmark")
                    .font(.system(size: 14, weight: .black))
                    .foregroundStyle(isBookmarked ? Color.thriveOrange : Color.black)
                    .frame(width: 38, height: 38)
                    .background(.ultraThinMaterial, in: Circle())
                    .overlay(Circle().stroke(Color.white.opacity(0.5), lineWidth: 0.5))
                    .contentTransition(.symbolEffect(.replace))
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Content sheet

    private var contentSheet: some View {
        VStack(spacing: 16) {
            // Quick stats strip (date / time / going)
            statsStrip

            // About card
            aboutCard

            // Tags section (if any)
            if !event.tags.isEmpty {
                tagsCard
            }

            // Organizer card
            organizerCard

            // Venue card (only when in-person)
            if !isOnlineLocation {
                venueCard
            }

            Color.clear.frame(height: 8)
        }
        .padding(.horizontal, 16)
        .padding(.top, 22)
        .padding(.bottom, 20)
        .background(
            EventTopRoundedShape(radius: 32)
                .fill(Color(uiColor: .systemGroupedBackground))
        )
        .opacity(animateEntry ? 1 : 0)
        .offset(y: animateEntry ? 0 : 18)
    }

    // MARK: - Stats strip

    private var statsStrip: some View {
        HStack(spacing: 8) {
            statTile(icon: "calendar", label: "DATE", value: event.date)
            statDivider
            statTile(icon: "clock", label: "TIME", value: event.time)
            statDivider
            statTile(icon: "person.2.fill", label: "GOING", value: "\(event.attendanceCount)")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
        .background(
            Capsule().fill(
                LinearGradient(
                    colors: [Color.thriveOrange, Color.thriveOrange.opacity(0.92)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
        )
        .shadow(color: Color.thriveOrange.opacity(0.30), radius: 14, x: 0, y: 8)
    }

    private func statTile(icon: String, label: String, value: String) -> some View {
        VStack(spacing: 3) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .black))
                Text(label)
                    .font(.system(size: 9, weight: .heavy))
                    .tracking(1)
            }
            .foregroundStyle(Color.white.opacity(0.8))

            Text(value)
                .font(.system(size: 13, weight: .black))
                .foregroundStyle(Color.white)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
    }

    private var statDivider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.30))
            .frame(width: 1, height: 28)
    }

    // MARK: - About card

    private var aboutCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader(title: "ABOUT", icon: "text.alignleft", accent: Color.thriveOrange)

            if let description = event.description, !description.isEmpty {
                Text(description)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Color.black.opacity(0.78))
                    .lineSpacing(4)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                Text("No description provided.")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Color.secondary)
                    .italic()
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(18)
        .background(unifiedCardBackground)
    }

    // MARK: - Tags card

    private var tagsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                sectionHeader(title: "TOPICS", icon: "tag.fill", accent: Color.thriveOrange)
                Spacer()
                Text("\(event.tags.count)")
                    .font(.system(size: 12, weight: .heavy))
                    .foregroundStyle(Color.thriveOrange)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Color.thriveOrange.opacity(0.10)))
            }

            EventFlowLayout(spacing: 8) {
                ForEach(event.tags, id: \.self) { tag in
                    Text(tag)
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundStyle(Color.thriveOrange)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(Color.thriveOrange.opacity(0.08)))
                        .overlay(Capsule().stroke(Color.thriveOrange.opacity(0.18), lineWidth: 1))
                }
            }
        }
        .padding(18)
        .background(unifiedCardBackground)
    }

    // MARK: - Organizer card

    private var organizerCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionHeader(title: "ORGANIZER", icon: "person.crop.circle.badge.checkmark", accent: Color.thriveOrange)

            HStack(spacing: 12) {
                // Photo
                Group {
                    if let url = URL(string: organizerPhotoURL ?? ""), !(organizerPhotoURL ?? "").isEmpty {
                        AsyncImage(url: url) { image in
                            image.resizable().scaledToFill()
                        } placeholder: {
                            organizerPlaceholder
                        }
                    } else {
                        organizerPlaceholder
                    }
                }
                .frame(width: 52, height: 52)
                .clipShape(Circle())
                .overlay(Circle().stroke(Color.thriveOrange.opacity(0.3), lineWidth: 1.5))

                // Name + verified
                VStack(alignment: .leading, spacing: 3) {
                    Text(event.organizerName)
                        .font(.system(size: 15, weight: .black))
                        .foregroundStyle(Color.black)
                        .lineLimit(1)

                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 10, weight: .black))
                            .foregroundStyle(Color.thriveOrange)
                        Text("Verified organizer")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Color.black.opacity(0.55))
                    }
                }

                Spacer(minLength: 0)
            }

            // Message button (only if not own event)
            if event.organizerId != authViewModel.currentUser?.id {
                Button {
                    let g = UIImpactFeedbackGenerator(style: .medium)
                    g.impactOccurred()
                    Task { await startChatWithOrganizer() }
                } label: {
                    HStack(spacing: 6) {
                        if isCreatingChat {
                            ProgressView().tint(Color.thriveOrange)
                        } else {
                            Image(systemName: "bubble.left.fill")
                                .font(.system(size: 12, weight: .black))
                            Text("Message organizer")
                                .font(.system(size: 13, weight: .heavy))
                        }
                    }
                    .foregroundStyle(Color.thriveOrange)
                    .frame(maxWidth: .infinity)
                    .frame(height: 40)
                    .background(Capsule().fill(Color.thriveOrange.opacity(0.10)))
                    .overlay(Capsule().stroke(Color.thriveOrange.opacity(0.25), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .disabled(isCreatingChat)
            }
        }
        .padding(18)
        .background(unifiedCardBackground)
    }

    private var organizerPlaceholder: some View {
        ZStack {
            Circle().fill(Color.thriveOrange.opacity(0.12))
            Image(systemName: "person.fill")
                .font(.system(size: 22, weight: .black))
                .foregroundStyle(Color.thriveOrange.opacity(0.55))
        }
    }

    // MARK: - Venue card

    private var venueCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionHeader(title: "VENUE", icon: "location.fill", accent: Color.thriveOrange)

            // Map (only if coordinates exist)
            if let lat = event.latitude, let lon = event.longitude {
                ZStack(alignment: .topTrailing) {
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

                    // "IN PERSON" badge floating top-right of map
                    HStack(spacing: 4) {
                        Image(systemName: "person.fill")
                            .font(.system(size: 8, weight: .black))
                        Text("IN PERSON")
                            .font(.system(size: 9, weight: .heavy))
                            .tracking(1)
                    }
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Color.thriveOrange))
                    .padding(10)
                }
                .frame(height: 180)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .allowsHitTesting(false)
            }

            // Location text
            VStack(alignment: .leading, spacing: 3) {
                Text(event.location)
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundStyle(Color.black)
                    .lineLimit(2)
                if !event.locationDetails.isEmpty {
                    Text(event.locationDetails)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.black.opacity(0.55))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // Open in maps button
            if let lat = event.latitude, let lon = event.longitude {
                Button {
                    openInMaps(latitude: lat, longitude: lon)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.triangle.turn.up.right.circle.fill")
                            .font(.system(size: 13, weight: .black))
                        Text("Open in Maps")
                            .font(.system(size: 13, weight: .heavy))
                    }
                    .foregroundStyle(Color.thriveOrange)
                    .frame(maxWidth: .infinity)
                    .frame(height: 40)
                    .background(Capsule().fill(Color.thriveOrange.opacity(0.10)))
                    .overlay(Capsule().stroke(Color.thriveOrange.opacity(0.25), lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(18)
        .background(unifiedCardBackground)
    }

    // MARK: - Section header (orange pill)

    private func sectionHeader(title: String, icon: String, accent: Color) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 9, weight: .black))
            Text(title)
                .font(.system(size: 11, weight: .heavy))
                .tracking(1.4)
        }
        .foregroundStyle(accent)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Capsule().fill(accent.opacity(0.10)))
    }

    // MARK: - Unified card background

    private var unifiedCardBackground: some View {
        RoundedRectangle(cornerRadius: 22, style: .continuous)
            .fill(Color.white)
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(Color.black.opacity(0.05), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 4)
    }

    // MARK: - Action button (Register)

    private var actionButton: some View {
        Button {
            let g = UIImpactFeedbackGenerator(style: .heavy)
            g.impactOccurred()
            if isCheckingRegistration { return }
            if isAlreadyRegistered {
                showRegistrationDetails = true
                return
            }
            // Gate: only college-email users can register for events
            if canRegisterForEvents {
                showRegistration = true
            } else {
                showCollegeEmailGate = true
            }
        } label: {
            ZStack {
                if isCheckingRegistration {
                    ProgressView().progressViewStyle(.circular).tint(Color.white)
                } else {
                    HStack(spacing: 10) {
                        Image(systemName: actionIcon)
                            .font(.system(size: 14, weight: .black))
                        Text(actionTitle)
                            .font(.system(size: 17, weight: .bold))
                        Spacer(minLength: 0)
                        Image(systemName: actionTrailingIcon)
                            .font(.system(size: 14, weight: .black))
                    }
                    .padding(.horizontal, 20)
                }
            }
            .foregroundStyle(Color.white)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(
                Capsule().fill(
                    LinearGradient(
                        colors: actionGradientColors,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            )
            .shadow(
                color: actionShadowColor.opacity(0.40),
                radius: 16,
                x: 0,
                y: 8
            )
        }
        .buttonStyle(EventPressableStyle())
        .disabled(isCheckingRegistration)
        .alert("College email required", isPresented: $showCollegeEmailGate) {
            Button("Got it", role: .cancel) { }
        } message: {
            Text("Event registration is reserved for verified college accounts. Sign in with your college email (.edu / .ac / .edu.in) to register.\n\nYou can still chat, post, and explore events without one.")
        }
    }

    // MARK: - Action button computed style

    private var actionIcon: String {
        if isAlreadyRegistered { return "ticket.fill" }
        if !canRegisterForEvents { return "lock.fill" }
        return "sparkles"
    }

    private var actionTitle: String {
        if isAlreadyRegistered { return "View My Pass" }
        if !canRegisterForEvents { return "College email required" }
        return "Register Now"
    }

    private var actionTrailingIcon: String {
        if !canRegisterForEvents { return "info.circle.fill" }
        return "arrow.right"
    }

    private var actionGradientColors: [Color] {
        if isAlreadyRegistered {
            return [Color.green, Color.green.opacity(0.85)]
        }
        if !canRegisterForEvents {
            return [Color.black.opacity(0.65), Color.black.opacity(0.50)]
        }
        return [Color.thriveOrange, Color.thriveOrange.opacity(0.88)]
    }

    private var actionShadowColor: Color {
        if isAlreadyRegistered { return Color.green }
        if !canRegisterForEvents { return Color.black }
        return Color.thriveOrange
    }

    // MARK: - Computed

    private var isOnlineLocation: Bool {
        let combined = "\(event.location) \(event.locationDetails)".lowercased()
        let onlineKeywords = ["online", "virtual", "remote", "zoom", "google meet", "teams", "webinar"]
        return onlineKeywords.contains { combined.contains($0) }
    }

    // MARK: - Logic (preserved)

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
                await MainActor.run { organizerPhotoURL = photoURL }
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
            await MainActor.run { isCreatingChat = false }
        }
    }
}

// MARK: - Top-rounded background shape

private struct EventTopRoundedShape: Shape {
    var radius: CGFloat = 32

    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: [.topLeft, .topRight],
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}

// MARK: - Pressable button style

private struct EventPressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.easeOut(duration: 0.18), value: configuration.isPressed)
    }
}

// MARK: - Flow layout for chips

private struct EventFlowLayout: Layout {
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

// MARK: - Full screen poster

private struct EventPosterFullScreenView: View {
    @Environment(\.dismiss) private var dismiss
    let imageName: String

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()

            Group {
                if let url = URL(string: imageName), url.scheme != nil {
                    AsyncImage(url: url) { image in
                        image.resizable().scaledToFit()
                    } placeholder: {
                        ProgressView().tint(Color.white)
                    }
                } else {
                    Image(imageName).resizable().scaledToFit()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onTapGesture { dismiss() }

            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .black))
                    .foregroundStyle(Color.white)
                    .frame(width: 38, height: 38)
                    .background(Color.white.opacity(0.16), in: Circle())
            }
            .padding(.top, 54)
            .padding(.trailing, 20)
        }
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
