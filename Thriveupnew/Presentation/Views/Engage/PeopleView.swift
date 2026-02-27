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
                        // Header Title
                        HStack {
                            Text("People")
                                .font(.system(size: 38, weight: .heavy, design: .rounded))
                                .foregroundStyle(.primary)
                                .tracking(-1)
                            Spacer()
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 10)
                        
                        // MARK: - 2. Premium Segment Switcher
                        HStack(spacing: 6) {
                            ForEach(Array(zip(["Explore", "Requests", "Friends"],
                                              ["safari.fill", "envelope.badge.fill", "person.2.fill"])),
                                    id: \.0) { tab, icon in
                                let index = ["Explore", "Requests", "Friends"].firstIndex(of: tab) ?? 0
                                let isSelected = appState.selectedPeopleSegment == index
                                
                                Button {
                                    let generator = UIImpactFeedbackGenerator(style: .light)
                                    generator.impactOccurred()
                                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                                        appState.selectedPeopleSegment = index
                                    }
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: icon)
                                            .font(.system(size: 13, weight: .bold))
                                        Text(tab)
                                            .font(.system(size: 13, weight: .heavy))
                                    }
                                    .foregroundStyle(isSelected ? .white : .primary.opacity(0.5))
                                    .frame(height: 40)
                                    .frame(maxWidth: .infinity)
                                    .background(
                                        ZStack {
                                            if isSelected {
                                                Capsule()
                                                    .fill(
                                                        LinearGradient(
                                                            colors: [Color.thriveOrange, Color.orange],
                                                            startPoint: .topLeading,
                                                            endPoint: .bottomTrailing
                                                        )
                                                    )
                                                    .matchedGeometryEffect(id: "ActiveTab", in: animationNamespace)
                                                    .shadow(color: Color.thriveOrange.opacity(0.4), radius: 8, x: 0, y: 4)
                                            }
                                        }
                                    )
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                        .padding(5)
                        .background(
                            Capsule()
                                .fill(Color.white)
                                .shadow(color: Color.black.opacity(0.08), radius: 12, x: 0, y: 5)
                        )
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
