//
//  GoogleSignInCoordinator.swift
//  ThriveUp
//
//  Programmatic Google Sign-In flow that returns the credentials
//  needed to construct a Firebase OAuth credential.
//
//  ─────────────────────────────────────────────────────────────
//  REQUIRED SETUP (one-time, manual)
//  ─────────────────────────────────────────────────────────────
//
//  1. Add the GoogleSignIn SDK via Swift Package Manager:
//     - File → Add Package Dependencies
//     - URL: https://github.com/google/GoogleSignIn-iOS
//     - Add products: GoogleSignIn, GoogleSignInSwift
//
//  2. Add the URL scheme to Info.plist (CFBundleURLTypes):
//     - Open GoogleService-Info.plist
//     - Copy the value of REVERSED_CLIENT_ID
//     - In your project's Info.plist, add:
//       CFBundleURLTypes → array → dict →
//         CFBundleURLSchemes → array → string = <REVERSED_CLIENT_ID>
//
//  3. Enable Google as a sign-in provider in Firebase Console:
//     Authentication → Sign-in method → Google → Enable
//

import Foundation
import UIKit

#if canImport(GoogleSignIn)
import GoogleSignIn
import FirebaseCore
import Combine
#endif

@MainActor
final class GoogleSignInCoordinator: NSObject, ObservableObject {

    nonisolated let objectWillChange = ObservableObjectPublisher()

    /// Result returned by `signIn()`. Pass these directly to
    /// `AuthViewModel.signInWithGoogle(idToken:accessToken:)`.
    struct Tokens {
        let idToken: String
        let accessToken: String
        let userName: String?
        let userEmail: String?
        let photoURL: URL?
    }

    /// Triggers the Google Sign-In flow using the active client ID
    /// from `GoogleService-Info.plist`. Throws if the SDK isn't
    /// installed or the user cancels.
    func signIn() async throws -> Tokens {
        #if canImport(GoogleSignIn)
        // Configure the SDK on first call (idempotent — safe to call again)
        if GIDSignIn.sharedInstance.configuration == nil {
            guard let clientID = FirebaseApp.app()?.options.clientID else {
                throw GoogleSignInError.missingClientID
            }
            GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: clientID)
        }

        guard let presenting = Self.presentingViewController() else {
            throw GoogleSignInError.noPresenter
        }

        // GoogleSignIn 7+ uses async/await
        let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: presenting)

        guard let idToken = result.user.idToken?.tokenString else {
            throw GoogleSignInError.missingIDToken
        }
        let accessToken = result.user.accessToken.tokenString

        return Tokens(
            idToken: idToken,
            accessToken: accessToken,
            userName: result.user.profile?.name,
            userEmail: result.user.profile?.email,
            photoURL: result.user.profile?.imageURL(withDimension: 200)
        )
        #else
        throw GoogleSignInError.sdkNotInstalled
        #endif
    }

    /// Sign the user out of Google (does not affect Firebase Auth).
    func signOut() {
        #if canImport(GoogleSignIn)
        GIDSignIn.sharedInstance.signOut()
        #endif
    }

    // MARK: - Helpers

    private static func presentingViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
        for scene in scenes {
            if let root = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController {
                return Self.topMost(of: root)
            }
        }
        return nil
    }

    private static func topMost(of viewController: UIViewController) -> UIViewController {
        if let presented = viewController.presentedViewController {
            return topMost(of: presented)
        }
        if let nav = viewController as? UINavigationController, let visible = nav.visibleViewController {
            return topMost(of: visible)
        }
        if let tab = viewController as? UITabBarController, let selected = tab.selectedViewController {
            return topMost(of: selected)
        }
        return viewController
    }
}

// MARK: - Errors

enum GoogleSignInError: LocalizedError {
    case sdkNotInstalled
    case missingClientID
    case noPresenter
    case missingIDToken

    var errorDescription: String? {
        switch self {
        case .sdkNotInstalled:
            return "Google Sign-In SDK isn't installed. Add the GoogleSignIn-iOS package via SPM."
        case .missingClientID:
            return "Google client ID is missing. Make sure GoogleService-Info.plist is in the project."
        case .noPresenter:
            return "Couldn't find a view controller to present the Google sheet from."
        case .missingIDToken:
            return "Google didn't return an ID token. Please try again."
        }
    }
}
