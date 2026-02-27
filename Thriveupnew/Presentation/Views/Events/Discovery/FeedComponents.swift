//
//  FeedComponents.swift
//  ThriveUp
//
//  Feed-style components for immersive event discovery
//

import SwiftUI
import Combine // Required for Timer.autoconnect()
import UIKit // Required for UIRectCorner

// MARK: - Bento Event Card (Immersive)

// MARK: - District Size Enum
// Defines standard sizes for the District Layout

enum DistrictSize {
    case standard   // 1x1 (Square-ish)
    case wide       // 2x1 (Horizontal)
    case tall       // 1x2 (Vertical)
    case hero       // 2x2 (Large Square)
    
    // District Standard Aspect Ratios
    var aspectRatio: CGFloat {
        switch self {
        case .standard: return 1.25 // Standard Portrait (approx 4:5)
        case .tall: return 1.6   // Tall Portrait (approx 9:16)
        case .wide: return 0.6   // Wide (for horizontal strips)
        case .hero: return 1.1   // Hero Square-ish
        }
    }
    
    // Deprecated: No longer use fixed sizes
    var size: CGSize {
        return .zero 
    }
}

// MARK: - Bento Event Card (District Immersive)

struct BentoEventCard: View {
    let event: EventModel
    var size: DistrictSize = .standard
    var width: CGFloat? = 170 // Default fallback
    let isBookmarked: Bool
    var showQuirk: Bool = false
    
    var body: some View {
        // Dynamic Height based on Width & Aspect Ratio
        let cardHeight = (width ?? 170) * size.aspectRatio
        
        ZStack(alignment: .bottomLeading) {
            // 1. Immersive Background Image
            CachedAsyncImage(url: URL(string: event.imageName)) { image in
                image
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: width, height: cardHeight)
                    .clipped()
            } placeholder: {
                Rectangle()
                    .fill(Color(.systemGray5))
                    .overlay(
                        Image(systemName: "photo")
                            .font(.largeTitle)
                            .foregroundStyle(.secondary)
                    )
            }
            .frame(width: width, height: cardHeight)
            .background(Color(.systemGray6))
            
            // 2. Premium Gradient Overlay (Subtle but ensuring legibility)
            LinearGradient(
                colors: [.black.opacity(0.8), .black.opacity(0.4), .clear],
                startPoint: .bottom,
                endPoint: .center
            )
            .frame(height: cardHeight * 0.6) // Cover bottom 60%
            
            // 3. Content Overlay (Bottom)
            VStack(alignment: .leading, spacing: 0) { // Zero spacing, manually padded
                Spacer() // Push content to bottom
                
                // Category Capsule
                Text(event.category.uppercased())
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1)
                    .foregroundStyle(.white.opacity(0.95))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
                    .padding(.bottom, 8)
                
                // Title
                Text(event.title)
                    .font(.system(size: size == .hero ? 28 : (size == .wide ? 22 : 18), weight: .black))
                    .foregroundStyle(.white)
                    .lineLimit(size == .tall ? 3 : 2) // Allow more lines for tall
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true) // Grow vertically
                    .shadow(color: .black.opacity(0.4), radius: 2, x: 0, y: 1)
                    .padding(.bottom, 6)
                
                // Date & Location
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Image(systemName: "calendar")
                            .font(.system(size: 12, weight: .bold))
                        Text(event.date)
                            .font(.system(size: 12, weight: .semibold))
                    }
                    
                    if size != .standard {
                        HStack(spacing: 6) {
                            Image(systemName: "mappin.and.ellipse")
                                .font(.system(size: 12, weight: .bold))
                            Text(event.location)
                                .font(.system(size: 12, weight: .medium))
                                .lineLimit(1)
                        }
                        .padding(.top, 2)
                    }
                }
                .foregroundStyle(.white.opacity(0.9))
                .shadow(color: .black.opacity(0.4), radius: 2, x: 0, y: 1)
            }
            .padding(16)
            .frame(width: width, height: cardHeight, alignment: .bottomLeading) // Ensure it fills the card frame
            
            // 4. Bookmark Action (Hidden as requested)
            // Removed overlay to clean up UI
        }
        .frame(width: width, height: cardHeight)
        .clipShape(RoundedRectangle(cornerRadius: 32)) // ProfileView uses 32
    }
}

// MARK: - Bento Category Filter (Top Scroll)

struct BentoCategoryFilter: View {
    let categories: [String]
    @Binding var selectedCategory: String?
    
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                // "All" / Clear Option
                Button {
                    withAnimation { selectedCategory = nil }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "square.grid.2x2.fill")
                            .font(.caption)
                        Text("All")
                            .font(.system(size: 14, weight: .bold))
                    }
                    .foregroundStyle(selectedCategory == nil ? .white : .primary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(selectedCategory == nil ? Color.thriveOrange : Color.white)
                    .clipShape(Capsule())
                    // Lively Glow for Selected
                    .shadow(color: selectedCategory == nil ? Color.thriveOrange.opacity(0.4) : Color.black.opacity(0.05), radius: selectedCategory == nil ? 8 : 5, x: 0, y: selectedCategory == nil ? 4 : 2)
                }
                .buttonStyle(ScaleButtonStyle())
                
                ForEach(categories, id: \.self) { category in
                    Button {
                        withAnimation {
                            if selectedCategory == category {
                                selectedCategory = nil
                            } else {
                                selectedCategory = category
                            }
                        }
                    } label: {
                        Text(category)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(selectedCategory == category ? .white : .secondary)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(selectedCategory == category ? Color.thriveOrange : Color.white)
                            .clipShape(Capsule())
                            // Lively Glow for Selected
                            .shadow(color: selectedCategory == category ? Color.thriveOrange.opacity(0.4) : Color.black.opacity(0.05), radius: selectedCategory == category ? 8 : 5, x: 0, y: selectedCategory == category ? 4 : 2)
                    }
                    .buttonStyle(ScaleButtonStyle())
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 15) // More vertical padding for shadows
        }
    }
}
// MARK: - District Spotlight Card (Trending/Hero)
// Premium Immersive image with ambient glow and glassmorphic footer
// MARK: - Discovery Feature Card (Trending / Hero)
// Style: ProfileView Avatar Card (Full bleed, heavy rounded corners, soft shadow)
// MARK: - Discovery Feature Card (Trending / Hero)
// Style: "Digital Scrapbook" - Sticker Badge, Parallax feel, Lively
// MARK: - Scale Button Style
struct ScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

// MARK: - Discovery FeatureCard (Trending / Hero)
// Style: Professional & Lively (Clean layout, vivid accents, interactive spring)
struct DiscoveryFeatureCard: View {
    let event: EventModel
    let width: CGFloat
    let isBookmarked: Bool
    
    var body: some View {
        let isCompact = width < 200
        let cardHeight = width * 1.5

        ZStack(alignment: .bottomLeading) {
            CachedAsyncImage(url: URL(string: event.imageName)) { image in
                image
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: width, height: cardHeight)
                    .clipped()
            } placeholder: {
                Rectangle()
                    .fill(Color(.systemGray5))
            }
            .frame(width: width, height: cardHeight)
            
            LinearGradient(
                colors: [.clear, .black.opacity(0.9)],
                startPoint: .center,
                endPoint: .bottom
            )
            
            VStack(alignment: .leading, spacing: isCompact ? 4 : 6) {
                Text(event.category.uppercased())
                    .font(.system(size: isCompact ? 9 : 10, weight: .bold))
                    .tracking(1)
                    .foregroundStyle(.white.opacity(0.75))
                
                Text(event.title)
                    .font(.system(size: isCompact ? 16 : 22, weight: .black))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                
                Text("\(event.date)  •  \(event.location)")
                    .font(.system(size: isCompact ? 10 : 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.78))
                    .lineLimit(1)
            }
            .padding(isCompact ? 12 : 18)
        }
        .frame(width: width, height: cardHeight)
        .clipShape(RoundedRectangle(cornerRadius: isCompact ? 10 : 14))
        .overlay(
            RoundedRectangle(cornerRadius: isCompact ? 10 : 14)
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        )
    }
}

// MARK: - Discovery Grid Card (Standard)
// Style: "Bento" Professional (Clean White, Standardized)
struct DiscoveryGridCard: View {
    let event: EventModel
    let width: CGFloat
    let isBookmarked: Bool
    
    var body: some View {
        ZStack(alignment: .bottomLeading) {
            CachedAsyncImage(url: URL(string: event.imageName)) { image in
                image
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: width, height: width * 1.5)
                    .clipped()
            } placeholder: {
                Rectangle()
                    .fill(Color(.systemGray6))
                    .frame(width: width, height: width * 1.5)
            }
            .frame(width: width, height: width * 1.5)
            
            LinearGradient(
                colors: [.clear, .black.opacity(0.86)],
                startPoint: .center,
                endPoint: .bottom
            )
            
            VStack(alignment: .leading, spacing: 4) {
                Text(event.title)
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                
                Text(event.date)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.74))
            }
            .padding(10)
            .frame(width: width, alignment: .leading)
        }
        .frame(width: width, height: width * 1.5)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
        )
    }
}

// Helper for custom corners if needed, or just use clipShape with standard RoundedRectangle
struct CustomCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners
    
    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(roundedRect: rect, byRoundingCorners: corners, cornerRadii: CGSize(width: radius, height: radius))
        return Path(path.cgPath)
    }
}

extension Color {
    static let transparent = Color.clear
}
// MARK: - Event Schedule Row (Shared Stylized Component)
struct EventScheduleRow: View {
    let date: String // Expected format: "2025-12-18"
    let time: String // Expected format: "10:00 AM"
    
    var body: some View {
        HStack(spacing: 12) {
            // DATE CARD
            VStack(spacing: 2) { // Tighter spacing, controlled by frames
                // Row 1: Month
                Text(extractMonth(from: date))
                    .font(.system(size: 14, weight: .black)) // Heavy weight to match
                    .foregroundStyle(.red)
                    .textCase(.uppercase)
                    .frame(height: 24)
                
                // Row 2: Day Number
                Text(extractDay(from: date))
                    .font(.system(size: 34, weight: .black))
                    .foregroundStyle(.black)
                    .frame(height: 40)
                
                // Row 3: Weekday
                Text(extractWeekday(from: date))
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
            }
            .frame(height: 100)
            .frame(maxWidth: .infinity)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .shadow(color: Color.black.opacity(0.06), radius: 6, x: 0, y: 3)
            
            // TIME CARD
            VStack(spacing: 2) {
                // Row 1: Icon (Visual weight matched to Month Text)
                Image(systemName: "clock.fill")
                    .font(.system(size: 18, weight: .bold)) // Larger Icon
                    .foregroundStyle(.thriveOrange)
                    .frame(height: 24)
                
                // Row 2: Time Text
                Text(time)
                    .font(.system(size: 20, weight: .black)) // Matched weight
                    .foregroundStyle(.black)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .frame(height: 40) // Matched height
                
                // Row 3: Label
                Text("Start Time")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
            }
            .frame(height: 100)
            .frame(maxWidth: .infinity)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .shadow(color: Color.black.opacity(0.06), radius: 6, x: 0, y: 3)
        }
    }
    
    // Parsers
    private func extractDay(from dateString: String) -> String {
        let formatter = DateFormatter()
        let formats = ["yyyy-MM-dd", "d MMM yyyy", "dd MMM yyyy"]
        
        for format in formats {
            formatter.dateFormat = format
            if let date = formatter.date(from: dateString) {
                formatter.dateFormat = "d"
                return formatter.string(from: date)
            }
        }
        return dateString.prefix(2).description
    }
    
    private func extractMonth(from dateString: String) -> String {
        let formatter = DateFormatter()
        let formats = ["yyyy-MM-dd", "d MMM yyyy", "dd MMM yyyy"]
        
        for format in formats {
            formatter.dateFormat = format
            if let date = formatter.date(from: dateString) {
                formatter.dateFormat = "MMM"
                return formatter.string(from: date)
            }
        }
        return "DATE"
    }
    
    private func extractWeekday(from dateString: String) -> String {
        let formatter = DateFormatter()
        let formats = ["yyyy-MM-dd", "d MMM yyyy", "dd MMM yyyy"]
        
        for format in formats {
            formatter.dateFormat = format
            if let date = formatter.date(from: dateString) {
                formatter.dateFormat = "EEE" // Shortened for space (Mon, Tue)
                return formatter.string(from: date)
            }
        }
        return "Day"
    }
}

// MARK: - Premium Apple-Style Loading Pill
struct QuirkyLoadingView: View {
    var body: some View {
        VStack {
            Spacer()
            
            HStack(spacing: 12) {
                ProgressView()
                    .tint(.white)
                    .scaleEffect(0.9)
                
                Text("Loading...")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(.black)
            .clipShape(Capsule())
            .shadow(color: .black.opacity(0.15), radius: 20, x: 0, y: 10)
            .padding(.bottom, 60) // Positioning at bottom of screen usually looks best for pills, or center if parent dictates
            
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.clear) // Transparent background to overlay content
    }
}
