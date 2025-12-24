//
//  UserSearchView.swift
//  ThriveUp
//
//  Created on 12/22/25.
//

import SwiftUI

struct UserSearchView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var viewModel = FriendsViewModel()
    
    @State private var searchText = ""
    @State private var selectedFilter: SearchFilter = .all
    @State private var showProfileSheet = false
    @State private var selectedUser: UserModel?
    
    enum SearchFilter: String, CaseIterable {
        case all = "All"
        case college = "Same College"
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Custom Search Bar
            HStack(spacing: 12) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.secondary)
                
                TextField("Search by name...", text: $searchText)
                    .font(.system(size: 16, weight: .medium, design: .rounded))
                
                if !searchText.isEmpty {
                    Button { searchText = "" } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding(16)
            .background(Color.white)
            .cornerRadius(16)
            .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 8)
            .background(Color(uiColor: .systemGroupedBackground))
            
            // Filter Pills
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(SearchFilter.allCases, id: \.self) { filter in
                        FilterPill(
                            title: filter.rawValue,
                            isSelected: selectedFilter == filter,
                            action: {
                                selectedFilter = filter
                            }
                        )
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            
            // Scrollable Results
            ZStack {
                Color(uiColor: .systemGroupedBackground)
                    .ignoresSafeArea()
                
                if viewModel.isLoading {
                    LoadingView()
                } else if displayedUsers.isEmpty {
                    EmptySearchView(filter: selectedFilter)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(displayedUsers) { user in
                                UserSearchRowView(
                                    user: user,
                                    currentUserId: authViewModel.currentUser?.id ?? "",
                                    viewModel: viewModel,
                                    authViewModel: authViewModel
                                )
                                .onTapGesture {
                                    selectedUser = user
                                    showProfileSheet = true
                                }
                            }
                            
                            // Bottom padding
                            Color.clear.frame(height: 100)
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .onChange(of: searchText) { _ in
            performSearch()
        }
        .onChange(of: selectedFilter) { _ in
            performSearch()
        }
        .sheet(item: $selectedUser) { user in
            UserProfileView(user: user)
                .environmentObject(authViewModel)
                .environmentObject(viewModel)
        }
        .onAppear {
            guard let currentUserId = authViewModel.currentUser?.id else { return }
            viewModel.startListening(userId: currentUserId)
            loadInitialData()
        }
        .onDisappear {
            viewModel.stopListening()
        }
    }
    
    private var displayedUsers: [UserModel] {
        switch selectedFilter {
        case .all:
            return viewModel.searchResults
        case .college:
            return viewModel.searchResults // Was viewModel.suggestedFriends but search results are stored in searchResults for searchUsersByCollege
        }
    }
    
    private func performSearch() {
        guard let currentUserId = authViewModel.currentUser?.id else { return }
        
        Task {
            switch selectedFilter {
            case .all:
                if !searchText.isEmpty {
                    await viewModel.searchUsers(query: searchText, currentUserId: currentUserId)
                } else {
                    // Load 20 recent users when no search text
                    await viewModel.loadRecentUsers(currentUserId: currentUserId)
                }
            case .college:
                if let collegeId = authViewModel.currentUser?.collegeId {
                    await viewModel.searchUsersByCollege(collegeId: collegeId, currentUserId: currentUserId)
                }
            }
        }
    }
    
    private func loadInitialData() {
        guard let currentUserId = authViewModel.currentUser?.id else { return }
        
        Task {
            // Load recent users by default in "All" filter
            await viewModel.loadRecentUsers(currentUserId: currentUserId)
        }
    }
}

// MARK: - Filter Pill

struct FilterPill: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .foregroundColor(isSelected ? .white : .primary)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(isSelected ? Color.thriveOrange : Color(.systemGray6))
                .clipShape(Capsule())
        }
    }
}

// MARK: - User Search Row

struct UserSearchRowView: View {
    let user: UserModel
    let currentUserId: String
    @ObservedObject var viewModel: FriendsViewModel
    @ObservedObject var authViewModel: AuthViewModel
    
    @State private var friendshipStatus: FriendshipStatus?
    @State private var isProcessing = false
    @State private var showError = false
    @State private var errorMessage = ""
    
    var body: some View {
        HStack(spacing: 16) {
            // Avatar
            ZStack {
                Circle()
                    .fill(Color.white)
                    .frame(width: 60, height: 60)
                    .shadow(color: Color.black.opacity(0.1), radius: 4, x: 0, y: 2)
                
                AsyncImage(url: URL(string: user.profileImageURL ?? "")) { image in
                    image.resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    Image(systemName: "person.fill")
                        .font(.system(size: 24))
                        .foregroundColor(.gray.opacity(0.5))
                }
                .frame(width: 54, height: 54)
                .clipShape(Circle())
            }
            
            // User Info
            VStack(alignment: .leading, spacing: 4) {
                Text(user.name)
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                
                if let collegeId = user.collegeId {
                    Text(collegeId)
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            // Action Button
            actionButton
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 4)
        .padding(.vertical, 2)
        .task {
            await loadFriendshipStatus()
        }
        .alert("Error", isPresented: $showError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage)
        }
    }
    
    @ViewBuilder
    private var actionButton: some View {
        if isProcessing {
            ProgressView()
        } else {
            switch friendshipStatus {
            case .accepted:
                Text("Friends")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundColor(.black)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.gray.opacity(0.2))
                    .clipShape(Capsule())
                
            case .pending:
                Text("Pending")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundColor(.thriveOrange)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.thriveOrange.opacity(0.1))
                    .clipShape(Capsule())
                
            case .none:
                Button {
                    print("👆 Add Friend button tapped for \(user.name)")
                    sendRequest()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "person.badge.plus")
                        Text("Add")
                    }
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.thriveOrange)
                    .clipShape(Capsule())
                }
                .buttonStyle(PlainButtonStyle())
                
            default:
                Text("Unknown")
                    .font(.caption)
                    .foregroundColor(.gray)
            }
        }
    }
    
    private func loadFriendshipStatus() async {
        print("🔍 Loading friendship status for user \(user.name) (\(user.id))")
        friendshipStatus = await viewModel.getFriendshipStatus(currentUserId: currentUserId, otherUserId: user.id)
        print("📊 Friendship status: \(String(describing: friendshipStatus))")
    }
    
    private func sendRequest() {
        guard let currentUser = authViewModel.currentUser else {
            print("❌ No current user found")
            errorMessage = "Please log in to send friend requests"
            showError = true
            return
        }
        
        print("🚀 Attempting to send friend request to \(user.name)")
        isProcessing = true
        
        Task {
            await viewModel.sendFriendRequest(
                from: currentUser,
                to: user.id
            )
            
            // Check if there was an error
            if viewModel.showError {
                await MainActor.run {
                    errorMessage = viewModel.errorMessage ?? "An error occurred"
                    showError = true
                }
            } else {
                print("✅ Friend request sent successfully")
            }
            
            await loadFriendshipStatus()
            
            await MainActor.run {
                isProcessing = false
            }
        }
    }
}

// MARK: - Empty State

struct EmptySearchView: View {
    let filter: UserSearchView.SearchFilter
    
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: iconName)
                .font(.system(size: 64))
                .foregroundColor(.gray)
            
            Text(message)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .multilineTextAlignment(.center)
            
            Text(subtitle)
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }
    
    private var iconName: String {
        switch filter {
        case .all: return "magnifyingglass"
        case .college: return "building.2"
        }
    }
    
    private var message: String {
        switch filter {
        case .all: return "Search for Friends"
        case .college: return "No College Mates Found"
        }
    }
    
    private var subtitle: String {
        switch filter {
        case .all: return "Enter a name to find people"
        case .college: return "Add your college ID to find classmates"
        }
    }
}

struct LoadingView: View {
    var body: some View {
        VStack {
            ProgressView()
                .padding()
            Text("Searching...")
                .foregroundColor(.secondary)
        }
    }
}

#Preview {
    UserSearchView()
        .environmentObject(AuthViewModel())
}
