//
//  AppCoordinator.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import SwiftUI
import FirebaseAuth

struct AppCoordinator: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var isCheckingAuth = true
    
    var body: some View {
        Group {
            if isCheckingAuth {
                SplashScreenView()
            } else {
                if authViewModel.isAuthenticated {
                    // Check if user needs to complete onboarding
                    if needsOnboarding {
                        OnboardingView()
                    } else {
                        // Show appropriate main view based on user type
                        if authViewModel.currentUser?.isOrganizer == true {
                            OrganizerMainView()
                                .id("organizer-\(authViewModel.currentUser?.id ?? "")")
                        } else {
                            MainTabView()
                                .id("user-\(authViewModel.currentUser?.id ?? "")")
                        }
                    }
                } else {
                    // Not authenticated - show login
                    LoginView()
                        .id("login")
                }
            }
        }
        .id(authViewModel.isAuthenticated ? "authenticated" : "unauthenticated")
        .animation(.easeInOut(duration: 0.3), value: authViewModel.isAuthenticated)
        .task {
            await checkAuthState()
        }
    }
    
    private var needsOnboarding: Bool {
        guard let user = authViewModel.currentUser else { return false }
        return user.interests.isEmpty || user.techStack.isEmpty
    }
    
    private func checkAuthState() async {
        // Simulate splash screen delay for better UX
        try? await Task.sleep(nanoseconds: 1_500_000_000) // 1.5 seconds
        
        // Auth state is automatically handled by AuthViewModel's listener
        // Just need to wait for initial check
        await MainActor.run {
            isCheckingAuth = false
        }
    }
}

// MARK: - Splash Screen

struct SplashScreenView: View {
    var body: some View {
        ZStack {
            Color.brandPrimary
                .ignoresSafeArea()
            
            VStack(spacing: 20) {
                Image(systemName: "calendar.badge.checkmark")
                    .font(.system(size: 100))
                    .foregroundColor(.white)
                
                Text("ThriveUp")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    .scaleEffect(1.2)
            }
        }
    }
}

// MARK: - Main Tab View

struct MainTabView: View {
    
    @State private var selectedTab = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            // Discover (Grid View)
            EventDiscoveryView()
                .tabItem {
                    Label("Discover", systemImage: selectedTab == 0 ? "square.grid.2x2.fill" : "square.grid.2x2")
                }
                .tag(0)
            
            // Flicked (Swipe View)
            FlickedView()
                .tabItem {
                    Label("Flicked", systemImage: selectedTab == 1 ? "heart.circle.fill" : "heart.circle")
                }
                .tag(1)
            
            // Chat
            ChatListView()
                .tabItem {
                    Label("Chat", systemImage: selectedTab == 2 ? "message.fill" : "message")
                }
                .tag(2)
            
            // Groups
            GroupsListView()
                .tabItem {
                    Label("Groups", systemImage: selectedTab == 3 ? "person.3.fill" : "person.3")
                }
                .tag(3)
            
            // Profile
            ProfileView()
                .tabItem {
                    Label("Profile", systemImage: selectedTab == 4 ? "person.circle.fill" : "person.circle")
                }
                .tag(4)
        }
        .tint(.brandPrimary)
    }
}
