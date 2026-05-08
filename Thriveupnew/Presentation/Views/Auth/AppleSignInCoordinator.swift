//
//  AppleSignInCoordinator.swift
//  ThriveUp
//
//  Programmatic Sign in with Apple coordinator. Replaces the
//  SignInWithAppleButton + .blendMode(.destinationOver) overlay
//  trick (which is unreliable across iOS versions).
//
//  Generates a cryptographic nonce, presents the native Apple sheet
//  via ASAuthorizationController, and returns the credential plus
//  the raw nonce so AuthViewModel can hand them to Firebase.
//

import Foundation
import AuthenticationServices
import CryptoKit
import UIKit
import Combine

@MainActor
final class AppleSignInCoordinator: NSObject, ObservableObject {

    // Explicit publisher — required because we have no @Published properties
    // and Swift can't auto-synthesize ObservableObject conformance without one.
    nonisolated let objectWillChange = ObservableObjectPublisher()

    private var continuation: CheckedContinuation<(ASAuthorizationAppleIDCredential, String), Error>?
    private var currentNonce: String?
    // Keep a strong reference to the controller and delegate while the sheet is presented
    private var controller: ASAuthorizationController?
    private var delegateBox: DelegateBox?

    // MARK: - Public API

    /// Presents the native Sign in with Apple sheet and returns
    /// a fresh credential bound to a freshly-generated nonce.
    func signIn() async throws -> (ASAuthorizationAppleIDCredential, String) {
        let nonce = Self.randomNonceString()
        currentNonce = nonce

        let request = ASAuthorizationAppleIDProvider().createRequest()
        request.requestedScopes = [.fullName, .email]
        request.nonce = Self.sha256(nonce)

        let controller = ASAuthorizationController(authorizationRequests: [request])
        let delegateBox = DelegateBox(coordinator: self)
        self.controller = controller
        self.delegateBox = delegateBox
        controller.delegate = delegateBox
        controller.presentationContextProvider = delegateBox

        return try await withCheckedThrowingContinuation { continuation in
            self.continuation = continuation
            controller.performRequests()
        }
    }

    // MARK: - Internal completion (called by delegate)

    fileprivate func didComplete(with authorization: ASAuthorization) {
        defer { cleanup() }
        guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential else {
            continuation?.resume(throwing: AppleSignInError.invalidCredential)
            return
        }
        guard let nonce = currentNonce else {
            continuation?.resume(throwing: AppleSignInError.missingNonce)
            return
        }
        continuation?.resume(returning: (credential, nonce))
    }

    fileprivate func didFail(with error: Error) {
        defer { cleanup() }
        continuation?.resume(throwing: error)
    }

    /// Standalone helper so the delegate doesn't need to call back into the
    /// @MainActor-isolated coordinator (compatible with iOS 16).
    fileprivate static func keyWindow() -> ASPresentationAnchor {
        let scenes = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
        for scene in scenes {
            if let window = scene.windows.first(where: { $0.isKeyWindow }) {
                return window
            }
        }
        return scenes.flatMap { $0.windows }.first ?? ASPresentationAnchor()
    }

    private func cleanup() {
        continuation = nil
        currentNonce = nil
        controller = nil
        delegateBox = nil
    }

    // MARK: - Crypto helpers (Apple → Firebase replay-attack protection)

    private static func randomNonceString(length: Int = 32) -> String {
        precondition(length > 0)
        let charset: [Character] = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
        var result = ""
        var remainingLength = length

        while remainingLength > 0 {
            let randoms: [UInt8] = (0..<16).map { _ in
                var random: UInt8 = 0
                let status = SecRandomCopyBytes(kSecRandomDefault, 1, &random)
                if status != errSecSuccess {
                    fatalError("Unable to generate nonce. SecRandomCopyBytes returned \(status)")
                }
                return random
            }
            randoms.forEach { random in
                if remainingLength == 0 { return }
                if random < charset.count {
                    result.append(charset[Int(random)])
                    remainingLength -= 1
                }
            }
        }
        return result
    }

    private static func sha256(_ input: String) -> String {
        let inputData = Data(input.utf8)
        let hashed = SHA256.hash(data: inputData)
        return hashed.compactMap { String(format: "%02x", $0) }.joined()
    }
}

// MARK: - Delegate box (because ObservableObject + NSObject delegate combos can leak)

private final class DelegateBox: NSObject, ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding {
    weak var coordinator: AppleSignInCoordinator?

    init(coordinator: AppleSignInCoordinator) {
        self.coordinator = coordinator
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
        Task { @MainActor in
            coordinator?.didComplete(with: authorization)
        }
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        Task { @MainActor in
            coordinator?.didFail(with: error)
        }
    }

    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        // AuthenticationServices invokes this on the main thread already.
        // Use the static helper so we don't have to hop @MainActor isolation.
        return AppleSignInCoordinator.keyWindow()
    }
}

// MARK: - Errors

enum AppleSignInError: LocalizedError {
    case invalidCredential
    case missingNonce

    var errorDescription: String? {
        switch self {
        case .invalidCredential: return "Apple Sign-In returned an invalid credential."
        case .missingNonce: return "Apple Sign-In nonce was missing. Please try again."
        }
    }
}
