//
//  AppState.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import SwiftUI
import FirebaseAuth
import FirebaseFirestore
import Combine

enum AttachmentAutoDownloadLevel: String, CaseIterable {
    case none
    case photos
    case photosAndAudio
    case all
}

@MainActor
class AppState: ObservableObject {
    static let shared = AppState()
    
    // MARK: - Published Properties
    
    @Published var currentUser: UserModel?
    @Published var isAuthenticated = false
    @Published var hasCompletedOnboarding = true // Set based on UserDefaults
    @Published var unreadNotificationCount = 0
    @Published var unreadMessageCount = 0

    @Published var colorScheme: ColorScheme? = nil
    @Published var isTabOverlayHidden = false // Controls visibility of custom tab overlay
    
    // MARK: - Navigation State
    @Published var selectedTab: Int = 0
    @Published var selectedPeopleSegment: Int = 0
    @Published var autoDownloadMobile: AttachmentAutoDownloadLevel = .photos
    @Published var autoDownloadWiFi: AttachmentAutoDownloadLevel = .photosAndAudio
    @Published var autoDownloadRoaming: AttachmentAutoDownloadLevel = .none
    
    // MARK: - Private Properties
    
    private var authStateListener: AuthStateDidChangeListenerHandle?
    private var cancellables = Set<AnyCancellable>()
    private let db = Firestore.firestore()
    private var tabOverlayHiddenSources = Set<String>()
    
    // MARK: - Initialization
    
    private init() {
        checkOnboardingStatus()
        loadAttachmentAutoDownloadPolicy()
        // Auth is handled by AuthViewModel, not AppState
    }
    
    // MARK: - Authentication (Handled by AuthViewModel)
    
    // Auth state listener REMOVED - using AuthViewModel instead
    // This prevents conflicts between two auth listeners
    
    @MainActor
    func loadUserData(userId: String) async {
        do {
            let document = try await db.collection("users").document(userId).getDocument()
            
            guard let data = document.data() else {
                isAuthenticated = false
                return
            }
            
            currentUser = UserModel(
                id: userId,
                name: data["name"] as? String ?? "",
                email: data["email"] as? String ?? "",
                profileImageURL: data["profileImageURL"] as? String,
                bio: data["bio"] as? String,
                techStack: data["techStack"] as? [String] ?? [],
                interests: data["interests"] as? [String] ?? [],
                userType: data["userType"] as? String ?? "user",
                role: data["role"] as? String,
                phoneNumber: data["ContactDetails"] as? String,
                college: data["college"] as? String,
                yearOfStudy: data["yearOfStudy"] as? String,
                course: data["course"] as? String,
                department: data["department"] as? String,
                specialization: data["specialization"] as? String,
                githubUrl: data["githubUrl"] as? String,
                linkedinUrl: data["linkedinUrl"] as? String,
                poc: data["POC"] as? String,
                description: data["Description"] as? String,
                eventGroups: data["eventGroups"] as? [String] ?? [],
                groups: data["groups"] as? [String] ?? [],
                lastActive: (data["lastActive"] as? Timestamp)?.dateValue(),
                updatedAt: (data["updatedAt"] as? Timestamp)?.dateValue(),
                createdAt: (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
            )
            
            isAuthenticated = true
            
            // Post login notification
            NotificationCenter.default.post(name: .userDidLogin, object: nil)
            
        } catch {
            print("Error loading user data: \(error.localizedDescription)")
            isAuthenticated = false
        }
    }
    
    @MainActor
    func signOut() {
        do {
            try Auth.auth().signOut()
            // Auth state listener will handle clearing user data
        } catch {
            print("Error signing out: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Onboarding
    
    private func checkOnboardingStatus() {
        hasCompletedOnboarding = UserDefaults.standard.bool(forKey: "hasLoggedInBefore")
    }
    
    func completeOnboarding() {
        UserDefaults.standard.set(true, forKey: "hasLoggedInBefore")
        hasCompletedOnboarding = true
    }
    
    // MARK: - Notifications
    
    func updateUnreadNotificationCount(_ count: Int) {
        unreadNotificationCount = count
    }
    
    func updateUnreadMessageCount(_ count: Int) {
        unreadMessageCount = count
    }
    
    // MARK: - Theme
    
    func setColorScheme(_ scheme: ColorScheme?) {
        colorScheme = scheme
        UserDefaults.standard.set(scheme == .dark, forKey: "isDarkMode")
    }

    func setTabOverlayHidden(_ hidden: Bool, source: String) {
        if hidden {
            tabOverlayHiddenSources.insert(source)
        } else {
            tabOverlayHiddenSources.remove(source)
        }
        isTabOverlayHidden = !tabOverlayHiddenSources.isEmpty
    }

    func resetTabOverlayVisibility(source: String) {
        tabOverlayHiddenSources.removeAll()
        isTabOverlayHidden = false
    }

    func setAttachmentAutoDownloadPolicy(
        mobile: AttachmentAutoDownloadLevel? = nil,
        wifi: AttachmentAutoDownloadLevel? = nil,
        roaming: AttachmentAutoDownloadLevel? = nil
    ) {
        if let mobile {
            autoDownloadMobile = mobile
            UserDefaults.standard.set(mobile.rawValue, forKey: "chat_auto_download_mobile")
        }
        if let wifi {
            autoDownloadWiFi = wifi
            UserDefaults.standard.set(wifi.rawValue, forKey: "chat_auto_download_wifi")
        }
        if let roaming {
            autoDownloadRoaming = roaming
            UserDefaults.standard.set(roaming.rawValue, forKey: "chat_auto_download_roaming")
        }
    }

    private func loadAttachmentAutoDownloadPolicy() {
        autoDownloadMobile = AttachmentAutoDownloadLevel(rawValue: UserDefaults.standard.string(forKey: "chat_auto_download_mobile") ?? "") ?? .photos
        autoDownloadWiFi = AttachmentAutoDownloadLevel(rawValue: UserDefaults.standard.string(forKey: "chat_auto_download_wifi") ?? "") ?? .photosAndAudio
        autoDownloadRoaming = AttachmentAutoDownloadLevel(rawValue: UserDefaults.standard.string(forKey: "chat_auto_download_roaming") ?? "") ?? .none
    }
    
    deinit {
        if let listener = authStateListener {
            Auth.auth().removeStateDidChangeListener(listener)
        }
    }
}
