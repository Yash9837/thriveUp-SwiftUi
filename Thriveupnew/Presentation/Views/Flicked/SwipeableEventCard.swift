//
//  SwipeableEventCard.swift
//  ThriveUp
//
//  Created on 12/18/25.
//

import SwiftUI

struct SwipeableEventCard: View {
    let event: EventModel
    let onSwipeRight: () -> Void  // Bookmark
    let onSwipeLeft: () -> Void   // Skip
    let onTap: () -> Void         // Show details in sheet
    
    @State private var offset: CGSize = .zero
    @State private var rotation: Double = 0
    @State private var isFlipped = false
    @State private var rotationAngle: Double = 0
    
    private let swipeThreshold: CGFloat = 120
    private let cardWidth = UIScreen.main.bounds.width - 40
    private let cardHeight = UIScreen.main.bounds.height * 0.65
    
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
                    rotation = Double(gesture.translation.width / 15)
                }
                .onEnded { gesture in
                    handleSwipeEnd(gesture: gesture)
                }
        )
        .onTapGesture {
            flipCard()
        }
    }
    
    // MARK: - Card Front (Image)
    
    private var cardFront: some View {
        ZStack {
            // Background Image
            AsyncImage(url: URL(string: event.imageName)) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: cardWidth, height: cardHeight)
                        .clipped()
                case .failure, .empty:
                    gradientPlaceholder
                @unknown default:
                    gradientPlaceholder
                }
            }
            
            // Gradient Overlay
            LinearGradient(
                gradient: Gradient(colors: [.clear, .clear, .black.opacity(0.9)]),
                startPoint: .top,
                endPoint: .bottom
            )
            
            // Swipe Indicators
            swipeIndicators
            
            // Content Overlay
            VStack(alignment: .leading, spacing: 0) {
                Spacer()
                
                // Event Info
                VStack(alignment: .leading, spacing: 12) {
                    // Category Badge
                    Text(event.category)
                        .font(.caption)
                        .fontWeight(.bold)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(Color.brandPrimary)
                        .foregroundColor(.white)
                        .cornerRadius(20)
                    
                    // Title
                    Text(event.title)
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                    
                    // Location
                    HStack(spacing: 6) {
                        Image(systemName: "location.fill")
                            .font(.subheadline)
                        Text(event.location)
                            .font(.subheadline)
                            .lineLimit(1)
                    }
                    .foregroundColor(.white.opacity(0.95))
                    
                    // Date & Time
                    HStack(spacing: 6) {
                        Image(systemName: "calendar")
                            .font(.subheadline)
                        Text("\(event.date) • \(event.time)")
                            .font(.subheadline)
                    }
                    .foregroundColor(.white.opacity(0.95))
                    
                    // Tap to flip hint
                    HStack {
                        Spacer()
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.caption2)
                            Text("Tap to see details")
                                .font(.caption2)
                        }
                        .foregroundColor(.white.opacity(0.7))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.white.opacity(0.15))
                        .cornerRadius(12)
                    }
                }
                .padding(24)
            }
        }
        .background(Color(.systemGray6))
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.3), radius: 15, x: 0, y: 8)
    }
    
    // MARK: - Card Back (Details)
    
    private var cardBack: some View {
        ZStack {
            // Background
            LinearGradient(
                gradient: Gradient(colors: [Color.brandPrimary.opacity(0.1), Color.brandSecondary.opacity(0.1)]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Header
                    VStack(alignment: .leading, spacing: 8) {
                        Text(event.category)
                            .font(.caption)
                            .fontWeight(.bold)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.brandPrimary)
                            .foregroundColor(.white)
                            .cornerRadius(15)
                        
                        Text(event.title)
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundColor(.primary)
                    }
                    
                    // Event Details
                    VStack(alignment: .leading, spacing: 14) {
                        SwipeCardDetailRow(icon: "calendar", title: "Date", value: event.date)
                        SwipeCardDetailRow(icon: "clock", title: "Time", value: event.time)
                        SwipeCardDetailRow(icon: "location.fill", title: "Location", value: event.location)
                        SwipeCardDetailRow(icon: "person.fill", title: "Organizer", value: event.organizerName)
                        
                        if !event.tags.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack(spacing: 6) {
                                    Image(systemName: "tag.fill")
                                        .font(.caption)
                                        .foregroundColor(.brandPrimary)
                                    Text("Tags")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                
                                FlowLayout(spacing: 8) {
                                    ForEach(event.tags, id: \.self) { tag in
                                        Text("#\(tag)")
                                            .font(.caption)
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 5)
                                            .background(Color.brandPrimary.opacity(0.1))
                                            .foregroundColor(.brandPrimary)
                                            .cornerRadius(10)
                                    }
                                }
                            }
                        }
                    }
                    
                    // Description
                    if let description = event.description, !description.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("About")
                                .font(.headline)
                                .foregroundColor(.primary)
                            
                            Text(description)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .lineSpacing(4)
                        }
                    }
                    
                    // Tap to flip back
                    HStack {
                        Spacer()
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.caption2)
                            Text("Tap to flip back")
                                .font(.caption2)
                        }
                        .foregroundColor(.brandPrimary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.brandPrimary.opacity(0.1))
                        .cornerRadius(12)
                    }
                }
                .padding(24)
            }
        }
        .background(Color(.systemBackground))
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.3), radius: 15, x: 0, y: 8)
    }
    
    // MARK: - Swipe Indicators
    
    private var swipeIndicators: some View {
        Group {
            if abs(offset.width) > 30 {
                VStack {
                    HStack {
                        if offset.width < 0 {
                            Spacer()
                            SwipeLabel(text: "SKIP", color: .red, rotation: 15)
                                .padding(.trailing, 40)
                        } else {
                            SwipeLabel(text: "SAVE", color: .green, rotation: -15)
                                .padding(.leading, 40)
                            Spacer()
                        }
                    }
                    .padding(.top, 60)
                    Spacer()
                }
                .opacity(min(abs(offset.width) / swipeThreshold, 1.0))
            }
        }
    }
    
    // MARK: - Helper Views
    
    private var gradientPlaceholder: some View {
        Rectangle()
            .fill(LinearGradient(
                gradient: Gradient(colors: [.brandPrimary, .brandSecondary]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ))
            .overlay(
                VStack(spacing: 12) {
                    Image(systemName: "calendar.badge.checkmark")
                        .font(.system(size: 60))
                        .foregroundColor(.white.opacity(0.5))
                    Text(event.category)
                        .font(.headline)
                        .foregroundColor(.white.opacity(0.7))
                }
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
                    offset = CGSize(width: 500, height: gesture.translation.height)
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    onSwipeRight()
                }
            } else {
                // Swipe Left - Skip
                withAnimation(.spring()) {
                    offset = CGSize(width: -500, height: gesture.translation.height)
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    onSwipeLeft()
                }
            }
        } else {
            // Return to center
            withAnimation(.spring()) {
                offset = .zero
                rotation = 0
            }
        }
    }
}

// MARK: - Supporting Views

struct SwipeLabel: View {
    let text: String
    let color: Color
    let rotation: Double
    
    var body: some View {
        Text(text)
            .font(.system(size: 40, weight: .heavy))
            .foregroundColor(color)
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(color, lineWidth: 5)
            )
            .rotationEffect(.degrees(rotation))
    }
}

struct SwipeCardDetailRow: View {
    let icon: String
    let title: String
    let value: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.subheadline)
                .foregroundColor(.brandPrimary)
                .frame(width: 20)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text(value)
                    .font(.subheadline)
                    .foregroundColor(.primary)
            }
            
            Spacer()
        }
    }
}
