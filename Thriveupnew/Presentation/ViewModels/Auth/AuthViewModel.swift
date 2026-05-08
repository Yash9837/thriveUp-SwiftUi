//
//  AuthViewModel.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import Foundation
import FirebaseAuth
import FirebaseFirestore
import FirebaseDatabase
import AuthenticationServices
import Combine
import UIKit

@MainActor
class AuthViewModel: ObservableObject {
    
    @Published var currentUser: UserModel?
    @Published var isAuthenticated = false
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var showError = false
    
    private let db = Firestore.firestore()
    private let rtdb = Database.database().reference()
    private let userRepository = UserRepository()
    private var authStateListener: AuthStateDidChangeListenerHandle?
    private var lifecycleObservers: [NSObjectProtocol] = []
    
    init() {
        setupAuthStateListener()
        setupPresenceLifecycleObservers()
    }
    
    deinit {
        if let listener = authStateListener {
            Auth.auth().removeStateDidChangeListener(listener)
        }
        lifecycleObservers.forEach { NotificationCenter.default.removeObserver($0) }
    }
    
    // MARK: - Auth State Listener
    
    private func setupAuthStateListener() {
        authStateListener = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor [weak self] in
                guard let self = self else { return }
                
                print("🔔 Auth state changed - User: \(user?.uid ?? "nil")")
                
                if let user = user {
                    print("🔔 User authenticated, loading profile...")
                    self.isLoading = false
                    Task { await self.setRealtimePresence(userId: user.uid, isOnline: true) }
                    let loadedUser = await self.loadCurrentUser(userId: user.uid)
                    self.isAuthenticated = loadedUser != nil
                    if loadedUser == nil {
                        self.errorMessage = "We couldn't load your user profile. Please try again."
                        self.showError = true
                    }
                    print("🔔 isAuthenticated set to true, currentUser: \(self.currentUser?.name ?? "nil")")
                } else {
                    print("🔔 User signed out")
                    if let previousUserId = self.currentUser?.id {
                        Task { await self.setRealtimePresence(userId: previousUserId, isOnline: false) }
                    }
                    self.isLoading = false
                    self.currentUser = nil
                    self.isAuthenticated = false
                }
            }
        }
    }
    
    // MARK: - Email/Password Authentication
    
    @MainActor
    func signUp(email: String, password: String, name: String, phoneNumber: String?, 
                college: String, collegeId: String,
                description: String? = nil, githubUrl: String? = nil, linkedinUrl: String? = nil,
                interests: [String] = [], techStack: [String] = [],
                profileImage: UIImage? = nil, isEmailVerified: Bool = false) async throws {
        guard !email.isEmpty, !password.isEmpty, !name.isEmpty, !college.isEmpty, !collegeId.isEmpty else {
            throw AuthError.invalidInput
        }
        
        guard let phoneNumber = phoneNumber, !phoneNumber.isEmpty else {
            throw AuthError.invalidInput
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            let result = try await Auth.auth().createUser(withEmail: email, password: password)
            print("✅ Firebase Auth user created: \(result.user.uid)")
            
            // Upload profile image to Storage if provided (before creating user document)
            var profileImageURL: String?
            if let profileImage = profileImage,
               let imageData = profileImage.jpegData(compressionQuality: 0.7) {
                print("📸 Uploading profile image to Storage...")
                profileImageURL = try await userRepository.uploadProfileImageToStorage(
                    userId: result.user.uid,
                    imageData: imageData
                )
                print("✅ Profile image uploaded: \(profileImageURL ?? "nil")")
            }
            
            // Create user profile in Firestore with all fields
            let newUser = UserModel(
                id: result.user.uid,
                name: name,
                email: email,
                profileImageURL: profileImageURL,
                bio: nil,
                techStack: techStack,
                interests: interests,
                userType: "user",  // Fixed to "user" for regular users
                role: "user",
                phoneNumber: phoneNumber,
                college: college,
                university: college,  // Set university same as college
                collegeId: collegeId,
                collegeEmail: email,  // College email is same as registration email
                isApproved: true,
                isEmailVerified: isEmailVerified,  // Set based on OTP verification
                yearOfStudy: nil,
                course: nil,
                department: nil,
                specialization: nil,
                githubUrl: githubUrl,
                linkedinUrl: linkedinUrl,
                poc: nil,
                description: description,
                eventGroups: [],
                groups: [],
                lastActive: Date(),
                updatedAt: Date(),
                createdAt: Date()
            )
            
            print("💾 Creating user in Firestore...")
            try await userRepository.createUser(newUser)
            print("✅ User created in Firestore")
            
            // Send email verification
            print("📧 Sending verification email...")
            try await result.user.sendEmailVerification()
            print("✅ Verification email sent")
            
            // Manually set the current user to avoid waiting for auth state listener
            currentUser = newUser
            isAuthenticated = true
            
            print("✅ Sign-up complete")
            isLoading = false
            
        } catch {
            print("❌ Sign-up error: \(error.localizedDescription)")
            isLoading = false
            errorMessage = error.localizedDescription
            showError = true
            throw error
        }
    }
    
    @MainActor
    func signIn(email: String, password: String) async throws {
        guard !email.isEmpty, !password.isEmpty else {
            throw AuthError.invalidInput
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            print("🔑 Signing in with email: \(email)")
            let result = try await Auth.auth().signIn(withEmail: email, password: password)
            print("✅ Sign-in successful, user: \(result.user.uid)")
            // Release loading state immediately after Firebase auth succeeds.
            isLoading = false

            // Load profile immediately so UI doesn't depend solely on listener timing.
            let loadedUser = await loadCurrentUser(userId: result.user.uid)
            isAuthenticated = loadedUser != nil
            if loadedUser == nil {
                errorMessage = "Signed in, but we couldn't load your profile."
                showError = true
            }
            
        } catch {
            print("❌ Sign-in error: \(error.localizedDescription)")
            isLoading = false
            errorMessage = authFriendlyMessage(for: error)
            showError = true
            throw error
        }
    }
    
    // MARK: - Apple Sign In

    /// Sign in with Apple using a raw nonce.
    /// The nonce must match the one whose SHA256 hash was set on the
    /// `ASAuthorizationAppleIDRequest.nonce` field — required by Firebase.
    @MainActor
    func signInWithApple(credential: ASAuthorizationAppleIDCredential, rawNonce: String) async throws {
        isLoading = true
        errorMessage = nil

        do {
            guard let appleIDToken = credential.identityToken,
                  let idTokenString = String(data: appleIDToken, encoding: .utf8) else {
                throw AuthError.invalidCredential
            }

            let firebaseCredential = OAuthProvider.credential(
                providerID: .apple,
                idToken: idTokenString,
                rawNonce: rawNonce
            )
            
            let result = try await Auth.auth().signIn(with: firebaseCredential)
            
            // Check if user exists in Firestore
            if let existingUser = try await userRepository.fetchUser(userId: result.user.uid) {
                currentUser = existingUser
            } else {
                // Create new user profile
                let fullName = credential.fullName
                let userName = [fullName?.givenName, fullName?.familyName]
                    .compactMap { $0 }
                    .joined(separator: " ")
                
                let newUser = UserModel(
                    id: result.user.uid,
                    name: userName.isEmpty ? "Apple User" : userName,
                    email: credential.email ?? result.user.email ?? "",
                    profileImageURL: nil,
                    bio: nil,
                    techStack: [],
                    interests: [],
                    userType: "user",  // Default to regular user
                    role: "user",
                    phoneNumber: nil,
                    college: nil,
                    yearOfStudy: nil,
                    course: nil,
                    department: nil,
                    specialization: nil,
                    githubUrl: nil,
                    linkedinUrl: nil,
                    poc: nil,
                    description: nil,
                    eventGroups: [],
                    groups: [],
                    lastActive: Date(),
                    updatedAt: Date(),
                    createdAt: Date()
                )
                
                try await userRepository.createUser(newUser)
                currentUser = newUser
            }
            
            isAuthenticated = true
            isLoading = false
            
        } catch {
            isLoading = false
            errorMessage = error.localizedDescription
            showError = true
            throw error
        }
    }
    
    // MARK: - Google Sign In

    /// Sign in with Google using the ID and access tokens returned by the
    /// GoogleSignIn iOS SDK. Wires the resulting user into Firebase Auth
    /// and creates a Firestore profile if it's their first time.
    @MainActor
    func signInWithGoogle(
        idToken: String,
        accessToken: String,
        suggestedName: String? = nil,
        suggestedEmail: String? = nil,
        suggestedPhotoURL: URL? = nil
    ) async throws {
        isLoading = true
        errorMessage = nil

        do {
            let firebaseCredential = GoogleAuthProvider.credential(
                withIDToken: idToken,
                accessToken: accessToken
            )
            let result = try await Auth.auth().signIn(with: firebaseCredential)

            if let existing = try await userRepository.fetchUser(userId: result.user.uid) {
                currentUser = existing
            } else {
                let newUser = UserModel(
                    id: result.user.uid,
                    name: suggestedName ?? result.user.displayName ?? "ThriveUp User",
                    email: suggestedEmail ?? result.user.email ?? "",
                    profileImageURL: suggestedPhotoURL?.absoluteString,
                    bio: nil,
                    techStack: [],
                    interests: [],
                    userType: "user",
                    role: "user",
                    phoneNumber: nil,
                    college: nil,
                    yearOfStudy: nil,
                    course: nil,
                    department: nil,
                    specialization: nil,
                    githubUrl: nil,
                    linkedinUrl: nil,
                    poc: nil,
                    description: nil,
                    eventGroups: [],
                    groups: [],
                    lastActive: Date(),
                    updatedAt: Date(),
                    createdAt: Date()
                )
                try await userRepository.createUser(newUser)
                currentUser = newUser
            }

            isAuthenticated = true
            isLoading = false
        } catch {
            isLoading = false
            errorMessage = error.localizedDescription
            showError = true
            throw error
        }
    }

    // MARK: - Password Reset
    
    @MainActor
    func resetPassword(email: String) async throws {
        guard !email.isEmpty else {
            throw AuthError.invalidInput
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            try await Auth.auth().sendPasswordReset(withEmail: email)
            isLoading = false
        } catch {
            isLoading = false
            errorMessage = error.localizedDescription
            showError = true
            throw error
        }
    }
     
    // MARK: - Email Verification (Mock OTP)
    
    private var generatedOTP: String?
    
    @MainActor
    func sendOTP(to email: String) async throws {
        // Generate 6-digit code
        let otp = String(format: "%06d", Int.random(in: 100000...999999))
        self.generatedOTP = otp
        
        print("📧 Generaring OTP for \(email)...")
        
        // Use Real Email Service (Brevo - Confirmed working)
        do {
            try await EmailService.shared.sendOTPViaBrevo(to: email, otp: otp)
            print("✅ OTP sent via Brevo")
        } catch {
            print("❌ Failed to send OTP email: \(error.localizedDescription)")
            // Fallback for development/testing if API fails
            print("⚠️ FALLBACK: Verification Code is \(otp)")
            throw error
        }
    }
    
    func verifyOTP(_ code: String) -> Bool {
        guard let generated = generatedOTP else { return false }
        return code == generated
    }
    
    // MARK: - Sign Out
    
    @MainActor
    func signOut() async throws {
        print("🚪 Signing out...")
        isLoading = true
        let userId = currentUser?.id

        // Presence should never block logout UX.
        if let userId, !userId.isEmpty {
            Task { [weak self] in
                await self?.setRealtimePresence(userId: userId, isOnline: false)
            }
        }

        do {
            // Sign out from Firebase
            try Auth.auth().signOut()
            print("✅ Sign-out successful")
        } catch {
            // Keep UI consistent even if Firebase signOut throws.
            print("❌ Sign-out error: \(error.localizedDescription)")
            errorMessage = error.localizedDescription
            showError = true
            currentUser = nil
            isAuthenticated = false
            isLoading = false
            throw error
        }

        // Explicitly clear user state to ensure immediate UI update.
        currentUser = nil
        isAuthenticated = false
        isLoading = false
    }
    
    // MARK: - User Profile
    
    @MainActor
    private func loadCurrentUser(userId: String) async -> UserModel? {
        print("👤 Loading current user: \(userId)")
        do {
            // Try to fetch user, with a small retry mechanism for newly created users
            var user: UserModel? = nil
            var attempts = 0
            let maxAttempts = 3
            
            while user == nil && attempts < maxAttempts {
                print("📡 Fetch attempt \(attempts + 1)/\(maxAttempts)")
                user = try await userRepository.fetchUser(userId: userId)
                if user == nil {
                    attempts += 1
                    if attempts < maxAttempts {
                        print("⏳ User not found, retrying in 0.5s...")
                        try? await Task.sleep(nanoseconds: 500_000_000) // 0.5 second delay
                    }
                }
            }
            
            if let user = user {
                currentUser = user
                isAuthenticated = true
                NotificationCenter.default.post(name: .userDidLogin, object: nil)
                print("✅ Current user loaded successfully: \(user.name)")
            } else {
                print("❌ Failed to load user after \(maxAttempts) attempts")
                if let repaired = try? await ensureFallbackUserProfile(userId: userId) {
                    currentUser = repaired
                    isAuthenticated = true
                    NotificationCenter.default.post(name: .userDidLogin, object: nil)
                    print("✅ Recovered missing user profile for \(userId)")
                } else {
                    currentUser = nil
                    isAuthenticated = false
                }
            }
            
            // Update last active timestamp without blocking navigation transition.
            if currentUser != nil {
                Task.detached { [db] in
                    try? await db.collection("users").document(userId).updateData([
                        "lastActive": FieldValue.serverTimestamp()
                    ])
                }
                Task { await self.setRealtimePresence(userId: userId, isOnline: true) }
            }
            return currentUser
        } catch {
            print("❌ Error loading user: \(error.localizedDescription)")
            currentUser = nil
            isAuthenticated = false
            return nil
        }
    }

    private func setRealtimePresence(userId: String, isOnline: Bool) async {
        guard !userId.isEmpty else { return }
        let ref = rtdb.child("presence").child(userId)
        if isOnline {
            try? await ref.updateChildValues([
                "isOnline": true,
                "lastSeen": ServerValue.timestamp()
            ])
            try? await ref.onDisconnectSetValue([
                "isOnline": false,
                "lastSeen": ServerValue.timestamp()
            ])
        } else {
            try? await ref.updateChildValues([
                "isOnline": false,
                "lastSeen": ServerValue.timestamp()
            ])
        }
    }

    private func setupPresenceLifecycleObservers() {
        let willResign = NotificationCenter.default.addObserver(
            forName: UIApplication.willResignActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            guard let self = self else { return }
            guard let userId = self.currentUser?.id ?? Auth.auth().currentUser?.uid, !userId.isEmpty else { return }
            Task { await self.setRealtimePresence(userId: userId, isOnline: false) }
        }

        let didBecome = NotificationCenter.default.addObserver(
            forName: UIApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            guard let self = self else { return }
            guard let userId = self.currentUser?.id ?? Auth.auth().currentUser?.uid, !userId.isEmpty else { return }
            Task { await self.setRealtimePresence(userId: userId, isOnline: true) }
        }

        lifecycleObservers = [willResign, didBecome]
    }

    private func ensureFallbackUserProfile(userId: String) async throws -> UserModel {
        if let existing = try await userRepository.fetchUser(userId: userId) {
            return existing
        }

        guard let authUser = Auth.auth().currentUser else {
            throw AuthError.notAuthenticated
        }

        let resolvedEmail = authUser.email ?? ""
        let inferredName = {
            if let displayName = authUser.displayName, !displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return displayName
            }
            if !resolvedEmail.isEmpty, let prefix = resolvedEmail.split(separator: "@").first, !prefix.isEmpty {
                return String(prefix)
            }
            return "ThriveUp User"
        }()

        let fallback = UserModel(
            id: userId,
            name: inferredName,
            email: resolvedEmail,
            profileImageURL: authUser.photoURL?.absoluteString,
            bio: nil,
            techStack: [],
            interests: [],
            userType: "user",
            role: "user",
            phoneNumber: authUser.phoneNumber,
            college: nil,
            university: nil,
            collegeId: nil,
            collegeEmail: resolvedEmail.isEmpty ? nil : resolvedEmail,
            personalEmail: nil,
            isApproved: true,
            isEmailVerified: authUser.isEmailVerified,
            yearOfStudy: nil,
            course: nil,
            department: nil,
            specialization: nil,
            githubUrl: nil,
            linkedinUrl: nil,
            poc: nil,
            description: nil,
            eventGroups: [],
            groups: [],
            clubName: nil,
            clubPhotoURL: nil,
            lastActive: Date(),
            updatedAt: Date(),
            createdAt: Date()
        )

        try await userRepository.createUser(fallback)
        return fallback
    }

    private func authFriendlyMessage(for error: Error) -> String {
        guard let nsError = error as NSError?,
              nsError.domain == AuthErrorDomain,
              let code = AuthErrorCode(rawValue: nsError.code) else {
            return error.localizedDescription
        }

        switch code {
        case .invalidEmail:
            return "Invalid email format."
        case .wrongPassword:
            return "Incorrect password."
        case .userNotFound:
            return "No Firebase Auth account exists for this email."
        case .networkError:
            return "Network error. Check your internet and try again."
        case .tooManyRequests:
            return "Too many attempts. Please wait and try again."
        default:
            return error.localizedDescription
        }
    }
    
    @MainActor
    func updateUserProfile(user: UserModel) async throws {
        try await userRepository.updateUser(user)
        currentUser = user
    }
    
    @MainActor
    func updateProfileImage(imageData: Data) async throws -> String {
        guard let userId = currentUser?.id else {
            throw AuthError.notAuthenticated
        }
        
        isLoading = true
        
        do {
            let imageURL = try await userRepository.updateProfileImage(userId: userId, imageData: imageData)
            
            var updatedUser = currentUser
            updatedUser?.profileImageURL = imageURL
            
            if let updatedUser = updatedUser {
                // We don't necessarily need to call updateUser again here since updateProfileImage handles the DB update
                // But we update our local state
                currentUser = updatedUser
            }
            
            isLoading = false
            return imageURL
        } catch {
            isLoading = false
            throw error
        }
    }
    
    // MARK: - Onboarding
    
    @MainActor
    func completeOnboarding(interests: [String], techStack: [String]) async throws {
        guard let userId = currentUser?.id else {
            throw AuthError.notAuthenticated
        }
        
        isLoading = true
        
        do {
            try await userRepository.updateUserInterests(userId: userId, interests: interests)
            try await userRepository.updateUserTechStack(userId: userId, techStack: techStack)
            
            var updatedUser = currentUser
            updatedUser?.interests = interests
            updatedUser?.techStack = techStack
            currentUser = updatedUser
            
            isLoading = false
        } catch {
            isLoading = false
            throw error
        }
    }
    
    // MARK: - Club Photo Upload (Organizer)
    
    @MainActor
    func uploadClubPhoto(imageData: Data) async throws -> String {
        guard let userId = currentUser?.id else {
            throw AuthError.notAuthenticated
        }
        
        let imageURL = try await userRepository.uploadClubPhoto(userId: userId, imageData: imageData)
        return imageURL
    }
    
    // MARK: - Delete Account
    
    @MainActor
    func deleteAccount() async throws {
        guard let userId = currentUser?.id else {
            throw AuthError.notAuthenticated
        }
        
        isLoading = true
        
        do {
            // Delete user data from Firestore
            try await userRepository.deleteUser(userId: userId)
            
            // Delete Firebase Auth account
            try await Auth.auth().currentUser?.delete()
            
            currentUser = nil
            isAuthenticated = false
            isLoading = false
            
        } catch {
            isLoading = false
            errorMessage = error.localizedDescription
            showError = true
            throw error
        }
    }
}

// MARK: - Auth Errors

enum AuthError: LocalizedError {
    case invalidInput
    case invalidCredential
    case notAuthenticated
    
    var errorDescription: String? {
        switch self {
        case .invalidInput:
            return "Please fill in all required fields"
        case .invalidCredential:
            return "Invalid credentials provided"
        case .notAuthenticated:
            return "User not authenticated"
        }
    }
}
