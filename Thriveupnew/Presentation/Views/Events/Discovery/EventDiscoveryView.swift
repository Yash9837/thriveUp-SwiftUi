//
//  EventDiscoveryView.swift
//  ThriveUp
//
//  Created on 12/12/25.
//

import SwiftUI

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
                                ForEach(AppConstants.eventCategories, id: \.self) { category in
                                    if let events = eventsByCategory[category], !events.isEmpty {
                                        CategorySection(
                                            category: category,
                                            events: events,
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
            .alert("Error", isPresented: $viewModel.showError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(viewModel.errorMessage ?? "An error occurred")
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
    let onEventTap: (EventModel) -> Void
    let onViewAll: () -> Void
    let bookmarkedIds: Set<String>
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Section Header
            HStack {
                Text(category)
                    .font(.title3)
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
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(events) { event in
                        EventCard(
                            event: event,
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

// MARK: - Event Card (Horizontal Scroll)

struct EventCard: View {
    let event: EventModel
    let isBookmarked: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Event Image
            ZStack(alignment: .topTrailing) {
                // Fixed size placeholder/image
                Rectangle()
                    .fill(Color(.systemGray5))
                    .frame(width: 200, height: 140)
                    .overlay(
                        AsyncImage(url: URL(string: event.imageName)) { phase in
                            switch phase {
                            case .success(let image):
                                image
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                                    .frame(width: 200, height: 140)
                                    .clipped()
                            case .failure, .empty:
                                Image(systemName: "photo")
                                    .foregroundColor(.secondary)
                                    .font(.title)
                            @unknown default:
                                EmptyView()
                            }
                        }
                    )
                    .cornerRadius(12)
                
                // Bookmark Badge
                if isBookmarked {
                    Image(systemName: "bookmark.fill")
                        .foregroundColor(.brandPrimary)
                        .font(.caption)
                        .padding(6)
                        .background(Color.white.opacity(0.9))
                        .clipShape(Circle())
                        .padding(8)
                }
            }
            
            // Event Info
            VStack(alignment: .leading, spacing: 4) {
                Text(event.title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .lineLimit(2)
                    .frame(width: 200, alignment: .leading)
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
            }
            .frame(width: 200)
        }
        .frame(width: 200)
        .background(Color(.systemBackground))
    }
}

// MARK: - Event List Card (Search Results)

struct EventListCard: View {
    let event: EventModel
    let isBookmarked: Bool
    
    var body: some View {
        HStack(spacing: 12) {
            // Event Image
            Rectangle()
                .fill(Color(.systemGray5))
                .frame(width: 100, height: 100)
                .overlay(
                    AsyncImage(url: URL(string: event.imageName)) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: 100, height: 100)
                                .clipped()
                        case .failure, .empty:
                            Image(systemName: "photo")
                                .foregroundColor(.secondary)
                        @unknown default:
                            EmptyView()
                        }
                    }
                )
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

#Preview {
    EventDiscoveryView()
        .environmentObject(AuthViewModel())
}
