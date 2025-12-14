//
//  AuthViewModel.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import Foundation
import FirebaseAuth
import FirebaseFirestore
import AuthenticationServices
import Combine

@MainActor
class AuthViewModel: ObservableObject {
    
    @Published var currentUser: UserModel?
    @Published var isAuthenticated = false
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var showError = false
    
    private let db = Firestore.firestore()
    private let userRepository = UserRepository()
    private var authStateListener: AuthStateDidChangeListenerHandle?
    
    init() {
        setupAuthStateListener()
    }
    
    deinit {
        if let listener = authStateListener {
            Auth.auth().removeStateDidChangeListener(listener)
        }
    }
    
    // MARK: - Auth State Listener
    
    private func setupAuthStateListener() {
        authStateListener = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor [weak self] in
                guard let self = self else { return }
                
                if let user = user {
                    await self.loadCurrentUser(userId: user.uid)
                    self.isAuthenticated = true
                } else {
                    self.currentUser = nil
                    self.isAuthenticated = false
                }
            }
        }
    }
    
    // MARK: - Email/Password Authentication
    
    @MainActor
    func signUp(email: String, password: String, name: String, phoneNumber: String?) async throws {
        guard !email.isEmpty, !password.isEmpty, !name.isEmpty else {
            throw AuthError.invalidInput
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            let result = try await Auth.auth().createUser(withEmail: email, password: password)
            
            // Create user profile in Firestore
            let newUser = UserModel(
                id: result.user.uid,
                name: name,
                email: email,
                profileImageURL: nil,
                bio: nil,
                techStack: [],
                interests: [],
                userType: "user",  // Default to regular user
                role: "user",
                phoneNumber: phoneNumber,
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
            
            // Send email verification
            try await result.user.sendEmailVerification()
            
            currentUser = newUser
            isAuthenticated = true
            isLoading = false
            
        } catch {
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
            let result = try await Auth.auth().signIn(withEmail: email, password: password)
            await loadCurrentUser(userId: result.user.uid)
            
            isAuthenticated = true
            isLoading = false
            
        } catch {
            isLoading = false
            errorMessage = error.localizedDescription
            showError = true
            throw error
        }
    }
    
    // MARK: - Apple Sign In
    
    @MainActor
    func signInWithApple(credential: ASAuthorizationAppleIDCredential) async throws {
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
                rawNonce: ""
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
    
    // MARK: - Sign Out
    
    @MainActor
    func signOut() async throws {
        isLoading = true
        
        do {
            // Sign out from Firebase
            // The auth state listener will automatically clear user data
            try Auth.auth().signOut()
            
            isLoading = false
            
        } catch {
            isLoading = false
            errorMessage = error.localizedDescription
            showError = true
            throw error
        }
    }
    
    // MARK: - User Profile
    
    @MainActor
    private func loadCurrentUser(userId: String) async {
        do {
            currentUser = try await userRepository.fetchUser(userId: userId)
            
            // Update last active timestamp
            if currentUser != nil {
                try? await db.collection("users").document(userId).updateData([
                    "lastActive": FieldValue.serverTimestamp()
                ])
            }
        } catch {
            print("Error loading user: \(error.localizedDescription)")
        }
    }
    
    @MainActor
    func updateUserProfile(user: UserModel) async throws {
        try await userRepository.updateUser(user)
        currentUser = user
    }
    
    @MainActor
    func updateProfileImage(imageData: Data) async throws {
        guard let userId = currentUser?.id else {
            throw AuthError.notAuthenticated
        }
        
        isLoading = true
        
        do {
            let imageURL = try await userRepository.updateProfileImage(userId: userId, imageData: imageData)
            
            var updatedUser = currentUser
            updatedUser?.profileImageURL = imageURL
            
            if let updatedUser = updatedUser {
                try await userRepository.updateUser(updatedUser)
                currentUser = updatedUser
            }
            
            isLoading = false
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
