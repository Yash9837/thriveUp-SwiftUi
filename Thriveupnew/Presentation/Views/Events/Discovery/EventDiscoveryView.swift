//
//  EventDiscoveryView.swift
//  ThriveUp
//
//  Created on 12/12/25.
//

import SwiftUI

// MARK: - Card Size Enum

enum CardSize {
    case medium     // 200x140 image (default)
    case large      // 280x200 image (featured)
    case extraLarge // 340x240 image (trending - full width scroll)
    
    var imageSize: CGSize {
        switch self {
        case .medium:
            return CGSize(width: 200, height: 140)
        case .large:
            return CGSize(width: 280, height: 200)
        case .extraLarge:
            return CGSize(width: 340, height: 240)
        }
    }
    
    var cardWidth: CGFloat {
        switch self {
        case .medium:
            return 200
        case .large:
            return 280
        case .extraLarge:
            return 340
        }
    }
}

struct EventDiscoveryView: View {
    @StateObject private var viewModel = EventsViewModel()
    @EnvironmentObject var authViewModel: AuthViewModel
    
    @State private var searchText = ""
    @State private var selectedEvent: EventModel?
    @State private var showEventDetail = false
    @State private var showBookmarks = false
    @State private var showNotifications = false
    @State private var showMyTickets = false
    @State private var selectedCategoryForViewAll: String?
    @State private var showCategoryEvents = false
    @State private var showNewEventsPopup = false
    @State private var newEventsToShow: [EventModel] = []
    
    var eventsByCategory: [String: [EventModel]] {
        var grouped: [String: [EventModel]] = [:]
        for category in AppConstants.eventCategories {
            let categoryEvents = viewModel.events.filter { $0.category == category }
            if !categoryEvents.isEmpty {
                grouped[category] = categoryEvents
            }
        }
        return grouped
    }
    
    // Get trending events (most registered/attended)
    var trendingEvents: [EventModel] {
        // Sort by registration count or a trending score
        // For now, return top 5 most recent events across all categories
        return Array(viewModel.events.prefix(5))
    }
    
    // Get 2-3 newest events for popup
    var newestEvents: [EventModel] {
        // Return 2-3 most recent events
        return Array(viewModel.events.prefix(3))
    }
    
    // Determine card size for each category
    func cardSize(for category: String) -> CardSize {
        switch category.lowercased() {
        case "fun and entertainment", "club and societies":
            return .large
        case "tech and innovation", "career connect", "cultural", "hackathons":
            return .medium
        default:
            return .medium
        }
    }
    
    // Ordered categories as requested
    var orderedCategories: [String] {
        let order = [
            "Tech and Innovation",
            "Fun and Entertainment",
            "Career Connect",
            "Cultural",
            "Club and Societies",
            "Hackathons"
        ]
        
        // Filter to only include categories that exist in AppConstants and have events
        return order.filter { category in
            AppConstants.eventCategories.contains { $0.lowercased() == category.lowercased() } &&
            eventsByCategory[category] != nil
        }
    }
    
    var filteredEvents: [EventModel] {
        if searchText.isEmpty {
            return viewModel.events
        }
        return viewModel.events.filter {
            $0.title.localizedCaseInsensitiveContains(searchText) ||
            $0.category.localizedCaseInsensitiveContains(searchText) ||
            $0.location.localizedCaseInsensitiveContains(searchText)
        }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemBackground)
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // User Header
                    userHeader
                    
                    // Search Bar
                    searchBar
                    
                    if viewModel.isLoading {
                        loadingView
                    } else if searchText.isEmpty {
                        // Category Sections with Horizontal Scrolling
                        ScrollView {
                            VStack(spacing: 24) {
                                // Trending Section (Extra Large Cards)
                                if !trendingEvents.isEmpty {
                                    CategorySection(
                                        category: "🔥 Trending Now",
                                        events: trendingEvents,
                                        cardSize: .extraLarge,
                                        onEventTap: { event in
                                            selectedEvent = event
                                            showEventDetail = true
                                        },
                                        onViewAll: {
                                            // Could show all trending events
                                        },
                                        bookmarkedIds: viewModel.bookmarkedEventIds
                                    )
                                }
                                
                                // Regular Category Sections with Dynamic Sizes
                                ForEach(orderedCategories, id: \.self) { category in
                                    if let events = eventsByCategory[category], !events.isEmpty {
                                        CategorySection(
                                            category: category,
                                            events: events,
                                            cardSize: cardSize(for: category),
                                            onEventTap: { event in
                                                selectedEvent = event
                                                showEventDetail = true
                                            },
                                            onViewAll: {
                                                selectedCategoryForViewAll = category
                                                showCategoryEvents = true
                                            },
                                            bookmarkedIds: viewModel.bookmarkedEventIds
                                        )
                                    }
                                }
                            }
                            .padding(.vertical, 16)
                        }
                    } else {
                        // Search Results
                        searchResultsView
                    }
                }
            }
            .navigationTitle("")
            .navigationBarHidden(true)
            .task {
                guard authViewModel.isAuthenticated else { return }
                
                await viewModel.loadEvents()
                
                if let userId = authViewModel.currentUser?.id {
                    await viewModel.loadBookmarks(userId: userId)
                }
                
                // Check if we should show new events popup (only on first app launch)
                checkAndShowNewEventsPopup()
            }
            .refreshable {
                guard authViewModel.isAuthenticated else { return }
                await viewModel.refreshEvents()
            }
            .onDisappear {
                viewModel.stopObserving()
            }
            .sheet(isPresented: $showEventDetail) {
                if let event = selectedEvent {
                    EventDetailView(event: event)
                }
            }
            .sheet(isPresented: $showBookmarks) {
                BookmarkedEventsView()
            }
            .sheet(isPresented: $showNotifications) {
                NotificationsView()
            }
            .sheet(isPresented: $showMyTickets) {
                MyTicketsView()
                    .environmentObject(authViewModel)
            }
            .sheet(isPresented: $showCategoryEvents) {
                if let category = selectedCategoryForViewAll,
                   let events = eventsByCategory[category] {
                    CategoryEventsView(category: category, events: events)
                }
            }
            .sheet(isPresented: $showNewEventsPopup) {
                NewEventsPopupView(events: newEventsToShow) {
                    showNewEventsPopup = false
                }
            }
            .alert("Error", isPresented: $viewModel.showError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(viewModel.errorMessage ?? "An error occurred")
            }
        }
    }
    
    // MARK: - Helper Functions
    
    private func checkAndShowNewEventsPopup() {
        let hasShownPopupKey = "hasShownNewEventsPopup_\(Date().formatted(date: .abbreviated, time: .omitted))"
        
        // Check if popup has been shown today
        if !UserDefaults.standard.bool(forKey: hasShownPopupKey) {
            // Get newest events
            newEventsToShow = newestEvents
            
            // Only show if there are events
            if !newEventsToShow.isEmpty {
                // Delay slightly to ensure smooth presentation
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    showNewEventsPopup = true
                    UserDefaults.standard.set(true, forKey: hasShownPopupKey)
                }
            }
        }
    }
    
    // MARK: - User Header
    
    private var userHeader: some View {
        HStack(spacing: 12) {
            // Profile Image and Name
            HStack(spacing: 12) {
                // Profile Image
                if let user = authViewModel.currentUser {
                    AsyncImage(url: URL(string: user.profileImageURL ?? "")) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: 40, height: 40)
                                .clipShape(Circle())
                        case .failure, .empty:
                            Circle()
                                .fill(Color.brandPrimary.opacity(0.2))
                                .frame(width: 40, height: 40)
                                .overlay(
                                    Text(user.name.prefix(1).uppercased())
                                        .font(.headline)
                                        .foregroundColor(.brandPrimary)
                                )
                        @unknown default:
                            EmptyView()
                        }
                    }
                    
                    // User Name
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Hello,")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(user.name)
                            .font(.headline)
                            .fontWeight(.semibold)
                            .lineLimit(1)
                    }
                } else {
                    Circle()
                        .fill(Color(.systemGray5))
                        .frame(width: 40, height: 40)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Hello,")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("Guest")
                            .font(.headline)
                            .fontWeight(.semibold)
                    }
                }
            }
            
            Spacer()
            
            // My Tickets Icon
            Button {
                showMyTickets = true
            } label: {
                Image(systemName: "ticket")
                    .font(.title3)
                    .foregroundColor(.primary)
                    .frame(width: 44, height: 44)
            }
            
            // Bookmark Icon
            Button {
                showBookmarks = true
            } label: {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: "bookmark")
                        .font(.title3)
                        .foregroundColor(.primary)
                        .frame(width: 44, height: 44)
                    
                    // Badge if there are bookmarks
                    if !viewModel.bookmarkedEventIds.isEmpty {
                        Circle()
                            .fill(Color.brandPrimary)
                            .frame(width: 8, height: 8)
                            .offset(x: -8, y: 8)
                    }
                }
            }
            
            // Notification Icon
            Button {
                showNotifications = true
            } label: {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: "bell")
                        .font(.title3)
                        .foregroundColor(.primary)
                        .frame(width: 44, height: 44)
                    
                    // Notification badge (hardcoded for now)
                    Circle()
                        .fill(Color.red)
                        .frame(width: 8, height: 8)
                        .offset(x: -8, y: 8)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color(.systemBackground))
    }
    
    // MARK: - Search Bar
    
    private var searchBar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                
                TextField("Search events, locations...", text: $searchText)
                    .textFieldStyle(.plain)
                
                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Color(.systemGray6))
            .cornerRadius(12)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color(.systemBackground))
    }
    
    // MARK: - Search Results
    
    private var searchResultsView: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(filteredEvents) { event in
                    EventListCard(
                        event: event,
                        isBookmarked: viewModel.bookmarkedEventIds.contains(event.eventId)
                    )
                    .onTapGesture {
                        selectedEvent = event
                        showEventDetail = true
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
    }
    
    // MARK: - Loading View
    
    private var loadingView: some View {
        VStack(spacing: 20) {
            ProgressView()
                .scaleEffect(1.5)
            
            Text("Discovering events...")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxHeight: .infinity)
    }
}

// MARK: - Category Section

struct CategorySection: View {
    let category: String
    let events: [EventModel]
    var cardSize: CardSize = .medium
    let onEventTap: (EventModel) -> Void
    let onViewAll: () -> Void
    let bookmarkedIds: Set<String>
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Section Header
            HStack {
                Text(category)
                    .font(cardSize == .extraLarge ? .title : (cardSize == .large ? .title2 : .title3))
                    .fontWeight(.bold)
                
                Spacer()
                
                Button {
                    onViewAll()
                } label: {
                    HStack(spacing: 4) {
                        Text("See All")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        Image(systemName: "chevron.right")
                            .font(.caption)
                    }
                    .foregroundColor(.brandPrimary)
                }
            }
            .padding(.horizontal, 16)
            
            // Horizontal Scrolling Events
            if cardSize == .extraLarge {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 20) {
                        ForEach(events) { event in
                            EventCard(
                                event: event,
                                cardSize: cardSize,
                                isBookmarked: bookmarkedIds.contains(event.eventId)
                            )
                            .onTapGesture {
                                onEventTap(event)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                }
                .scrollTargetBehavior(.paging)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: cardSize == .large ? 16 : 12) {
                        ForEach(events) { event in
                            EventCard(
                                event: event,
                                cardSize: cardSize,
                                isBookmarked: bookmarkedIds.contains(event.eventId)
                            )
                            .onTapGesture {
                                onEventTap(event)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }
        }
    }
}

// MARK: - Event Card (Horizontal Scroll)

struct EventCard: View {
    let event: EventModel
    var cardSize: CardSize = .medium
    let isBookmarked: Bool
    
    var body: some View {
        // Vertical Layout Card (medium, large, extraLarge)
        verticalCard
    }
    
    // Vertical Card Layout
    private var verticalCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Event Image
            ZStack(alignment: .topTrailing) {
                Rectangle()
                    .fill(Color(.systemGray5))
                    .frame(width: cardSize.imageSize.width, height: cardSize.imageSize.height)
                    .overlay(
                        AsyncImage(url: URL(string: event.imageName)) { phase in
                            switch phase {
                            case .success(let image):
                                image
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                                    .frame(width: cardSize.imageSize.width, height: cardSize.imageSize.height)
                                    .clipped()
                            case .failure, .empty:
                                Image(systemName: "photo")
                                    .foregroundColor(.secondary)
                                    .font(cardSize == .large ? .largeTitle : .title)
                            @unknown default:
                                EmptyView()
                            }
                        }
                    )
                    .cornerRadius(cardSize == .large ? 16 : 12)
                
                // Bookmark Badge
                if isBookmarked {
                    Image(systemName: "bookmark.fill")
                        .foregroundColor(.brandPrimary)
                        .font(cardSize == .extraLarge || cardSize == .large ? .body : .caption)
                        .padding(cardSize == .extraLarge || cardSize == .large ? 8 : 6)
                        .background(Color.white.opacity(0.9))
                        .clipShape(Circle())
                        .padding(cardSize == .extraLarge || cardSize == .large ? 12 : 8)
                }
            }
            
            // Event Info
            VStack(alignment: .leading, spacing: cardSize == .extraLarge ? 8 : (cardSize == .large ? 6 : 4)) {
                Text(event.title)
                    .font(cardSize == .extraLarge ? .title3 : (cardSize == .large ? .headline : .subheadline))
                    .fontWeight(.semibold)
                    .lineLimit(2)
                    .frame(width: cardSize.cardWidth, alignment: .leading)
                    .foregroundColor(.primary)
                
                HStack(spacing: 4) {
                    Image(systemName: "calendar")
                        .font(cardSize == .extraLarge ? .body : (cardSize == .large ? .caption : .caption2))
                    Text(event.date)
                        .font(cardSize == .extraLarge ? .subheadline : (cardSize == .large ? .caption : .caption))
                }
                .foregroundColor(.secondary)
                
                HStack(spacing: 4) {
                    Image(systemName: "mappin.circle.fill")
                        .font(cardSize == .extraLarge ? .body : (cardSize == .large ? .caption : .caption2))
                    Text(event.location)
                        .font(cardSize == .extraLarge ? .subheadline : (cardSize == .large ? .caption : .caption))
                        .lineLimit(1)
                }
                .foregroundColor(.secondary)
                
                // Show category badge for large and extraLarge cards
                if cardSize == .large || cardSize == .extraLarge {
                    Text(event.category)
                        .font(cardSize == .extraLarge ? .caption : .caption2)
                        .fontWeight(.medium)
                        .padding(.horizontal, cardSize == .extraLarge ? 10 : 8)
                        .padding(.vertical, cardSize == .extraLarge ? 5 : 4)
                        .background(Color.brandPrimary.opacity(0.1))
                        .foregroundColor(.brandPrimary)
                        .cornerRadius(6)
                }
            }
            .frame(width: cardSize.cardWidth)
        }
        .frame(width: cardSize.cardWidth)
        .background(Color(.systemBackground))
    }
}

#Preview {
    EventDiscoveryView()
        .environmentObject(AuthViewModel())
}
