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
    @State private var showNewEventsPopup = false
    @State private var newEventsToShow: [EventModel] = []
    @State private var selectedCategoryFilter: String? = nil
    
    @State private var animateEntry = false
    @Namespace private var headerAnimation
    @State private var selectedAction: String? = nil
    
    // Scroll Tracking
    @State private var scrollOffset: CGFloat = 0
    @State private var isSearchExpanded = false
    
    // Debug
    @State private var debugEnabled: Bool = false
    
    // Collapse trigger
    private var isScrolled: Bool {
        scrollOffset < -5
    }
    
    private func handleHeaderAction(_ action: String, completion: @escaping () -> Void) {
        withAnimation(.snappy(duration: 0.3, extraBounce: 0.1)) {
            selectedAction = action
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            completion()
        }
    }
    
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
        var events = viewModel.events
        if let category = selectedCategoryFilter {
            events = events.filter { $0.category == category }
        }
        if !searchText.isEmpty {
            events = events.filter {
                $0.title.localizedCaseInsensitiveContains(searchText) ||
                $0.category.localizedCaseInsensitiveContains(searchText) ||
                $0.location.localizedCaseInsensitiveContains(searchText)
            }
        }
        return events
    }
    
    var trendingEvents: [EventModel] {
        Array(viewModel.events.prefix(5))
    }

    private var netflixPosterWidth: CGFloat {
        min(150, max(118, UIScreen.main.bounds.width * 0.34))
    }

    private var netflixFeaturedWidth: CGFloat {
        min(210, max(150, UIScreen.main.bounds.width * 0.46))
    }
    
    var orderedCategories: [String] {
        let order = [
            "Tech and Innovation",
            "Fun and Entertainment",
            "Career Connect",
            "Cultural",
            "Club and Societies",
            "Hackathons"
        ]
        return order.filter { category in
            AppConstants.eventCategories.contains { $0.lowercased() == category.lowercased() } &&
            eventsByCategory[category] != nil
        }
    }
    
    var body: some View {
        NavigationStack {
            ZStack(alignment: .topTrailing) {
                Color(uiColor: .systemGroupedBackground)
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // MARK: - Header & Search
                    VStack(spacing: 0) {
                        header
                        collapsibleSearchRow
                    }
                    .background(Color(uiColor: .systemGroupedBackground))
                    .zIndex(1)
                    
                    // MARK: - Normal Category Filter (Only when NOT scrolled)
                    if !isScrolled && !isSearchExpanded {
                        BentoCategoryFilter(
                            categories: AppConstants.eventCategories,
                            selectedCategory: $selectedCategoryFilter
                        )
                        .padding(.bottom, 10)
                        .zIndex(1)
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }
                    
                    // MARK: - Content
                    if !authViewModel.isAuthenticated {
                         EventEmptyStateView(
                            title: "Sign In Required",
                            message: "Please sign in to discover amazing events happening near you!",
                            onRefresh: nil
                        )
                    } else if viewModel.isLoading {
                        loadingView
                    } else if viewModel.events.isEmpty {
                         EventEmptyStateView(
                            title: "No Events Found",
                            message: "We couldn't find any events right now.\nPlease check back later!",
                            onRefresh: {
                                Task { await viewModel.refreshEvents() }
                            }
                        )
                    } else if searchText.isEmpty && selectedCategoryFilter == nil {
                        // MARK: Main Feed
                        ScrollView {
                            VStack(spacing: 0) {
                                // Scroll Tracker (Top of Content)
                                GeometryReader { proxy in
                                    Color.clear.preference(
                                        key: DiscoveryScrollOffsetKey.self,
                                        value: proxy.frame(in: .named("scroll")).minY
                                    )
                                }
                                .frame(height: 1) // Non-zero height ensures layout engine tracks it
                                .opacity(0)
                                
                                VStack(spacing: 40) {
                                    if !trendingEvents.isEmpty {
                                        trendingSection
                                    }
                                    categorySections
                                    Color.clear.frame(height: 40)
                                }
                                .padding(.top, 10)
                            }
                        }
                        .coordinateSpace(name: "scroll") // Define space on the ScrollView itself
                        .onPreferenceChange(DiscoveryScrollOffsetKey.self) { value in
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
                                scrollOffset = value
                            }
                        }
                    } else {
                        // MARK: Filtered Feed
                        ScrollView {
                            VStack(spacing: 0) {
                                // Scroll Tracker
                                GeometryReader { proxy in
                                    Color.clear.preference(
                                        key: DiscoveryScrollOffsetKey.self,
                                        value: proxy.frame(in: .named("scroll")).minY
                                    )
                                }
                                .frame(height: 1)
                                .opacity(0)
                                
                                DistrictStaggeredGrid(items: filteredEvents) { event, width in
                                    DiscoveryGridCard(
                                        event: event,
                                        width: width,
                                        isBookmarked: viewModel.bookmarkedEventIds.contains(event.eventId)
                                    )
                                    .onTapGesture {
                                        selectedEvent = event
                                        showEventDetail = true
                                    }
                                }
                                .padding(20)
                            }
                        }
                        .coordinateSpace(name: "scroll") // Define space on the ScrollView itself
                        .onPreferenceChange(DiscoveryScrollOffsetKey.self) { value in
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
                                scrollOffset = value
                            }
                        }
                    }
                }
                
                // MARK: - Debug HUD
                if debugEnabled {
                    VStack(alignment: .trailing, spacing: 4) {
                        Text(String(format: "offset: %.1f", scrollOffset))
                        Text("isScrolled: \(isScrolled ? "true" : "false")")
                        Text("isSearchExpanded: \(isSearchExpanded ? "true" : "false")")
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(10)
                    .background(Color.black.opacity(0.6))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .padding(.trailing, 12)
                    .padding(.top, 100) // Lowered to avoid header
                    .frame(maxWidth: .infinity, alignment: .trailing)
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
                withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
                    animateEntry = true
                }
            }
            .refreshable {
                guard authViewModel.isAuthenticated else { return }
                await viewModel.refreshEvents()
            }
            .fullScreenCover(item: $selectedEvent) { event in
                EventDetailView(event: event)
                    .environmentObject(authViewModel)
            }
            .sheet(isPresented: $showBookmarks, onDismiss: { selectedAction = nil }) {
                BookmarkedEventsView()
            }
            .sheet(isPresented: $showNotifications, onDismiss: { selectedAction = nil }) {
                NotificationsView()
            }
            .sheet(isPresented: $showMyTickets, onDismiss: { selectedAction = nil }) {
                MyRegisteredEventsView().environmentObject(authViewModel)
            }
            .sheet(isPresented: $showCategoryEvents) {
                if let category = selectedCategoryForViewAll,
                   let events = eventsByCategory[category] {
                    CategoryEventsView(category: category, events: events)
                }
            }
        }
    }
    
    // MARK: - Subviews
    
    private var header: some View {
        HStack(alignment: .center) {
            Button {
                withAnimation(.snappy(duration: 0.3, extraBounce: 0.1)) {
                    selectedAction = nil
                }
            } label: {
                Text("Discovery")
                    .font(.system(size: 34, weight: .black))
                    .foregroundStyle(selectedAction == nil ? .white : .primary)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background {
                        if selectedAction == nil {
                            Capsule()
                                .fill(Color.thriveOrange)
                                .matchedGeometryEffect(id: "activeBubble", in: headerAnimation)
                        }
                    }
            }
            .buttonStyle(ScaleButtonStyle())
            
            Spacer()
            
            HStack(spacing: 2) {
                Button {
                    handleHeaderAction("bookmark") { showBookmarks = true }
                } label: {
                    Image(systemName: "bookmark.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(selectedAction == "bookmark" ? .white : .black.opacity(0.8))
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                        .background {
                            if selectedAction == "bookmark" {
                                Capsule()
                                    .fill(Color.thriveOrange)
                                    .matchedGeometryEffect(id: "activeBubble", in: headerAnimation)
                            }
                        }
                }
                .buttonStyle(ScaleButtonStyle())
                
                Button {
                    handleHeaderAction("ticket") { showMyTickets = true }
                } label: {
                    Image(systemName: "ticket.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(selectedAction == "ticket" ? .white : .black.opacity(0.8))
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                        .background {
                            if selectedAction == "ticket" {
                                Capsule()
                                    .fill(Color.thriveOrange)
                                    .matchedGeometryEffect(id: "activeBubble", in: headerAnimation)
                            }
                        }
                }
                .buttonStyle(ScaleButtonStyle())
                
                Button {
                    handleHeaderAction("bell") { showNotifications = true }
                } label: {
                    Image(systemName: "bell.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(selectedAction == "bell" ? .white : .black.opacity(0.8))
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                        .background {
                            if selectedAction == "bell" {
                                Capsule()
                                    .fill(Color.thriveOrange)
                                    .matchedGeometryEffect(id: "activeBubble", in: headerAnimation)
                            }
                        }
                }
                .buttonStyle(ScaleButtonStyle())
            }
            .padding(6)
            .background {
                ZStack {
                    Rectangle().fill(.ultraThinMaterial)
                    LinearGradient(
                        colors: [.white.opacity(0.35), .white.opacity(0.1)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
                .clipShape(Capsule())
            }
            .overlay(
                Capsule()
                    .strokeBorder(
                        LinearGradient(
                            colors: [.white.opacity(0.6), .white.opacity(0.1)],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: Color.black.opacity(0.15), radius: 15, x: 0, y: 10)
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 20)
        .offset(y: animateEntry ? 0 : -20)
        .opacity(animateEntry ? 1 : 0)
    }
    
    private var collapsibleSearchRow: some View {
        Group {
            if !isScrolled || isSearchExpanded {
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.thriveOrange)
                    
                    TextField("Search events...", text: $searchText)
                        .font(.system(size: 15, weight: .medium))
                    
                    if !searchText.isEmpty {
                        Button { searchText = "" } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.thriveOrange)
                        }
                    }
                    
                    if isSearchExpanded {
                        Button {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                                isSearchExpanded = false
                            }
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .shadow(color: Color.black.opacity(0.08), radius: 12, x: 0, y: 6)
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
                .transition(.asymmetric(
                    insertion: .scale(scale: 0.9).combined(with: .opacity),
                    removal: .scale(scale: 0.9).combined(with: .opacity)
                ))
            } else {
                HStack(spacing: 12) {
                    Button {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                            isSearchExpanded = true
                        }
                    } label: {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 48, height: 48)
                            .background(Color.thriveOrange)
                            .clipShape(Circle())
                            .shadow(color: Color.thriveOrange.opacity(0.4), radius: 8, x: 0, y: 4)
                    }
                    
                    DiscoveryFilterCard(
                        categories: AppConstants.eventCategories,
                        selectedCategory: $selectedCategoryFilter
                    )
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
                .transition(.asymmetric(
                    insertion: .move(edge: .top).combined(with: .opacity),
                    removal: .move(edge: .top).combined(with: .opacity)
                ))
            }
        }
    }
    
    private var trendingSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("🔥 Trending Now")
                    .font(.title2)
                    .fontWeight(.black)
                    .padding(.horizontal, 20)
            }
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(trendingEvents) { event in
                        DiscoveryFeatureCard(
                            event: event,
                            width: netflixFeaturedWidth,
                            isBookmarked: viewModel.bookmarkedEventIds.contains(event.eventId)
                        )
                        .onTapGesture {
                            selectedEvent = event
                            showEventDetail = true
                        }
                        .scrollTransition { content, phase in
                            content
                                .scaleEffect(phase.isIdentity ? 1 : 0.95)
                                .opacity(phase.isIdentity ? 1 : 0.8)
                        }
                    }
                }
                .padding(.horizontal, 20)
            }
            .scrollTargetBehavior(.viewAligned)
        }
    }
    
    private var categorySections: some View {
        ForEach(Array(orderedCategories.enumerated()), id: \.element) { _, category in
            if let events = eventsByCategory[category], !events.isEmpty {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Text(category)
                            .font(.title3)
                            .fontWeight(.black)
                        Spacer()
                        Button {
                            selectedCategoryForViewAll = category
                            showCategoryEvents = true
                        } label: {
                            Text("See All")
                                .font(.subheadline)
                                .fontWeight(.bold)
                                .foregroundStyle(.thriveOrange)
                        }
                    }
                    .padding(.horizontal, 20)
                    
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(events) { event in
                                DiscoveryGridCard(
                                    event: event,
                                    width: netflixPosterWidth,
                                    isBookmarked: viewModel.bookmarkedEventIds.contains(event.eventId)
                                )
                                .onTapGesture {
                                    selectedEvent = event
                                    showEventDetail = true
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                    .scrollTargetBehavior(.viewAligned)
                }
            }
        }
    }
    
    // MARK: - Loading View
    private var loadingView: some View {
        QuirkyLoadingView()
            .frame(maxHeight: .infinity)
    }
}

// MARK: - Scroll Offset Preference Key
struct DiscoveryScrollOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

// MARK: - Discovery Filter Card (Expanding Black Card)
struct DiscoveryFilterCard: View {
    let categories: [String]
    @Binding var selectedCategory: String?
    @State private var isExpanded = false
    
    private func categoryEmoji(_ category: String) -> String {
        switch category.lowercased() {
        case let c where c.contains("tech"): return "💻"
        case let c where c.contains("fun"), let c where c.contains("entertainment"): return "🎉"
        case let c where c.contains("career"): return "💼"
        case let c where c.contains("cultural"): return "🎭"
        case let c where c.contains("club"), let c where c.contains("societ"): return "👥"
        case let c where c.contains("hackathon"): return "🚀"
        case let c where c.contains("sport"): return "⚽"
        case let c where c.contains("music"): return "🎵"
        case let c where c.contains("art"): return "🎨"
        case let c where c.contains("food"): return "🍕"
        default: return "📌"
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                let generator = UIImpactFeedbackGenerator(style: .medium)
                generator.impactOccurred()
                withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("FILTER")
                            .font(.system(size: 9, weight: .heavy))
                            .tracking(1)
                            .foregroundStyle(.white.opacity(0.5))
                        
                        Text(selectedCategory?.uppercased() ?? "ALL EVENTS")
                            .font(.system(size: 14, weight: .black))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                    }
                    
                    Spacer()
                    
                    Image(systemName: "chevron.down.circle.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                        .rotationEffect(.degrees(isExpanded ? 180 : 0))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .contentShape(Rectangle())
            }
            .buttonStyle(PlainButtonStyle())
            
            if isExpanded {
                VStack(spacing: 0) {
                    Divider().background(Color.white.opacity(0.15))
                    
                    Button {
                        let generator = UIImpactFeedbackGenerator(style: .light)
                        generator.impactOccurred()
                        selectedCategory = nil
                        withAnimation { isExpanded = false }
                    } label: {
                        HStack {
                            Text("✨")
                            Text("All Events")
                                .font(.system(size: 14, weight: .medium))
                            Spacer()
                            if selectedCategory == nil {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(.green)
                            }
                        }
                        .foregroundStyle(selectedCategory == nil ? .white : .white.opacity(0.7))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                    }
                    
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        ForEach(categories, id: \.self) { category in
                            Button {
                                let generator = UIImpactFeedbackGenerator(style: .light)
                                generator.impactOccurred()
                                selectedCategory = category
                                withAnimation { isExpanded = false }
                            } label: {
                                HStack(spacing: 6) {
                                    Text(categoryEmoji(category))
                                        .font(.system(size: 12))
                                    Text(category.split(separator: " ").first.map(String.init) ?? category)
                                        .font(.system(size: 11, weight: .semibold))
                                        .lineLimit(1)
                                    if selectedCategory == category {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundStyle(.green)
                                    }
                                }
                                .foregroundStyle(selectedCategory == category ? .white : .white.opacity(0.7))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .frame(maxWidth: .infinity)
                                .background(
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(selectedCategory == category ? Color.white.opacity(0.15) : Color.clear)
                                )
                            }
                        }
                    }
                    .padding(12)
                }
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .background(
            LinearGradient(colors: [Color(white: 0.15), .black], startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: isExpanded ? 20 : 16))
        .shadow(color: Color.black.opacity(0.2), radius: 10, x: 0, y: 5)
    }
}

#Preview {
    EventDiscoveryView()
        .environmentObject(AuthViewModel())
}
