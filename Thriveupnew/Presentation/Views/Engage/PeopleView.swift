//
//  FindView.swift
//  ThriveUp
//
//  Created on 12/25/25.
//

import SwiftUI

struct PeopleView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @EnvironmentObject var appState: AppState // Inject AppState
    @StateObject private var friendsViewModel = FriendsViewModel()
    
    // selectedSegment is now in AppState
    @State private var searchText = ""
    @Namespace private var animationNamespace
    
    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                // Background
                Color(uiColor: .systemGroupedBackground)
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // MARK: - 1. Custom Header & Filter Row
                    VStack(spacing: 16) {
                        // Header Removed per user request to push segments to top
                        
                        // MARK: - 2. Premium Floating Tab Switcher
                        HStack(spacing: 0) {
                            ForEach(["Explore", "Requests", "Friends"], id: \.self) { tab in
                                let index = ["Explore", "Requests", "Friends"].firstIndex(of: tab) ?? 0
                                let isSelected = appState.selectedPeopleSegment == index
                                
                                Button {
                                    let generator = UIImpactFeedbackGenerator(style: .light)
                                    generator.impactOccurred()
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                        appState.selectedPeopleSegment = index
                                    }
                                } label: {
                                    Text(tab)
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundStyle(isSelected ? .white : .primary.opacity(0.6))
                                        .frame(height: 38)
                                        .frame(maxWidth: .infinity)
                                        .background(
                                            ZStack {
                                                if isSelected {
                                                    Capsule()
                                                        .fill(Color.black)
                                                        .matchedGeometryEffect(id: "ActiveTab", in: animationNamespace)
                                                }
                                            }
                                        )
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                        .padding(4)
                        .background(Capsule().fill(Color.white))
                        .shadow(color: Color.black.opacity(0.05), radius: 10, y: 5)
                        .padding(.horizontal, 20)
                    }
                    .padding(.bottom, 10)
                    .background(Color(uiColor: .systemGroupedBackground))
                    .zIndex(10)


                    
                    // MARK: - 3. Content View
                    TabView(selection: $appState.selectedPeopleSegment) {
                        discoverView.tag(0)
                        requestsView.tag(1)
                        friendsView.tag(2)
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                }
            }
            .navigationBarHidden(true)
            .onAppear {
                if let userId = authViewModel.currentUser?.id {
                    friendsViewModel.startListening(userId: userId)
                }
            }
            .onDisappear {
                friendsViewModel.stopListening()
            }
        }
    }
    
    // MARK: - Discover View (Search)
    private var discoverView: some View {
        UserSearchView()
            .environmentObject(authViewModel)
    }
    
    // MARK: - Requests View
    private var requestsView: some View {
        FriendRequestsView()
            .environmentObject(authViewModel)
            .padding(.top, 0)
    }
    
    // MARK: - Friends View
    private var friendsView: some View {
        FriendsListView()
            .environmentObject(authViewModel)
            .padding(.top, 0)
    }
}
