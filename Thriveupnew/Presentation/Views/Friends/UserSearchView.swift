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
    
    
    enum CollegeFilter: String, CaseIterable {
        case myCollege = "My College"
        case global = "Global"
    }
    
    // Logic
    private var isScrolled: Bool {
        scrollOffset < -5
    }
    
    // Data Filtering — users with profile images appear first
    var displayedUsers: [UserModel] {
        var users = viewModel.searchResults
        // If sorting by My College
        if selectedFilter == .myCollege {
            guard let myCollegeId = authViewModel.currentUser?.collegeId?.lowercased(), !myCollegeId.isEmpty else {
                return []
            }
            users = users.filter { ($0.collegeId?.lowercased() ?? "") == myCollegeId }
        }
        // Sort: users with profile images first
        return users.sorted { a, b in
            let aHasImage = (a.profileImageURL != nil && !(a.profileImageURL?.isEmpty ?? true))
            let bHasImage = (b.profileImageURL != nil && !(b.profileImageURL?.isEmpty ?? true))
            if aHasImage != bHasImage { return aHasImage }
            return false
        }
    }
    
    var body: some View {
        NavigationStack {
            ZStack(alignment: .topTrailing) {
                // Background
                Color(uiColor: .systemGroupedBackground)
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // MARK: - 1. Always-visible Search Bar
                    searchBar
                        .padding(.top, 10)
                    
                    // MARK: - 2. Filter Pills
                    filterPills
                    
                    // MARK: - 3. Scrollable Content
                    ScrollView {
                        VStack(spacing: 0) {
                            // Stories at top of scroll (scrolls off naturally)
                            if searchText.isEmpty {
                                storiesSection
                                    .padding(.bottom, 12)
                            }
                            
                            VStack(spacing: 32) {
                                // Spotlight (Global Featured)
                                if searchText.isEmpty && !viewModel.suggestedFriends.isEmpty && selectedFilter == .global {
                                    spotlightSection
                                        .transition(.opacity)
                                }
                                
                                // Directory Grid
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
    
    // MARK: - Search Bar (Always Visible)
    
    private var searchBar: some View {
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
            
            if !searchText.isEmpty {
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        searchText = ""
                    }
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(ScaleButtonStyle())
            }
        }
        .padding(16)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: Color.black.opacity(0.08), radius: 12, x: 0, y: 6)
        .padding(.horizontal, 20)
        .padding(.bottom, 10)
    }
    
    // MARK: - Filter Pills
    
    private var filterPills: some View {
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
        .padding(.vertical, 8)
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

// 1. User Spotlight Card — Full-bleed image with clean overlay
struct UserSpotlightCard: View {
    let user: UserModel
    let currentUser: UserModel

    private var collegeLabel: String {
        let raw = (user.collegeId ?? user.college ?? "").trimmingCharacters(in: .whitespaces)
        return raw.isEmpty ? "STUDENT" : raw.uppercased()
    }

    var body: some View {
        let width: CGFloat = 270
        let height: CGFloat = width * 1.30

        ZStack(alignment: .bottomLeading) {
            // 1. Full-bleed image
            Group {
                if let urlString = user.profileImageURL, let url = URL(string: urlString) {
                    CachedAsyncImage(url: url) { image in
                        image.resizable().aspectRatio(contentMode: .fill)
                    } placeholder: {
                        spotlightPlaceholder
                    }
                } else {
                    spotlightPlaceholder
                }
            }
            .frame(width: width, height: height)
            .clipped()

            // 2. Soft bottom gradient
            LinearGradient(
                colors: [
                    Color.black.opacity(0.78),
                    Color.black.opacity(0.30),
                    Color.clear
                ],
                startPoint: .bottom,
                endPoint: .top
            )
            .frame(height: height * 0.55)
            .frame(maxHeight: .infinity, alignment: .bottom)
            .allowsHitTesting(false)

            // 3. Content overlay (bottom-left)
            VStack(alignment: .leading, spacing: 10) {
                // College pill
                HStack(spacing: 4) {
                    Image(systemName: "sparkle")
                        .font(.system(size: 9, weight: .black))
                    Text(collegeLabel)
                        .font(.system(size: 10, weight: .heavy))
                        .tracking(1)
                        .lineLimit(1)
                }
                .foregroundStyle(Color.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Capsule().fill(Color.thriveOrange))

                // Name
                Text(user.name)
                    .font(.system(size: 22, weight: .black))
                    .foregroundStyle(Color.white)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .shadow(color: Color.black.opacity(0.45), radius: 4, x: 0, y: 2)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
            .padding(.trailing, 60) // room for the floating arrow

            // 4. Floating "view" arrow (bottom-right)
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Image(systemName: "arrow.right")
                        .font(.system(size: 14, weight: .black))
                        .foregroundStyle(Color.white)
                        .frame(width: 40, height: 40)
                        .background(
                            Circle().fill(
                                LinearGradient(
                                    colors: [Color.thriveOrange, Color.thriveOrange.opacity(0.88)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        )
                        .shadow(color: Color.thriveOrange.opacity(0.45), radius: 8, x: 0, y: 4)
                }
            }
            .padding(.bottom, 14)
            .padding(.trailing, 14)
            .allowsHitTesting(false)
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .shadow(color: Color.black.opacity(0.14), radius: 14, x: 0, y: 8)
        .contentShape(Rectangle())
    }

    private var spotlightPlaceholder: some View {
        ZStack {
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [Color.thriveOrange.opacity(0.20), Color.thriveOrange.opacity(0.06)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            Image(systemName: "person.fill")
                .font(.system(size: 80, weight: .black))
                .foregroundStyle(Color.thriveOrange.opacity(0.45))
        }
    }
}

// 2. User Grid Card — Full-bleed image with clean overlay
struct UserGridCard: View {
    let user: UserModel
    let width: CGFloat

    private var height: CGFloat { width * 1.3 }

    private var collegeLabel: String {
        let raw = (user.collegeId ?? user.college ?? "").trimmingCharacters(in: .whitespaces)
        if raw.isEmpty { return "STUDENT" }
        if raw.count > 14 {
            let abbr = raw.filter { String($0) == String($0).uppercased() && String($0) != String($0).lowercased() }
            return (abbr.count >= 2 ? abbr : String(raw.prefix(6))).uppercased()
        }
        return raw.uppercased()
    }

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            // 1. Full-bleed image
            Group {
                if let urlString = user.profileImageURL, let url = URL(string: urlString) {
                    CachedAsyncImage(url: url) { image in
                        image.resizable().aspectRatio(contentMode: .fill)
                    } placeholder: {
                        gridPlaceholder
                    }
                } else {
                    gridPlaceholder
                }
            }
            .frame(width: width, height: height)
            .clipped()

            // 2. Soft bottom gradient
            LinearGradient(
                colors: [
                    Color.black.opacity(0.75),
                    Color.black.opacity(0.30),
                    Color.clear
                ],
                startPoint: .bottom,
                endPoint: .top
            )
            .frame(height: height * 0.55)
            .frame(maxHeight: .infinity, alignment: .bottom)
            .allowsHitTesting(false)

            // 3. Content overlay
            VStack(alignment: .leading, spacing: 8) {
                // College pill
                HStack(spacing: 4) {
                    Image(systemName: "building.columns.fill")
                        .font(.system(size: 8, weight: .black))
                    Text(collegeLabel)
                        .font(.system(size: 9, weight: .heavy))
                        .tracking(0.8)
                        .lineLimit(1)
                }
                .foregroundStyle(Color.white)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Capsule().fill(Color.thriveOrange))

                // Name
                Text(user.name)
                    .font(.system(size: 16, weight: .black))
                    .foregroundStyle(Color.white)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .shadow(color: Color.black.opacity(0.4), radius: 4, x: 0, y: 2)
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 12)
            .padding(.trailing, 44) // room for arrow indicator

            // 4. Tiny arrow indicator (bottom-right)
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Image(systemName: "arrow.right")
                        .font(.system(size: 11, weight: .black))
                        .foregroundStyle(Color.white)
                        .frame(width: 28, height: 28)
                        .background(
                            Circle().fill(
                                LinearGradient(
                                    colors: [Color.thriveOrange, Color.thriveOrange.opacity(0.88)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        )
                        .shadow(color: Color.thriveOrange.opacity(0.40), radius: 6, x: 0, y: 3)
                }
            }
            .padding(.bottom, 10)
            .padding(.trailing, 10)
            .allowsHitTesting(false)
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: Color.black.opacity(0.10), radius: 10, x: 0, y: 5)
        .contentShape(Rectangle())
    }

    private var gridPlaceholder: some View {
        ZStack {
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [Color.thriveOrange.opacity(0.18), Color.thriveOrange.opacity(0.06)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            Image(systemName: "person.fill")
                .font(.system(size: 64, weight: .black))
                .foregroundStyle(Color.thriveOrange.opacity(0.45))
        }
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
    @State private var showReportSheet = false
    @State private var showBlockConfirmation = false
    @EnvironmentObject var authViewModel: AuthViewModel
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

                        // More menu (Report / Block) — App Store guideline 1.2
                        Menu {
                            Button {
                                showReportSheet = true
                            } label: {
                                Label("Report story", systemImage: "exclamationmark.bubble")
                            }
                            Button(role: .destructive) {
                                showBlockConfirmation = true
                            } label: {
                                Label("Block \(group.userName)", systemImage: "hand.raised")
                            }
                        } label: {
                            Image(systemName: "ellipsis")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(.white)
                                .padding(10)
                                .background(Circle().fill(.black.opacity(0.3)))
                        }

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
        .sheet(isPresented: $showReportSheet, onDismiss: { isPaused = false }) {
            ReportContentSheet(
                targetType: "story",
                targetId: currentStory?.id ?? group.userId,
                targetOwnerId: group.userId,
                targetDisplayName: group.userName
            ) { _ in }
            .environmentObject(authViewModel)
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .onChange(of: showReportSheet) { _, newValue in
            isPaused = newValue
        }
        .alert("Block \(group.userName)?", isPresented: $showBlockConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Block", role: .destructive) {
                Task {
                    if let me = authViewModel.currentUser?.id {
                        let repo = FriendsRepository()
                        try? await repo.blockUser(currentUserId: me, userId: group.userId)
                        UINotificationFeedbackGenerator().notificationOccurred(.success)
                        await MainActor.run { dismiss() }
                    }
                }
            }
        } message: {
            Text("They won't appear in your stories or feed. You can unblock them later from settings.")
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
