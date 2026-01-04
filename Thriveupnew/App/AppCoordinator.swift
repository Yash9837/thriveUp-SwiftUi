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
    @EnvironmentObject var authViewModel: AuthViewModel
    @EnvironmentObject var appState: AppState
    
    init() {
        // Configure tab bar appearance for consistent styling
        let appearance = UITabBarAppearance()
        appearance.configureWithDefaultBackground()
        appearance.backgroundColor = UIColor.systemBackground
        
        // Add slight shadow/border
        appearance.shadowColor = UIColor.black.withAlphaComponent(0.1)
        
        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
    }
    
    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            TabView(selection: $appState.selectedTab) {
                // Discover (Grid View)
                EventDiscoveryView()
                    .tabItem {
                        Label("Discover", systemImage: appState.selectedTab == 0 ? "square.grid.2x2.fill" : "square.grid.2x2")
                    }
                    .tag(0)
                
                // Flicked (Swipe View)
                FlickedView()
                    .tabItem {
                        Label("Flicked", systemImage: appState.selectedTab == 1 ? "heart.circle.fill" : "heart.circle")
                    }
                    .tag(1)
                
                // Engage (Social & Chat)
                EngageView()
                    .tabItem {
                        Label("Engage", systemImage: appState.selectedTab == 2 ? "person.2.fill" : "person.2")
                    }
                    .tag(2)
                
                // People (Discovery & Friends)
                PeopleView()
                    .tabItem {
                        Label("People", systemImage: appState.selectedTab == 3 ? "person.2.circle.fill" : "person.2.circle")
                    }
                    .tag(3)
                
                // Profile (hidden label, photo overlay used instead)
                ProfileView()
                    .tabItem {
                        Label(" ", systemImage: "circle")
                    }
                    .tag(4)
            }
            .tabViewStyle(.tabBarOnly)
            .tint(.brandPrimary)
            
            // Profile image overlay on tab bar
            if !appState.isTabOverlayHidden {
                Button {
                    appState.selectedTab = 4
                } label: {
                    if let url = authViewModel.currentUser?.profileImageURL,
                       !url.isEmpty {
                        AsyncImage(url: URL(string: url)) { image in
                            image.resizable().scaledToFill()
                        } placeholder: {
                            Image(systemName: "person.crop.circle.fill")
                                .resizable()
                                .foregroundColor(.gray)
                        }
                    } else {
                        Image(systemName: "person.crop.circle.fill")
                            .resizable()
                            .foregroundColor(.gray)
                    }
                }
                .frame(width: 37, height: 37)
                .clipShape(Circle())
                .overlay(
                    Circle()
                        .stroke(appState.selectedTab == 4 ? Color.thriveOrange : Color.clear, lineWidth: 2)
                )
                .padding(.trailing, 44)
                .padding(.bottom, 1)
            }
        }
    }
}
