//
//  SwipeableEventCard.swift
//  ThriveUp
//
//  Created on 12/18/25.
//

import SwiftUI

//
//  SwipeableEventCard.swift
//  ThriveUp
//
//  Created on 12/18/25.
//

import SwiftUI
import MapKit
import FirebaseCore
import FirebaseFirestore

struct SwipeableEventCard: View {
    let event: EventModel
    let onSwipeRight: () -> Void  // Bookmark
    let onSwipeLeft: () -> Void   // Skip
    let onTap: () -> Void         // Show details in sheet
    
    @State private var offset: CGSize = .zero
    @State private var rotation: Double = 0
    @State private var isFlipped = false
    @State private var rotationAngle: Double = 0
    @State private var organizerPhotoURL: String?
    
    private let swipeThreshold: CGFloat = 120
    private let cardWidth = UIScreen.main.bounds.width - 40
    // Slightly taller for a more "poster" look
    private let cardHeight = UIScreen.main.bounds.height * 0.68
    
    var body: some View {
        ZStack {
            // Back of card (Event Details)
            cardBack
                .rotation3DEffect(.degrees(rotationAngle + 180), axis: (x: 0, y: 1, z: 0))
                .opacity(isFlipped ? 1 : 0)
            
            // Front of card (Event Image)
            cardFront
                .rotation3DEffect(.degrees(rotationAngle), axis: (x: 0, y: 1, z: 0))
                .opacity(isFlipped ? 0 : 1)
        }
        .frame(width: cardWidth, height: cardHeight)
        .offset(offset)
        .rotationEffect(.degrees(rotation))
        .gesture(
            DragGesture()
                .onChanged { gesture in
                    offset = gesture.translation
                    rotation = Double(gesture.translation.width / 20)
                }
                .onEnded { gesture in
                    handleSwipeEnd(gesture: gesture)
                }
        )
        .onTapGesture {
            flipCard()
        }
        // Deep Premium Shadow
        .shadow(color: Color.black.opacity(0.2), radius: 20, x: 0, y: 12)
        .task {
            await fetchOrganizerPhoto()
        }
    }
    
    // MARK: - Card Front (Image)
    
    private var cardFront: some View {
        ZStack(alignment: .bottom) {
            // Background Image
            CachedAsyncImage(url: URL(string: event.imageName)) { image in
                image
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: cardWidth, height: cardHeight)
                    .clipped()
            } placeholder: {
                gradientPlaceholder
            }
            .background(Color.black)
            
            // Gradient Overlay (Cinema style)
            LinearGradient(
                colors: [
                    .black.opacity(0.85),
                    .black.opacity(0.4),
                    .clear
                ],
                startPoint: .bottom,
                endPoint: .top
            )
            .frame(height: cardHeight * 0.5)
            
            // Swipe Indicators
            swipeIndicators
            
            // Content
            VStack(alignment: .leading, spacing: 12) {
                // Top Tags
                HStack {
                    Text(event.category.uppercased())
                        .font(.system(size: 11, weight: .black))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.white)
                        .clipShape(Capsule())
                    
                    Spacer()
                    
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.turn.up.right")
                        Text("FLIP")
                    }
                    .font(.system(size: 10, weight: .black))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
                }
                
                Spacer()
                
                // Title
                Text(event.title)
                    .font(.system(size: 34, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
                    .shadow(color: .black.opacity(0.5), radius: 2, x: 0, y: 1)
                
                // Meta
                HStack(spacing: 12) {
                    HStack(spacing: 6) {
                        Image(systemName: "calendar")
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(.thriveOrange)
                        Text(event.date)
                    }
                    
                    Circle().fill(.white.opacity(0.3)).frame(width: 4, height: 4)
                    
                    HStack(spacing: 6) {
                        Image(systemName: "mappin.circle.fill")
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(.blue)
                        Text(event.location)
                            .lineLimit(1)
                    }
                }
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white.opacity(0.95))
            }
            .padding(24)
        }
        .frame(width: cardWidth, height: cardHeight)
        .background(Color(uiColor: .systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 36))
    }
    
//
//
//
//
//
//
//
//
//
//
    // MARK: - Card Back (Clean White Bento)
    // Concept: Replicating the "White Card" aesthetic from EventDetailView.
    // Key Elements: White Background, Heavy Shadow, Pill Headers.
    
    private var cardBack: some View {
        ZStack {
            Color(uiColor: .systemGroupedBackground) // Gray canvas for white cards to pop
            
            VStack(spacing: 0) {
                // MARK: - 1. Compact Hero (Top)
                ZStack(alignment: .bottomLeading) {
                    GeometryReader { geo in
                        CachedAsyncImage(url: URL(string: event.imageName)) { image in
                            image.resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: geo.size.width, height: geo.size.height)
                                .clipped()
                        } placeholder: {
                            Color.gray.opacity(0.3)
                        }
                    }
                    
                    // Gradient
                    LinearGradient(
                        colors: [.black.opacity(0.7), .transparent],
                        startPoint: .bottom,
                        endPoint: .top
                    )
                    
                    // Title Overlay
                    VStack(alignment: .leading, spacing: 4) {
                        Text(event.category.uppercased())
                            .font(.system(size: 10, weight: .black))
                            .foregroundStyle(.thriveOrange)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.white)
                            .clipShape(Capsule())
                        
                        Text(event.title)
                            .font(.system(size: 24, weight: .black))
                            .foregroundStyle(.white)
                            .lineLimit(2)
                            .shadow(color: .black.opacity(0.3), radius: 5, x: 0, y: 2)
                    }
                    .padding(20)
                }
                .frame(height: 200)
                
                // MARK: - 2. Scrollable White Cards
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        
                        // 1. Date & Time (New Style)
                        EventScheduleRow(date: event.date, time: event.time)
                        
                        // 2. Organizer Card
                        VStack(alignment: .leading, spacing: 16) {
                            headerPill(text: "ORGANIZER")
                            
                            HStack(spacing: 16) {
                                // Host Icon / Photo
                                if let photoURL = organizerPhotoURL, let url = URL(string: photoURL) {
                                    CachedAsyncImage(url: url) { image in
                                        image.resizable()
                                            .scaledToFill()
                                            .frame(width: 40, height: 40)
                                            .clipShape(Circle())
                                            .overlay(Circle().stroke(Color.purple.opacity(0.3), lineWidth: 1))
                                    } placeholder: {
                                        iconBlock(icon: "person.fill", color: .purple)
                                    }
                                } else {
                                    iconBlock(icon: "person.fill", color: .purple)
                                }
                                
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(event.organizerName)
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundStyle(.primary)
                                    Text("Event Organizer")
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                            }
                        }
                        .padding(20)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 24))
                        .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 5)
                        
// Card 2: Location
                        VStack(alignment: .leading, spacing: 16) {
                            headerPill(text: "LOCATION")
                            
                            HStack(spacing: 16) {
                                iconBlock(icon: "mappin.and.ellipse", color: .blue)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(event.location)
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundStyle(.primary)
                                        .lineLimit(2)
                                    
                                    if !event.locationDetails.isEmpty {
                                        Text(event.locationDetails)
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundStyle(.secondary)
                                            .lineLimit(1)
                                    }
                                }
                                Spacer()
                            }
                            
                            // Open in Maps Button
                            if let lat = event.latitude, let lon = event.longitude {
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
                                Text("Map unavailable")
                                    .font(.system(size: 12))
                                    .foregroundStyle(.secondary)
                                    .padding(.vertical, 8)
                            }
                        }
                        .padding(20)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 24))
                        .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 5)
                        
                        // Card 3: About
                        if let description = event.description {
                            VStack(alignment: .leading, spacing: 16) {
                                headerPill(text: "ABOUT")
                                
                                Text(description)
                                    .font(.system(size: 15))
                                    .foregroundStyle(.primary.opacity(0.8))
                                    .lineSpacing(4)
                            }
                            .padding(20)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 24))
                            .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 5)
                        }
                        
                        Spacer(minLength: 40)
                    }
                    .padding(20)
                }
                
                }
                
                
                // Spacer for floating button
                Spacer().frame(height: 80)
            }
        .overlay(alignment: .bottom) {
             Button {
                 flipCard()
             } label: {
                 HStack(spacing: 8) {
                     Image(systemName: "arrow.uturn.backward")
                         .font(.system(size: 14, weight: .bold))
                     Text("Back to Cover")
                         .font(.system(size: 14, weight: .bold))
                 }
                 .foregroundStyle(.white)
                 .padding(.horizontal, 24)
                 .padding(.vertical, 16)
                 .background(Color.black)
                 .clipShape(Capsule())
                 .shadow(color: .black.opacity(0.3), radius: 10, x: 0, y: 5)
             }
             .padding(.bottom, 24)
        }
        .frame(width: cardWidth, height: cardHeight)
        .background(Color(uiColor: .systemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 36))
    }
    
    // MARK: - Components
    
    private func headerPill(text: String) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .heavy))
            .tracking(1)
            .foregroundStyle(Color.black)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.black.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 6))
    }
    
    private func iconBlock(icon: String, color: Color) -> some View {
        Image(systemName: icon)
            .font(.system(size: 16))
            .foregroundStyle(color)
            .frame(width: 36, height: 36)
            .background(color.opacity(0.1))
            .clipShape(Circle())
    }
    
    // Helper: Transparent Color removed from here
    
    private func extractDateFull(from dateString: String) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        if let date = formatter.date(from: dateString) {
            formatter.dateFormat = "MMM d, yyyy"
            return formatter.string(from: date)
        }
        return dateString
    }
    
    // MARK: - Swipe Indicators
    
    private var swipeIndicators: some View {
        ZStack {
            // LIKE (Right Swipe)
            if offset.width > 0 {
                DynamicFillingArrow(
                    progress: min(offset.width / swipeThreshold, 1.0),
                    color: .thriveOrange,
                    icon: "arrow.turn.up.right",
                    text: "Bookmarking"
                )
                .rotationEffect(.degrees(-10))
                .padding(.leading, 60)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            
            // NOPE (Left Swipe)
            if offset.width < 0 {
                DynamicFillingArrow(
                    progress: min(abs(offset.width) / swipeThreshold, 1.0),
                    color: .red,
                    icon: "arrow.turn.up.left",
                    text: "Passing"
                )
                .rotationEffect(.degrees(10))
                .padding(.trailing, 60)
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
        .animation(.interactiveSpring(), value: offset)
        .frame(maxHeight: .infinity) // Vertically center
    }
    
    // MARK: - Helper Views
    
    private var gradientPlaceholder: some View {
        Rectangle()
            .fill(LinearGradient(
                gradient: Gradient(colors: [.thriveOrange, .pink]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ))
            .overlay(
                Image(systemName: "music.note")
                    .font(.largeTitle)
                    .foregroundStyle(.white)
            )
    }
    
    // MARK: - Functions
    
    private func flipCard() {
        withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
            rotationAngle += 180
            isFlipped.toggle()
        }
    }
    
    private func handleSwipeEnd(gesture: DragGesture.Value) {
        let horizontalSwipe = abs(gesture.translation.width) > swipeThreshold
        
        if horizontalSwipe {
            if gesture.translation.width > 0 {
                // Swipe Right - Bookmark
                withAnimation(.spring()) {
                    offset = CGSize(width: 1000, height: gesture.translation.height)
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    onSwipeRight()
                }
            } else {
                // Swipe Left - Skip
                withAnimation(.spring()) {
                    offset = CGSize(width: -1000, height: gesture.translation.height)
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    onSwipeLeft()
                }
            }
        } else {
            // Return to center
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) {
                offset = .zero
                rotation = 0
            }
        }
    }
    
    // MARK: - Map Helper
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
}

struct DynamicFillingArrow: View {
    let progress: CGFloat
    let color: Color
    let icon: String
    let text: String
    
    var body: some View {
        VStack(spacing: 8) {
            // The Arrow
            ZStack(alignment: .bottom) {
                // 1. Background Outline (Empty State)
                Image(systemName: icon)
                    .font(.system(size: 80, weight: .black))
                    .foregroundStyle(.white.opacity(0.3))
                
                // 2. Filled Foreground (Fills up)
                Image(systemName: icon)
                    .font(.system(size: 80, weight: .black))
                    .foregroundStyle(color)
                    .mask(
                        GeometryReader { geo in
                            Rectangle()
                                .frame(height: geo.size.height * progress)
                                .frame(maxHeight: .infinity, alignment: .bottom)
                        }
                    )
            }
            // Hand-drawn/Fluid feel adjustment
            .scaleEffect(0.8 + (progress * 0.2)) // Pulse
            
            // Subtle Text
            Text(text.uppercased())
                .font(.system(size: 18, weight: .heavy, design: .rounded))
                .tracking(1)
                .foregroundStyle(.white)
                // Text Outline / Shadow for visibility without a box
                .shadow(color: .black.opacity(0.8), radius: 2, x: 0, y: 1)
                .shadow(color: .black.opacity(0.5), radius: 10, x: 0, y: 4)
        }
        .padding(20)
        .background(
            Circle()
                .fill(.black.opacity(0.2))
                .blur(radius: 20)
        )
    }
}



