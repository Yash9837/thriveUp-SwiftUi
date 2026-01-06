//
//  UserSearchView.swift
//  ThriveUp
//
//  Created on 12/22/25.
//

import SwiftUI
import PhotosUI
import UIKit
import Combine

struct UserSearchView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var viewModel = FriendsViewModel()
    
    // Navigation & Interaction
    @State private var searchText = ""
    @State private var selectedFilter: CollegeFilter = .myCollege // Default to My College
    @State private var showProfileSheet = false
    @State private var selectedUser: UserModel?
    @State private var animateEntry = false
    @Namespace private var headerAnimation
    
    // Scroll Tracking
    @State private var scrollOffset: CGFloat = 0
    @State private var isSearchExpanded = false
    
    enum CollegeFilter: String, CaseIterable {
        case myCollege = "My College"
        case global = "Global"
    }
    
    // Logic
    private var isScrolled: Bool {
        scrollOffset < -5
    }
    
    // Data Filtering
    var displayedUsers: [UserModel] {
        let users = viewModel.searchResults
        // If sorting by My College
        if selectedFilter == .myCollege {
            guard let myCollegeId = authViewModel.currentUser?.collegeId?.lowercased(), !myCollegeId.isEmpty else {
                return []
            }
            return users.filter { ($0.collegeId?.lowercased() ?? "") == myCollegeId }
        }
        return users
    }
    
    var body: some View {
        NavigationStack {
            ZStack(alignment: .topTrailing) {
                // Background
                Color(uiColor: .systemGroupedBackground)
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // MARK: - Header & Search Layer
                    VStack(spacing: 0) {
                        header
                        collapsibleSearchRow
                    }
                    .background(Color(uiColor: .systemGroupedBackground))
                    .zIndex(1)
                    
                    // MARK: - Content
                    ScrollView {
                        VStack(spacing: 0) {
                            // Scroll Tracker
                            GeometryReader { proxy in
                                Color.clear.preference(
                                    key: UserDiscoveryScrollOffsetKey.self,
                                    value: proxy.frame(in: .named("userScroll")).minY
                                )
                            }
                            .frame(height: 1)
                            .opacity(0)
                            
                            VStack(spacing: 32) {
                                // 1. Stories (Friends at Events)
                                if searchText.isEmpty {
                                    storiesSection
                                        .transition(.opacity)
                                }
                                
                                // 2. Spotlight (Global Featured)
                                if searchText.isEmpty && !viewModel.suggestedFriends.isEmpty && selectedFilter == .global {
                                    spotlightSection
                                        .transition(.opacity)
                                }
                                
                                // 3. Directory Grid
                                directorySection
                                
                                Color.clear.frame(height: 100)
                            }
                            .padding(.top, 10)
                        }
                    }
                    .coordinateSpace(name: "userScroll")
                    .onPreferenceChange(UserDiscoveryScrollOffsetKey.self) { value in
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
                            scrollOffset = value
                        }
                    }
                }
            }
            .navigationBarHidden(true)
            .sheet(item: $selectedUser) { user in
                UserProfileView(user: user)
                    .environmentObject(authViewModel)
                    .environmentObject(viewModel)
            }
            .onAppear {
                guard let currentUserId = authViewModel.currentUser?.id else { return }
                viewModel.startListening(userId: currentUserId)
                viewModel.loadViewedStories() // Load viewed story state
                
                Task {
                    await viewModel.loadGroupedDiscovery(currentUserId: currentUserId) // Calls filtered load
                    await viewModel.loadStories(currentUserId: currentUserId)
                    await viewModel.fetchConfirmedEvents(userId: currentUserId)
                }
                
                withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                    animateEntry = true
                }
            }
            .onDisappear { viewModel.stopListening() }
            .fullScreenCover(isPresented: $showStoryPreview) {
                 StoryPreviewView(
                    image: pendingUploadImage, // Can be nil
                    currentUser: authViewModel.currentUser,
                    confirmedEvents: viewModel.confirmedEvents, onRetake: {
                        pendingUploadImage = nil
                        // Do not dismiss immediately, let user pick another
                    },
                    onPost: { image, eventId, eventName in // Accept image, eventId, eventName from child
                        if let user = authViewModel.currentUser { // Use passed image
                             await viewModel.postStory(user: user, image: image, eventId: eventId, eventName: eventName)
                        }
                    }
                 )
            }
            .fullScreenCover(item: $presentedStoryGroup) { group in
                StoryGroupDetailView(group: group, viewModel: viewModel)
            }
            .fullScreenCover(item: $presentedStory, onDismiss: nil, content: { (story: Story) in
                MyStoryDetailView(stories: viewModel.myStories, viewModel: viewModel)
            })
        }
    }
    
    // MARK: - Header Components
    
    private var header: some View {
        HStack(alignment: .center, spacing: 16) {
            // Main Title
            Text("Explore")
                .font(.system(size: 34, weight: .black))
                .foregroundStyle(.primary)
                .lineLimit(1)
            
            Spacer()
            
            // Search Icon Button (Collapsed State)
            if !isSearchExpanded {
                Button {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                        isSearchExpanded = true
                    }
                } label: {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(Color.thriveOrange)
                        .clipShape(Circle())
                        .shadow(color: Color.thriveOrange.opacity(0.4), radius: 8, x: 0, y: 4)
                }
                .buttonStyle(ScaleButtonStyle())
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, isSearchExpanded ? 0 : 10)
    }
    
    private var collapsibleSearchRow: some View {
        VStack(spacing: 16) {
            // Expanded Search Bar (Animated)
            if isSearchExpanded {
                HStack(spacing: 12) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.thriveOrange)
                    
                    TextField("Search people...", text: $searchText)
                        .font(.system(size: 16, weight: .medium))
                        .onChange(of: searchText) { newValue in
                            if let id = authViewModel.currentUser?.id {
                                Task { await viewModel.searchUsers(query: newValue, currentUserId: id) }
                            }
                        }
                    
                    // Close Button
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            searchText = ""
                            isSearchExpanded = false
                        }
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 20))
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(ScaleButtonStyle())
                }
                .padding(16)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .shadow(color: Color.black.opacity(0.08), radius: 12, x: 0, y: 6)
                .padding(.horizontal, 20)
                .transition(.asymmetric(
                    insertion: .move(edge: .top).combined(with: .opacity),
                    removal: .move(edge: .top).combined(with: .opacity)
                ))
            }
            
            // Premium Filter Pills
            HStack(spacing: 10) {
                ForEach(CollegeFilter.allCases, id: \.self) { filter in
                    Button {
                        let generator = UIImpactFeedbackGenerator(style: .light)
                        generator.impactOccurred()
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            selectedFilter = filter
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: filter == .myCollege ? "building.columns.fill" : "globe.americas.fill")
                                .font(.system(size: 12, weight: .bold))
                            Text(filter.rawValue)
                                .font(.system(size: 13, weight: .heavy))
                        }
                        .foregroundStyle(selectedFilter == filter ? .white : .primary)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(
                            Group {
                                if selectedFilter == filter {
                                    LinearGradient(
                                        colors: [Color.thriveOrange, Color.orange],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                } else {
                                    Color.white
                                }
                            }
                        )
                        .clipShape(Capsule())
                        .shadow(
                            color: selectedFilter == filter ? Color.thriveOrange.opacity(0.4) : Color.black.opacity(0.06),
                            radius: selectedFilter == filter ? 8 : 4,
                            x: 0,
                            y: selectedFilter == filter ? 4 : 2
                        )
                    }
                    .buttonStyle(ScaleButtonStyle())
                }
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 10)
        }
    }
    
    // MARK: - Sections
    

// ...

    // 1. Stories "Insta-Style"
    @State private var selectedItem: PhotosPickerItem?
    @State private var showStoryPreview = false
    @State private var pendingUploadImage: UIImage?
    @State private var presentedStoryGroup: UserStoryGroup? // Changed to group
    @State private var presentedStory: Story? // For single story view (my stories)
    
    private var storiesSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Section Header
            HStack {
                Text("STORIES")
                    .font(.system(size: 11, weight: .heavy))
                    .tracking(1)
                    .foregroundStyle(Color.thriveOrange)
                
                Spacer()
                
                if !viewModel.groupedStories.isEmpty {
                    Text("\(viewModel.groupedStories.count) active")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 20)
            
            // Stories Scroll
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) {
                    // A. "Add Story" (Always First)
                    MyStorySectionView(
                        viewModel: viewModel,
                        selectedItem: $selectedItem,
                        showPreview: $showStoryPreview,
                        pendingUploadImage: $pendingUploadImage,
                        presentedStory: $presentedStory,
                        currentUser: authViewModel.currentUser
                    )
                    
                    // B. Friends Stories (Grouped by User)
                    ForEach(viewModel.groupedStories) { group in
                        Button {
                            presentedStoryGroup = group
                        } label: {
                            StoryGroupItemView(
                                group: group,
                                hasUnviewed: viewModel.hasUnviewedStories(in: group)
                            )
                        }
                        .buttonStyle(ScaleButtonStyle())
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 8)
            }
        }
        .padding(.vertical, 16)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: Color.black.opacity(0.05), radius: 12, x: 0, y: 5)
        .padding(.horizontal, 20)
    }
    
    // 2. Spotlight
    private var spotlightSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header Text Removed per user request ("remove the featured thing")
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 20) {
                    ForEach(viewModel.suggestedFriends) { user in
                        UserSpotlightCard(user: user, currentUser: authViewModel.currentUser!)
                            .onTapGesture {
                                selectedUser = user
                                showProfileSheet = true
                            }
                    }
                }
                .padding(.horizontal, 20)
            }
            .scrollTargetBehavior(.viewAligned)
        }
    }
    
    // 3. Directory
    private var directorySection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(selectedFilter == .myCollege ? "At \(authViewModel.currentUser?.collegeId?.uppercased() ?? "College")" : "Global Directory")
                .font(.title3)
                .fontWeight(.black)
                .padding(.horizontal, 20)
            
            let cardWidth = (UIScreen.main.bounds.width - 40 - 16) / 2
            
            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: 16),
                GridItem(.flexible(), spacing: 16)
            ], spacing: 16) {
                let users = displayedUsers
                if users.isEmpty {
                    Text("No new faces found.")
                        .foregroundStyle(.secondary)
                        .padding(.top, 20)
                } else {
                    ForEach(users) { user in
                        UserGridCard(user: user, width: cardWidth)
                            .onTapGesture {
                                selectedUser = user
                                showProfileSheet = true
                            }
                    }
                }
            }
            .padding(.horizontal, 20)
        }
    }
}

// MARK: - COMPONENTS REUSED

// MARK: - SCROLL OFFSET KEY
struct UserDiscoveryScrollOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

// 1. User Spotlight (Matches DiscoveryFeatureCard)
struct UserSpotlightCard: View {
    let user: UserModel
    let currentUser: UserModel
    
    var body: some View {
        let width: CGFloat = 300
        
        ZStack(alignment: .bottomLeading) {
            // Image
            if let urlString = user.profileImageURL, let url = URL(string: urlString) {
                CachedAsyncImage(url: url) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    Rectangle().fill(Color(.systemGray5))
                }
                .frame(width: width, height: width * 1.35)
                .clipped()
            } else {
                Rectangle().fill(Color(uiColor: .systemGray6))
                    .frame(width: width, height: width * 1.35)
                    .overlay(
                        Image(systemName: "person.fill")
                            .font(.system(size: 80))
                            .foregroundStyle(Color.thriveOrange.opacity(0.5))
                    )
            }
            
            // Gradient Overlay
            LinearGradient(
                colors: [.black.opacity(0.9), .black.opacity(0.2), .clear],
                startPoint: .bottom,
                endPoint: .center
            )
            .frame(height: 200)
            
            // Info Content
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text((user.collegeId ?? "STUDENT").uppercased())
                        .font(.system(size: 11, weight: .heavy))
                        .tracking(1)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.thriveOrange)
                        .clipShape(Capsule())
                        .shadow(color: .thriveOrange.opacity(0.4), radius: 5, x: 0, y: 2)
                    Spacer()
                }
                
                Text(user.name)
                    .font(.system(size: 26, weight: .black))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .shadow(color: .black.opacity(0.3), radius: 4, x: 0, y: 2)
                
                // Optional: Short bio or stats could go here
            }
            .padding(24)
            .padding(.bottom, 6)
        }
        .frame(width: width, height: width * 1.35)
        .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
        .shadow(color: Color.black.opacity(0.15), radius: 15, x: 0, y: 8)
        // Add subtle scale effect on press
        .contentShape(Rectangle())
    }
}

// 2. User Grid Card (Matches DiscoveryGridCard)
struct UserGridCard: View {
    let user: UserModel
    let width: CGFloat
    
    var body: some View {
        VStack(spacing: 0) {
            // 1. Image
            if let urlString = user.profileImageURL, let url = URL(string: urlString) {
                CachedAsyncImage(url: url) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    Rectangle().fill(Color(uiColor: .systemGray6))
                        .overlay(
                            Image(systemName: "person.fill")
                                .font(.system(size: 60))
                                .foregroundStyle(Color.thriveOrange.opacity(0.5))
                        )
                }
                .frame(width: width, height: width * 1.15) // Slightly taller
                .clipped()
            } else {
                Rectangle().fill(Color(uiColor: .systemGray6))
                    .frame(width: width, height: width * 1.15)
                    .overlay(
                        Image(systemName: "person.fill")
                            .font(.system(size: 60))
                            .foregroundStyle(Color.thriveOrange.opacity(0.5))
                    )
            }
            
            // 2. Footer
            VStack(alignment: .leading, spacing: 6) {
                Text((user.collegeId ?? "STUDENT").uppercased())
                    .font(.system(size: 9, weight: .heavy))
                    .foregroundStyle(Color.thriveOrange)
                    .lineLimit(1)
                
                Text(user.name)
                    .font(.system(size: 16, weight: .black))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                
                HStack {
                    Text("View Profile")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Image(systemName: "arrow.right.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(Color.gray.opacity(0.4))
                }
                .padding(.top, 4)
            }
            .padding(16)
            .frame(width: width, alignment: .leading)
            .background(Color.white)
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: Color.black.opacity(0.06), radius: 10, x: 0, y: 4)
        // Bouncy interaction
        .contentShape(Rectangle())
    }
}

// Style Helper
struct Style {
    static let thriveGradient = LinearGradient(colors: [.thriveOrange, .pink], startPoint: .topLeading, endPoint: .bottomTrailing)
}

// MARK: - Subcomponents

struct MyStorySectionView: View {
    @ObservedObject var viewModel: FriendsViewModel
    @Binding var selectedItem: PhotosPickerItem?
    @Binding var showPreview: Bool
    @Binding var pendingUploadImage: UIImage?
    @Binding var presentedStory: Story?
    let currentUser: UserModel?
    
    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                // Base Circle (Profile or Placeholder)
                Group {
                    if let urlString = currentUser?.profileImageURL, let url = URL(string: urlString) {
                        CachedAsyncImage(url: url) { image in
                            image.resizable().aspectRatio(contentMode: .fill)
                        } placeholder: {
                            Circle().fill(Color(uiColor: .systemGray6))
                                .overlay(
                                    Image(systemName: "person.fill")
                                        .font(.system(size: 38))
                                        .foregroundStyle(Color.thriveOrange.opacity(0.5))
                                )
                        }
                        .frame(width: 72, height: 72)
                        .clipShape(Circle())
                    } else {
                        Circle().fill(Color(uiColor: .systemGray6))
                            .frame(width: 72, height: 72)
                            .overlay(
                                Image(systemName: "person.fill")
                                    .font(.system(size: 38))
                                    .foregroundStyle(Color.thriveOrange.opacity(0.5))
                            )
                    }
                }
                .onTapGesture {
                    if let myLatestStory = viewModel.myStories.first {
                        presentedStory = myLatestStory
                    }
                }
                
                // Overlay: Ring if active story
                if !viewModel.myStories.isEmpty {
                    // HAS STORY: ThriveOrange Gradient Ring
                    Circle()
                        .strokeBorder(
                            LinearGradient(
                                colors: [Color.thriveOrange, .orange, .pink],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 3
                        )
                        .frame(width: 80, height: 80)
                        .allowsHitTesting(false)
                    
                    // Small Plus Badge
                    VStack {
                        Spacer()
                        HStack {
                            Spacer()
                            Button {
                                showPreview = true
                            } label: {
                                ZStack {
                                    Circle().fill(.white).frame(width: 24, height: 24)
                                    Image(systemName: "plus.circle.fill")
                                        .font(.system(size: 22))
                                        .foregroundStyle(Color.thriveOrange)
                                }
                            }
                            .buttonStyle(ScaleButtonStyle())
                        }
                    }
                    .frame(width: 80, height: 80)
                } else {
                    // NO STORY: Dashed ring + Plus overlay
                    Circle()
                        .strokeBorder(
                            Color.thriveOrange.opacity(0.3),
                            style: StrokeStyle(lineWidth: 2, dash: [6, 4])
                        )
                        .frame(width: 80, height: 80)
                    
                    Button {
                        showPreview = true
                    } label: {
                        Color.clear.frame(width: 80, height: 80)
                    }
                    
                    // Plus Badge
                    VStack {
                        Spacer()
                        HStack {
                            Spacer()
                            ZStack {
                                Circle().fill(.white).frame(width: 26, height: 26)
                                    .shadow(color: Color.thriveOrange.opacity(0.3), radius: 4, x: 0, y: 2)
                                Image(systemName: "plus.circle.fill")
                                    .font(.system(size: 24))
                                    .foregroundStyle(Color.thriveOrange)
                            }
                        }
                    }
                    .frame(width: 80, height: 80)
                }
            }
            .frame(width: 80, height: 80)
            
            Text("Your Story")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(.primary)
                .lineLimit(1)
        }
    }
}

// MARK: - Story Group Item View (Premium Style)
struct StoryGroupItemView: View {
    let group: UserStoryGroup
    let hasUnviewed: Bool
    
    private var activeRing: some ShapeStyle {
        LinearGradient(
            colors: [Color.thriveOrange, .orange, .pink],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
    
    private var viewedRing: some ShapeStyle {
        Color.gray.opacity(0.3)
    }
    
    private var imageURL: URL? {
        URL(string: group.userImage ?? "")
    }
    
    private var displayName: String {
        String(group.userName.split(separator: " ").first ?? Substring(group.userName))
    }
    
    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                // Ring (ThriveOrange gradient if unviewed, grey if viewed)
                Circle()
                    .strokeBorder(hasUnviewed ? AnyShapeStyle(activeRing) : AnyShapeStyle(viewedRing), lineWidth: 3)
                    .frame(width: 80, height: 80)
                
                // User Image
                CachedAsyncImage(url: imageURL) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    Circle().fill(Color(uiColor: .systemGray6))
                        .overlay(
                            Image(systemName: "person.fill")
                                .font(.system(size: 32))
                                .foregroundStyle(Color.thriveOrange.opacity(0.5))
                        )
                }
                .frame(width: 72, height: 72)
                .clipShape(Circle())
            }
            
            Text(displayName)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .frame(width: 80)
        }
    }
}

// MARK: - Story Group Detail View (Shows all stories from one user)
struct StoryGroupDetailView: View {
    let group: UserStoryGroup
    @ObservedObject var viewModel: FriendsViewModel
    @Environment(\.dismiss) var dismiss
    @State private var currentIndex = 0
    @State private var progress: CGFloat = 0
    @State private var showUserProfile = false
    @State private var showEventDetail = false
    @State private var selectedEvent: EventModel?
    @State private var isPaused = false  // Pause when sheets are shown
    @State private var isHolding = false  // Pause when user holds screen
    private let storyDuration: TimeInterval = 8.0
    private let timer = Timer.publish(every: 0.05, on: .main, in: .common).autoconnect()
    
    private var currentStory: Story? {
        guard currentIndex < group.stories.count else { return nil }
        return group.stories[currentIndex]
    }
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black.ignoresSafeArea()
                
                // Story Media
                if let story = currentStory {
                    AsyncImage(url: URL(string: story.mediaUrl)) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: geometry.size.width, height: geometry.size.height)
                                .clipped()
                        case .failure:
                            Color.black
                        case .empty:
                            ProgressView().tint(.white)
                        @unknown default:
                            Color.black
                        }
                    }
                }
                
                // TAP AREAS - BELOW the overlay content
                HStack(spacing: 0) {
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture { goToPreviousStory() }
                    
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture { goToNextStory() }
                }
                
                // OVERLAY CONTENT - ABOVE tap areas (buttons will work)
                VStack(spacing: 0) {
                    // Progress Bars
                    HStack(spacing: 4) {
                        ForEach(0..<group.stories.count, id: \.self) { index in
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(Color.white.opacity(0.3))
                                    
                                    if index < currentIndex {
                                        Capsule().fill(Color.white)
                                    } else if index == currentIndex {
                                        Capsule()
                                            .fill(Color.white)
                                            .frame(width: geo.size.width * progress)
                                    }
                                }
                            }
                            .frame(height: 3)
                        }
                    }
                    .padding(.top, 60)
                    .padding(.horizontal, 16)
                    
                    // Header with tappable profile
                    HStack(spacing: 12) {
                        // Profile Button
                        Button {
                            showUserProfile = true
                        } label: {
                            HStack(spacing: 10) {
                                AsyncImage(url: URL(string: group.userImage ?? "")) { img in
                                    img.resizable().aspectRatio(contentMode: .fill)
                                } placeholder: {
                                    Circle().fill(.gray)
                                }
                                .frame(width: 36, height: 36)
                                .clipShape(Circle())
                                
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(group.userName)
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundColor(.white)
                                    
                                    if let story = currentStory {
                                        Text(timeAgo(from: story.createdAt))
                                            .font(.system(size: 12))
                                            .foregroundColor(.white.opacity(0.6))
                                    }
                                }
                            }
                        }
                        
                        Spacer()
                        
                        // Close Button
                        Button { dismiss() } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(.white)
                                .padding(10)
                                .background(Circle().fill(.black.opacity(0.3)))
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    
                    Spacer()
                    
                    // Event Tag Button (only if event exists)
                    if let eventName = currentStory?.eventName, !eventName.isEmpty,
                       let eventId = currentStory?.eventId, !eventId.isEmpty {
                        Button {
                            fetchEventAndShow(eventId: eventId)
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "ticket.fill")
                                    .foregroundColor(.orange)
                                Text(eventName)
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.white)
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(.white.opacity(0.6))
                            }
                            .padding(.horizontal, 20)
                            .padding(.vertical, 12)
                            .background(.ultraThinMaterial)
                            .clipShape(Capsule())
                        }
                        .padding(.bottom, 100)
                    }
                }
                .allowsHitTesting(true) // Ensure this layer receives hits
            }
        }
        .ignoresSafeArea()
        .onAppear {
            if let story = currentStory {
                viewModel.markStoryAsViewed(story.id)
            }
        }
        .onReceive(timer) { _ in
            // Only advance timer if not paused and not holding
            guard !isPaused && !isHolding else { return }
            
            if progress < 1.0 {
                progress += 0.05 / storyDuration
            } else {
                goToNextStory()
            }
        }
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.2)
                .onChanged { _ in
                    isHolding = true
                }
                .onEnded { _ in
                    isHolding = false
                }
        )
        .gesture(
            DragGesture(minimumDistance: 100)
                .onEnded { value in
                    if value.translation.height > 100 {
                        dismiss()
                    }
                }
        )
        .onChange(of: showUserProfile) { _, newValue in
            isPaused = newValue
        }
        .onChange(of: showEventDetail) { _, newValue in
            isPaused = newValue
        }
        .sheet(isPresented: $showUserProfile) {
            UserProfileSheetView(userId: group.userId, viewModel: viewModel)
        }
        .sheet(isPresented: $showEventDetail) {
            if let event = selectedEvent {
                EventDetailView(event: event)
            }
        }
    }
    
    private func goToNextStory() {
        if currentIndex < group.stories.count - 1 {
            currentIndex += 1
            progress = 0
            viewModel.markStoryAsViewed(group.stories[currentIndex].id)
        } else {
            dismiss()
        }
    }
    
    private func goToPreviousStory() {
        if currentIndex > 0 {
            currentIndex -= 1
            progress = 0
        }
    }
    
    private func timeAgo(from date: Date) -> String {
        let diff = Date().timeIntervalSince(date)
        if diff < 60 { return "Just now" }
        else if diff < 3600 { return "\(Int(diff / 60))m ago" }
        else { return "\(Int(diff / 3600))h ago" }
    }
    
    private func fetchEventAndShow(eventId: String) {
        Task {
            let repo = EventRepository()
            if let event = try? await repo.fetchEvent(eventId: eventId) {
                await MainActor.run {
                    selectedEvent = event
                    showEventDetail = true
                }
            }
        }
    }
}

// Simple wrapper to load and show user profile
struct UserProfileSheetView: View {
    let userId: String
    @ObservedObject var viewModel: FriendsViewModel
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var user: UserModel?
    @State private var isLoading = true
    
    var body: some View {
        Group {
            if let user = user {
                UserProfileView(user: user)
                    .environmentObject(authViewModel)
                    .environmentObject(viewModel)
            } else if isLoading {
                ProgressView("Loading profile...")
            } else {
                Text("Profile not found")
            }
        }
        .onAppear {
            Task {
                let repo = UserRepository()
                if let fetchedUser = try? await repo.fetchUser(userId: userId) {
                    await MainActor.run {
                        user = fetchedUser
                        isLoading = false
                    }
                } else {
                    await MainActor.run {
                        isLoading = false
                    }
                }
            }
        }
    }
}

// Legacy single story view (kept for backward compatibility)
struct StoryItemView: View {
    let story: Story
    
    private var storyGradient: AngularGradient {
        AngularGradient(gradient: Gradient(colors: [.red, .orange, .pink, .purple, .blue]), center: .center)
    }
    
    private var imageURL: URL? {
        URL(string: story.userImage ?? "")
    }
    
    private var displayName: String {
        String(story.userName.split(separator: " ").first ?? Substring(story.userName))
    }
    
    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .strokeBorder(storyGradient, lineWidth: 2.5)
                    .frame(width: 72, height: 72)
                
                AsyncImage(url: imageURL) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    Color.gray
                }
                .frame(width: 64, height: 64)
                .clipShape(Circle())
            }
            
            Text(displayName)
                .font(.system(size: 11, weight: .regular))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .frame(width: 74)
        }
    }
}

// MARK: - My Story Detail View (Own stories with delete option and navigation)
struct MyStoryDetailView: View {
    let stories: [Story]  // All user's stories
    @ObservedObject var viewModel: FriendsViewModel
    @Environment(\.dismiss) var dismiss
    
    @State private var currentIndex = 0
    @State private var progress: CGFloat = 0
    @State private var showDeleteAlert = false
    @State private var isHolding = false  // Pause on hold
    private let storyDuration: TimeInterval = 8.0
    private let timer = Timer.publish(every: 0.05, on: .main, in: .common).autoconnect()
    
    private var currentStory: Story? {
        guard currentIndex >= 0 && currentIndex < stories.count else { return nil }
        return stories[currentIndex]
    }
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black.ignoresSafeArea()
                
                // Story Media
                if let story = currentStory {
                    AsyncImage(url: URL(string: story.mediaUrl)) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: geometry.size.width, height: geometry.size.height)
                                .clipped()
                        case .failure, .empty:
                            ProgressView().tint(.white)
                        @unknown default:
                            Color.black
                        }
                    }
                }
                
                // Tap Areas for Navigation (Below overlay)
                HStack(spacing: 0) {
                    // Left tap - Previous
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture { goToPreviousStory() }
                    
                    // Right tap - Next
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture { goToNextStory() }
                }
                
                // Overlay
                VStack(spacing: 0) {
                    // Multi-Story Progress Bars
                    HStack(spacing: 4) {
                        ForEach(0..<stories.count, id: \.self) { index in
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(Color.white.opacity(0.3))
                                    Capsule()
                                        .fill(LinearGradient(colors: [.thriveOrange, .pink], startPoint: .leading, endPoint: .trailing))
                                        .frame(width: progressWidth(for: index, totalWidth: geo.size.width))
                                }
                            }
                            .frame(height: 3)
                        }
                    }
                    .padding(.top, 60)
                    .padding(.horizontal, 16)
                    
                    // Header
                    HStack(spacing: 12) {
                        Text("Your Story (\(currentIndex + 1)/\(stories.count))")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                        
                        Spacer()
                        
                        // Delete Button
                        Button {
                            showDeleteAlert = true
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(10)
                                .background(Circle().fill(.red.opacity(0.8)))
                        }
                        
                        // Close Button
                        Button { dismiss() } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(10)
                                .background(Circle().fill(.black.opacity(0.3)))
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    
                    Spacer()
                    
                    // Event Tag
                    if let eventName = currentStory?.eventName, !eventName.isEmpty {
                        HStack(spacing: 8) {
                            Image(systemName: "ticket.fill")
                                .foregroundStyle(Color.thriveOrange)
                            Text(eventName)
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.white)
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .background(.ultraThinMaterial)
                        .clipShape(Capsule())
                        .padding(.bottom, 100)
                    }
                }
            }
        }
        .ignoresSafeArea()
        .onReceive(timer) { _ in
            guard !isHolding else { return }
            
            if progress < 1.0 {
                progress += 0.05 / storyDuration
            } else {
                goToNextStory()
            }
        }
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.2)
                .onChanged { _ in
                    isHolding = true
                }
                .onEnded { _ in
                    isHolding = false
                }
        )
        .alert("Delete Story?", isPresented: $showDeleteAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                if let story = currentStory {
                    Task {
                        await viewModel.deleteStory(story)
                        // If last story, dismiss. Otherwise stay
                        if stories.count <= 1 {
                            dismiss()
                        } else if currentIndex >= stories.count - 1 {
                            currentIndex = max(0, currentIndex - 1)
                        }
                        progress = 0
                    }
                }
            }
        } message: {
            Text("This story will be permanently removed.")
        }
    }
    
    private func progressWidth(for index: Int, totalWidth: CGFloat) -> CGFloat {
        if index < currentIndex {
            return totalWidth // Completed
        } else if index == currentIndex {
            return totalWidth * progress // Current
        } else {
            return 0 // Upcoming
        }
    }
    
    private func goToPreviousStory() {
        if currentIndex > 0 {
            currentIndex -= 1
            progress = 0
        }
    }
    
    private func goToNextStory() {
        if currentIndex < stories.count - 1 {
            currentIndex += 1
            progress = 0
        } else {
            dismiss()
        }
    }
}

#Preview {
    UserSearchView()
        .environmentObject(AuthViewModel())
}
