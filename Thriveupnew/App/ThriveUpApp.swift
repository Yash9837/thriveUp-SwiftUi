//
//  ThriveUpApp.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import SwiftUI
import FirebaseCore
import Combine

@main
struct ThriveUpApp: App {
    @StateObject private var appState = AppState.shared
    @StateObject private var authViewModel = AuthViewModel()
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    init() {
        // Configure Firebase with explicit RTDB URL (plist may not include DATABASE_URL).
        if FirebaseApp.app() == nil {
            if var options = FirebaseOptions.defaultOptions() {
                if options.databaseURL == nil || options.databaseURL?.isEmpty == true {
                    options.databaseURL = "https://thriveup-6e533-default-rtdb.firebaseio.com"
                }
                FirebaseApp.configure(options: options)
            } else {
                FirebaseApp.configure()
            }
        }
        
        // Configure app appearance
        configureAppearance()
    }
    
    var body: some Scene {
        WindowGroup {
            AppCoordinator()
                .environmentObject(appState)
                .environmentObject(authViewModel)
                .preferredColorScheme(appState.colorScheme)
        }
    }
    
    private func configureAppearance() {
        // Navigation bar appearance
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = .white
        appearance.titleTextAttributes = [.foregroundColor: UIColor.black]
        
        UINavigationBar.appearance().standardAppearance = appearance
        UINavigationBar.appearance().scrollEdgeAppearance = appearance
        UINavigationBar.appearance().compactAppearance = appearance
        
        // Tab bar appearance
        let tabBarAppearance = UITabBarAppearance()
        tabBarAppearance.configureWithOpaqueBackground()
        tabBarAppearance.backgroundColor = .white
        
        UITabBar.appearance().standardAppearance = tabBarAppearance
        UITabBar.appearance().scrollEdgeAppearance = tabBarAppearance
        
        // Back button color
        UINavigationBar.appearance().tintColor = UIColor(Color.thriveOrange)
    }
}
