//
//  EventCardView.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import SwiftUI

struct EventCardView: View {
    
    let event: EventModel
    let onLike: () -> Void
    let onSkip: () -> Void
    let onBookmark: () -> Void
    let isBookmarked: Bool
    
    @State private var offset: CGSize = .zero
    @State private var rotation: Double = 0
    
    private let swipeThreshold: CGFloat = 100
    
    var body: some View {
        ZStack {
            // Background Image - use imageName for local assets
            placeholderImage
            
            // Gradient Overlay
            LinearGradient(
                gradient: Gradient(colors: [.clear, .black.opacity(0.8)]),
                startPoint: .center,
                endPoint: .bottom
            )
            
            // Content
            VStack(alignment: .leading, spacing: 0) {
                Spacer()
                
                // Bookmark Button
                HStack {
                    Spacer()
                    
                    Button(action: onBookmark) {
                        Image(systemName: isBookmarked ? "bookmark.fill" : "bookmark")
                            .font(.title2)
                            .foregroundColor(.white)
                            .padding()
                            .background(Circle().fill(Color.black.opacity(0.3)))
                    }
                    .padding(.trailing, 20)
                }
                .padding(.bottom, -40)
                
                // Event Info
                VStack(alignment: .leading, spacing: 12) {
                    // Category Badge
                    Text(event.category)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.brandPrimary)
                        .foregroundColor(.white)
                        .cornerRadius(20)
                    
                    // Event Title
                    Text(event.title)
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                        .lineLimit(2)
                    
                    // Location
                    HStack(spacing: 6) {
                        Image(systemName: "location.fill")
                            .font(.caption)
                        Text(event.location)
                            .font(.subheadline)
                    }
                    .foregroundColor(.white.opacity(0.9))
                    
                    // Date and Time
                    HStack(spacing: 6) {
                        Image(systemName: "calendar")
                            .font(.caption)
                        Text("\(event.date) at \(event.time)")
                            .font(.subheadline)
                    }
                    .foregroundColor(.white.opacity(0.9))
                    
                    // Organizer
                    HStack(spacing: 6) {
                        Image(systemName: "person.fill")
                            .font(.caption)
                        Text(event.organizerName)
                            .font(.subheadline)
                    }
                    .foregroundColor(.white.opacity(0.9))
                    
                    // Tags
                    if !event.tags.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(event.tags.prefix(3), id: \.self) { tag in
                                    Text("#\(tag)")
                                        .font(.caption2)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(Color.white.opacity(0.2))
                                        .foregroundColor(.white)
                                        .cornerRadius(12)
                                }
                            }
                        }
                    }
                }
                .padding(24)
                .background(
                    LinearGradient(
                        gradient: Gradient(colors: [.clear, .black.opacity(0.6)]),
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            }
            
            // Swipe Indicators
            if abs(offset.width) > 50 {
                VStack {
                    HStack {
                        if offset.width < 0 {
                            Spacer()
                            SwipeIndicator(icon: "xmark", color: .red, rotation: 15)
                                .padding(.trailing, 30)
                        } else {
                            SwipeIndicator(icon: "heart.fill", color: .green, rotation: -15)
                                .padding(.leading, 30)
                            Spacer()
                        }
                    }
                    .padding(.top, 50)
                    Spacer()
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGray6))
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.2), radius: 10, x: 0, y: 5)
        .offset(offset)
        .rotationEffect(.degrees(rotation))
        .gesture(
            DragGesture()
                .onChanged { gesture in
                    offset = gesture.translation
                    rotation = Double(gesture.translation.width / 20)
                }
                .onEnded { gesture in
                    if abs(gesture.translation.width) > swipeThreshold {
                        // Swipe completed
                        if gesture.translation.width > 0 {
                            // Swipe right - Like
                            withAnimation(.spring()) {
                                offset = CGSize(width: 500, height: 0)
                            }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                onLike()
                                resetPosition()
                            }
                        } else {
                            // Swipe left - Skip
                            withAnimation(.spring()) {
                                offset = CGSize(width: -500, height: 0)
                            }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                onSkip()
                                resetPosition()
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
        )
    }
    
    private var placeholderImage: some View {
        Rectangle()
            .fill(LinearGradient(
                gradient: Gradient(colors: [.brandPrimary, .brandSecondary]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ))
            .overlay(
                Image(systemName: "calendar.badge.checkmark")
                    .font(.system(size: 80))
                    .foregroundColor(.white.opacity(0.3))
            )
    }
    
    private func resetPosition() {
        offset = .zero
        rotation = 0
    }
}

// MARK: - Swipe Indicator

struct SwipeIndicator: View {
    let icon: String
    let color: Color
    let rotation: Double
    
    var body: some View {
        Image(systemName: icon)
            .font(.system(size: 60, weight: .bold))
            .foregroundColor(color)
            .padding()
            .background(Circle().fill(Color.white))
            .shadow(color: color.opacity(0.5), radius: 10)
            .rotationEffect(.degrees(rotation))
    }
}

#Preview {
    EventCardView(
        event: EventModel(
            eventId: "1",
            title: "SwiftUI Workshop",
            category: "Technology",
            attendanceCount: 45,
            organizerName: "John Doe",
            date: "2025-12-20",
            time: "2:00 PM",
            location: "San Francisco, CA",
            locationDetails: "Tech Hub, Room 305",
            imageName: "placeholder",
            speakers: [],
            userId: "user1",
            description: "Learn SwiftUI from scratch",
            tags: ["SwiftUI", "iOS", "Development"]
        ),
        onLike: {},
        onSkip: {},
        onBookmark: {},
        isBookmarked: false
    )
    .frame(height: 600)
    .padding()
}
