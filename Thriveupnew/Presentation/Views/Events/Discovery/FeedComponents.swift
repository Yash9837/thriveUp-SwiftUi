//
//  FeedComponents.swift
//  ThriveUp
//
//  Feed-style components for immersive event discovery
//

import SwiftUI

// MARK: - Feed Event Card with Dynamic Sizing

enum CardStyle {
    case square // Workshop/Meetup
    case verticalRect // Concert/Festival
    case horizontal // Community Event
}

struct FeedEventCard: View {
    let event: EventModel
    let cardStyle: CardStyle
    let isInterested: Bool
    let onTap: () -> Void
    let onInterest: () -> Void
    let onShare: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            ZStack(alignment: .bottomLeading) {
                // Event Image with Dynamic Size
                eventImage
                
                // Dark Gradient Overlay
                LinearGradient(
                    colors: [.clear, .black.opacity(0.7)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                
                // FOMO Overlays (Top)
                VStack {
                    HStack {
                        fomoOverlays
                        Spacer()
                        quickActions
                    }
                    .padding(12)
                    Spacer()
                }
                
                // Event Info (Bottom)
                eventInfo
                    .padding(12)
            }
            .cornerRadius(16)
            .shadow(color: .black.opacity(0.15), radius: 8, x: 0, y: 4)
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    // MARK: - Event Image
    
    private var eventImage: some View {
        AsyncImage(url: URL(string: event.imageName)) { phase in
            switch phase {
            case .success(let image):
                image
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: cardWidth, height: cardHeight)
                    .clipped()
            case .failure, .empty:
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [.brandPrimary.opacity(0.6), .brandSecondary.opacity(0.6)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: cardWidth, height: cardHeight)
                    .overlay(
                        Image(systemName: categoryIcon)
                            .font(.system(size: 60))
                            .foregroundColor(.white.opacity(0.5))
                    )
            @unknown default:
                EmptyView()
            }
        }
    }
    
    // MARK: - FOMO Overlays
    
    @ViewBuilder
    private var fomoOverlays: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Selling Fast
            if event.attendanceCount > 50 {
                OverlayPill(icon: "🔥", text: "Selling Fast", color: .orange)
            }
            
            // Friends Going (Mock data for now)
            if event.attendanceCount > 10 {
                OverlayPill(icon: "👥", text: "\(min(event.attendanceCount / 10, 20)) Friends Going", color: .blue)
            }
            
            // Last Few Tickets
            if event.attendanceCount > 80 {
                OverlayPill(icon: "🎫", text: "Last Few Tickets", color: .red)
            }
            
            // Distance (Mock - would calculate from user location)
            OverlayPill(icon: "📍", text: "5 km away", color: .green)
        }
    }
    
    // MARK: - Quick Actions
    
    private var quickActions: some View {
        VStack(spacing: 8) {
            // Interest Button
            Button(action: onInterest) {
                Image(systemName: isInterested ? "heart.fill" : "heart")
                    .font(.title3)
                    .foregroundColor(isInterested ? .red : .white)
                    .frame(width: 40, height: 40)
                    .background(.ultraThinMaterial)
                    .clipShape(Circle())
            }
            
            // Share Button
            Button(action: onShare) {
                Image(systemName: "square.and.arrow.up")
                    .font(.title3)
                    .foregroundColor(.white)
                    .frame(width: 40, height: 40)
                    .background(.ultraThinMaterial)
                    .clipShape(Circle())
            }
        }
    }
    
    // MARK: - Event Info
    
    private var eventInfo: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Category Badge
            Text(event.category)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Color.brandPrimary)
                .cornerRadius(12)
            
            // Title
            Text(event.title)
                .font(cardStyle == .verticalRect ? .title3 : .headline)
                .fontWeight(.bold)
                .foregroundColor(.white)
                .lineLimit(2)
            
            // Date & Location
            HStack(spacing: 12) {
                Label(event.date, systemImage: "calendar")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.9))
                    .lineLimit(1)
                
                Label(event.location, systemImage: "mappin.circle.fill")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.9))
                    .lineLimit(1)
            }
        }
    }
    
    // MARK: - Card Dimensions
    
    private var cardWidth: CGFloat {
        let screenWidth = UIScreen.main.bounds.width
        let padding: CGFloat = 32 // Left + Right padding
        
        switch cardStyle {
        case .square:
            return (screenWidth - padding - 8) / 2 // Two columns
        case .verticalRect:
            return screenWidth - padding
        case .horizontal:
            return screenWidth - padding
        }
    }
    
    private var cardHeight: CGFloat {
        switch cardStyle {
        case .square:
            return cardWidth * 1.2 // Slightly taller square
        case .verticalRect:
            return 480 // Tall for festivals
        case .horizontal:
            return 220 // Short & wide
        }
    }
    
    private var categoryIcon: String {
        switch event.category.lowercased() {
        case "technology", "tech":
            return "laptopcomputer"
        case "music", "concert":
            return "music.note"
        case "sports":
            return "figure.run"
        case "art", "arts":
            return "paintpalette"
        case "food":
            return "fork.knife"
        case "business", "networking":
            return "briefcase"
        default:
            return "star"
        }
    }
}

// MARK: - Overlay Pill

struct OverlayPill: View {
    let icon: String
    let text: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 4) {
            Text(icon)
                .font(.caption2)
            Text(text)
                .font(.caption2)
                .fontWeight(.semibold)
        }
        .foregroundColor(.white)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(color.opacity(0.9))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.2), radius: 3, x: 0, y: 2)
    }
}

// MARK: - Category Filter Chip

struct CategoryFilterChip: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.caption)
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
            }
            .foregroundColor(isSelected ? .white : .primary)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(isSelected ? Color.brandPrimary : Color(.systemGray6))
            .cornerRadius(20)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Advanced Filters View

enum EventDateFilter: String, CaseIterable {
    case all = "All"
    case today = "Today"
    case thisWeek = "This Week"
    case thisMonth = "This Month"
}

struct AdvancedFiltersView: View {
    @Environment(\.dismiss) var dismiss
    @Binding var selectedCategories: Set<String>
    @Binding var selectedDate: EventDateFilter
    @Binding var maxDistance: Double
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // Date Filter
                    VStack(alignment: .leading, spacing: 12) {
                        Text("When")
                            .font(.headline)
                        
                        Picker("Date", selection: $selectedDate) {
                            ForEach(EventDateFilter.allCases, id: \.self) { filter in
                                Text(filter.rawValue).tag(filter)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                    
                    // Distance Filter
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Distance")
                            .font(.headline)
                        
                        HStack {
                            Text("Within \(Int(maxDistance)) km")
                                .foregroundColor(.secondary)
                            Spacer()
                        }
                        
                        Slider(value: $maxDistance, in: 1...100, step: 1)
                    }
                    
                    // Quick Filters
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Quick Filters")
                            .font(.headline)
                        
                        VStack(spacing: 8) {
                            QuickFilterRow(icon: "star.fill", title: "Popular Events", isOn: .constant(false))
                            QuickFilterRow(icon: "bolt.fill", title: "Happening Today", isOn: .constant(false))
                            QuickFilterRow(icon: "gift.fill", title: "Free Events", isOn: .constant(false))
                            QuickFilterRow(icon: "person.2.fill", title: "Friends Going", isOn: .constant(false))
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Filters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Reset") {
                        selectedCategories.removeAll()
                        selectedDate = .all
                        maxDistance = 50
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}

struct QuickFilterRow: View {
    let icon: String
    let title: String
    @Binding var isOn: Bool
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(.brandPrimary)
                .frame(width: 24)
            Text(title)
                .font(.subheadline)
            Spacer()
            Toggle("", isOn: $isOn)
                .labelsHidden()
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

// MARK: - Event List Card (for Search & List Views)

struct EventListCard: View {
    let event: EventModel
    let isBookmarked: Bool
    
    var body: some View {
        HStack(spacing: 12) {
            // Event Image
            AsyncImage(url: URL(string: event.imageName)) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 100, height: 100)
                        .clipped()
                case .failure, .empty:
                    Rectangle()
                        .fill(Color(.systemGray5))
                        .frame(width: 100, height: 100)
                        .overlay(
                            Image(systemName: "photo")
                                .foregroundColor(.secondary)
                        )
                @unknown default:
                    EmptyView()
                }
            }
            .cornerRadius(12)
            
            // Event Info
            VStack(alignment: .leading, spacing: 6) {
                Text(event.title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .lineLimit(2)
                    .foregroundColor(.primary)
                
                HStack(spacing: 4) {
                    Image(systemName: "calendar")
                        .font(.caption2)
                    Text(event.date)
                        .font(.caption)
                }
                .foregroundColor(.secondary)
                
                HStack(spacing: 4) {
                    Image(systemName: "mappin.circle.fill")
                        .font(.caption2)
                    Text(event.location)
                        .font(.caption)
                        .lineLimit(1)
                }
                .foregroundColor(.secondary)
                
                Text(event.category)
                    .font(.caption2)
                    .fontWeight(.medium)
                    .foregroundColor(.brandPrimary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.brandPrimary.opacity(0.1))
                    .cornerRadius(6)
            }
            
            Spacer()
            
            if isBookmarked {
                Image(systemName: "bookmark.fill")
                    .foregroundColor(.brandPrimary)
            }
        }
        .padding(12)
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
}
