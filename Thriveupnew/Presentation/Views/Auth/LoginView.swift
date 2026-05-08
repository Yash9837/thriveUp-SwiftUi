//
//  LoginView.swift
//  ThriveUp
//
//  Single-page illustrated login screen.
//  Top: custom SwiftUI illustration — celebratory event scene drawn
//       natively (no asset required) with floating ticket, confetti,
//       sparkles, and brand-tinted spotlight.
//  Bottom: white card with capsule inputs, orange CTA, rounded
//          social row, and create-account footer.
//

import SwiftUI
import AuthenticationServices

struct LoginView: View {

    @EnvironmentObject var authViewModel: AuthViewModel

    // MARK: - Form State
    @State private var email = ""
    @State private var password = ""
    @State private var showPassword = false
    @State private var rememberMe = true
    @State private var showForgotPassword = false

    // MARK: - Field Focus
    @FocusState private var focusedField: Field?
    private enum Field { case email, password }

    // MARK: - Animation
    @State private var animateEntry = false

    // Apple Sign-In coordinator
    @StateObject private var appleSignIn = AppleSignInCoordinator()
    // Google Sign-In coordinator
    @StateObject private var googleSignIn = GoogleSignInCoordinator()

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                ZStack(alignment: .top) {
                    Color.white.ignoresSafeArea()

                    VStack(spacing: 0) {
                        // 1. Custom illustration header
                        CampusEventsIllustration(animateEntry: animateEntry)
                            .frame(height: geo.size.height * 0.40)
                            .clipped()

                        // 2. Form card (overlaps illustration via negative offset)
                        formCard
                            .offset(y: -28)
                    }
                    .ignoresSafeArea(.container, edges: .top)
                }
                .frame(width: geo.size.width, height: geo.size.height)
            }
            .ignoresSafeArea(.keyboard, edges: .bottom)
            .dismissKeyboardOnTap()
            .navigationBarHidden(true)
            .sheet(isPresented: $showForgotPassword) {
                ForgotPasswordView()
            }
            .alert("Error", isPresented: $authViewModel.showError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(authViewModel.errorMessage ?? "An error occurred")
            }
            .onAppear {
                withAnimation(.spring(response: 0.7, dampingFraction: 0.85).delay(0.05)) {
                    animateEntry = true
                }
            }
        }
    }

    // MARK: - Form Card

    private var formCard: some View {
        VStack(spacing: 0) {

            heading
                .padding(.top, 24)
                .padding(.horizontal, 24)
                .opacity(animateEntry ? 1 : 0)
                .offset(y: animateEntry ? 0 : 12)

            VStack(spacing: 14) {
                emailField
                passwordField
            }
            .padding(.top, 22)
            .padding(.horizontal, 24)
            .opacity(animateEntry ? 1 : 0)
            .offset(y: animateEntry ? 0 : 12)

            rememberRow
                .padding(.top, 14)
                .padding(.horizontal, 24)
                .opacity(animateEntry ? 1 : 0)

            loginButton
                .padding(.top, 16)
                .padding(.horizontal, 24)
                .opacity(animateEntry ? 1 : 0)
                .offset(y: animateEntry ? 0 : 16)

            orLoginWithDivider
                .padding(.top, 16)
                .padding(.horizontal, 40)
                .opacity(animateEntry ? 1 : 0)

            socialRow
                .padding(.top, 12)
                .padding(.horizontal, 24)
                .opacity(animateEntry ? 1 : 0)
                .offset(y: animateEntry ? 0 : 16)

            Spacer(minLength: 0)

            footer
                .padding(.bottom, 18)
                .opacity(animateEntry ? 1 : 0)
        }
        .frame(maxWidth: .infinity)
        .background(
            RoundedCornerShape(radius: 36, corners: [.topLeft, .topRight])
                .fill(Color.white)
        )
        .shadow(color: Color.black.opacity(0.08), radius: 20, x: 0, y: -6)
    }

    // MARK: - Heading

    private var heading: some View {
        VStack(spacing: 4) {
            Text("Welcome back,")
                .font(.system(size: 24, weight: .heavy))
                .foregroundStyle(.black)

            HStack(spacing: 6) {
                Text("let's")
                    .font(.system(size: 24, weight: .heavy))
                    .foregroundStyle(.black)
                Text("thrive.")
                    .font(.system(size: 24, weight: .heavy))
                    .foregroundStyle(Color.thriveOrange)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
    }

    // MARK: - Inputs

    private var emailField: some View {
        HStack(spacing: 12) {
            Image(systemName: "envelope")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Color.black.opacity(0.55))
                .frame(width: 22)

            TextField("Enter your email", text: $email)
                .font(.system(size: 16, weight: .medium))
                .textContentType(.emailAddress)
                .keyboardType(.emailAddress)
                .autocapitalization(.none)
                .autocorrectionDisabled()
                .focused($focusedField, equals: .email)
                .submitLabel(.next)
                .onSubmit { focusedField = .password }
                .tint(Color.thriveOrange)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .background(Capsule().fill(Color(uiColor: .systemBackground)))
        .overlay(
            Capsule()
                .stroke(focusedField == .email ? Color.thriveOrange.opacity(0.6) : Color.black.opacity(0.10),
                        lineWidth: focusedField == .email ? 1.5 : 1)
        )
        .animation(.easeOut(duration: 0.18), value: focusedField)
    }

    private var passwordField: some View {
        HStack(spacing: 12) {
            Image(systemName: "lock")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Color.black.opacity(0.55))
                .frame(width: 22)

            Group {
                if showPassword {
                    TextField("Enter your password", text: $password)
                        .textContentType(.password)
                } else {
                    SecureField("Enter your password", text: $password)
                        .textContentType(.password)
                }
            }
            .font(.system(size: 16, weight: .medium))
            .focused($focusedField, equals: .password)
            .submitLabel(.go)
            .onSubmit(performSignIn)
            .tint(Color.thriveOrange)

            Button {
                let g = UIImpactFeedbackGenerator(style: .light)
                g.impactOccurred()
                withAnimation(.easeInOut(duration: 0.15)) { showPassword.toggle() }
            } label: {
                Image(systemName: showPassword ? "eye.fill" : "eye.slash.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.black.opacity(0.55))
                    .frame(width: 24, height: 24)
                    .contentTransition(.symbolEffect(.replace))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .background(Capsule().fill(Color(uiColor: .systemBackground)))
        .overlay(
            Capsule()
                .stroke(focusedField == .password ? Color.thriveOrange.opacity(0.6) : Color.black.opacity(0.10),
                        lineWidth: focusedField == .password ? 1.5 : 1)
        )
        .animation(.easeOut(duration: 0.18), value: focusedField)
    }

    // MARK: - Remember Row

    private var rememberRow: some View {
        HStack {
            Button {
                let g = UIImpactFeedbackGenerator(style: .light)
                g.impactOccurred()
                withAnimation(.easeInOut(duration: 0.15)) { rememberMe.toggle() }
            } label: {
                HStack(spacing: 8) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .stroke(rememberMe ? Color.thriveOrange : Color.black.opacity(0.25), lineWidth: 1.5)
                            .background(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .fill(rememberMe ? Color.thriveOrange : Color.clear)
                            )
                            .frame(width: 18, height: 18)

                        if rememberMe {
                            Image(systemName: "checkmark")
                                .font(.system(size: 10, weight: .black))
                                .foregroundStyle(.white)
                        }
                    }

                    Text("Remember me")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.black.opacity(0.7))
                }
            }
            .buttonStyle(.plain)

            Spacer()

            Button {
                let g = UIImpactFeedbackGenerator(style: .light)
                g.impactOccurred()
                showForgotPassword = true
            } label: {
                Text("Forgot password?")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Color.thriveOrange)
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Primary CTA (Orange)

    private var loginButton: some View {
        Button(action: performSignIn) {
            ZStack {
                if authViewModel.isLoading {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .tint(.white)
                } else {
                    Text("Login")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(.white)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: isFormValid
                                ? [Color.thriveOrange, Color.thriveOrange.opacity(0.88)]
                                : [Color.thriveOrange.opacity(0.55), Color.thriveOrange.opacity(0.45)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .shadow(color: Color.thriveOrange.opacity(isFormValid ? 0.35 : 0.15), radius: 14, x: 0, y: 8)
        }
        .buttonStyle(PressableButtonStyle())
        .disabled(!isFormValid || authViewModel.isLoading)
    }

    // MARK: - Divider

    private var orLoginWithDivider: some View {
        HStack(spacing: 12) {
            Rectangle().frame(height: 1).foregroundStyle(Color.black.opacity(0.10))
            Text("Or login with")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.secondary)
            Rectangle().frame(height: 1).foregroundStyle(Color.black.opacity(0.10))
        }
    }

    // MARK: - Social Row (capsule-shaped)

    private var socialRow: some View {
        HStack(spacing: 12) {
            // Apple — regular Button driving a programmatic ASAuthorizationController
            Button {
                let g = UIImpactFeedbackGenerator(style: .light)
                g.impactOccurred()
                startAppleSignIn()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "applelogo")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Color.black)
                    Text("Apple")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color.black)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(socialPillBase)
                .clipShape(Capsule())
            }
            .buttonStyle(PressableButtonStyle())

            // Google
            Button {
                let g = UIImpactFeedbackGenerator(style: .light)
                g.impactOccurred()
                startGoogleSignIn()
            } label: {
                HStack(spacing: 8) {
                    Image("google_icon")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 18, height: 18)
                    Text("Google")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.black)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(socialPillBase)
                .clipShape(Capsule())
            }
            .buttonStyle(PressableButtonStyle())
        }
    }

    private var socialPillBase: some View {
        Capsule()
            .fill(Color.white)
            .overlay(
                Capsule()
                    .stroke(Color.black.opacity(0.12), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.04), radius: 4, x: 0, y: 2)
    }

    // MARK: - Footer

    private var footer: some View {
        NavigationLink(destination: SignUpView()) {
            HStack(spacing: 4) {
                Text("Don’t have an account?")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.secondary)

                Text("Create an account")
                    .font(.system(size: 13, weight: .heavy))
                    .foregroundStyle(Color.thriveOrange)
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Actions

    private func startGoogleSignIn() {
        Task {
            do {
                let tokens = try await googleSignIn.signIn()
                let g = UIImpactFeedbackGenerator(style: .heavy)
                g.impactOccurred()
                try await authViewModel.signInWithGoogle(
                    idToken: tokens.idToken,
                    accessToken: tokens.accessToken,
                    suggestedName: tokens.userName,
                    suggestedEmail: tokens.userEmail,
                    suggestedPhotoURL: tokens.photoURL
                )
            } catch let error as GoogleSignInError {
                #if DEBUG
                print("🔴 Google Sign-In error: \(error)")
                #endif
                authViewModel.errorMessage = error.localizedDescription
                authViewModel.showError = true
            } catch {
                #if DEBUG
                print("🔴 Google→Firebase error: \(error)")
                #endif
                let isAlreadySurfaced = authViewModel.showError
                if !isAlreadySurfaced {
                    let nsError = error as NSError
                    // Common case: user dismissed the Google sheet → silent
                    if nsError.domain == "com.google.GIDSignIn",
                       nsError.code == -5 {  // GIDSignInErrorCode.canceled
                        return
                    }
                    authViewModel.errorMessage = error.localizedDescription
                    authViewModel.showError = true
                }
            }
        }
    }

    private func startAppleSignIn() {
        Task {
            do {
                let (credential, rawNonce) = try await appleSignIn.signIn()
                let g = UIImpactFeedbackGenerator(style: .heavy)
                g.impactOccurred()
                try await authViewModel.signInWithApple(credential: credential, rawNonce: rawNonce)
            } catch let error as ASAuthorizationError {
                #if DEBUG
                print("🔴 Apple Sign-In error: code=\(error.code.rawValue) (\(error.code)) description=\(error.localizedDescription)")
                #endif
                switch error.code {
                case .canceled:
                    // Silent on user cancel
                    break
                case .unknown:
                    authViewModel.errorMessage = "Sign in with Apple isn't configured. Make sure the capability is enabled on the App ID in the developer portal and the provisioning profile is fresh."
                    authViewModel.showError = true
                case .notHandled:
                    authViewModel.errorMessage = "Apple couldn't process the request. Sign in to iCloud in Settings and try again."
                    authViewModel.showError = true
                case .failed:
                    authViewModel.errorMessage = "Apple Sign-In failed. Please try again."
                    authViewModel.showError = true
                default:
                    authViewModel.errorMessage = error.localizedDescription
                    authViewModel.showError = true
                }
            } catch {
                #if DEBUG
                print("🔴 Apple→Firebase error: \(error)")
                #endif
                let isAlreadySurfaced = authViewModel.showError
                if !isAlreadySurfaced {
                    authViewModel.errorMessage = error.localizedDescription
                    authViewModel.showError = true
                }
            }
        }
    }

    private func performSignIn() {
        guard isFormValid else { return }
        let generator = UIImpactFeedbackGenerator(style: .heavy)
        generator.impactOccurred()
        focusedField = nil
        Task {
            try? await authViewModel.signIn(email: email, password: password)
        }
    }

    private var isFormValid: Bool {
        !email.isEmpty && email.isValidEmail && password.count >= 6
    }
}

// MARK: - Custom Doodle Illustration
//
// Hand-drawn whiteboard / scribble style — no asset required.
// Heavy hand-lettered text + sketchy ink lines + line-art SF Symbols
// arranged like a live-illustration board. Only two brand colors:
// thriveOrange + black, on white.

private struct CampusEventsIllustration: View {
    let animateEntry: Bool
    @State private var bob = false

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            ZStack {
                // Clean white base
                Color.white

                // Very subtle warm wash — barely-there
                RadialGradient(
                    colors: [Color.thriveOrange.opacity(0.06), .clear],
                    center: .center,
                    startRadius: 30,
                    endRadius: w * 0.55
                )

                // Background scribble flourishes (Canvas)
                BackgroundScribbles()

                // ─────────── TOP TIER ───────────

                // "HEY!" hand-lettered orange (top-left)
                handLettered("HEY!", size: 26, color: .thriveOrange, weight: .black)
                    .rotationEffect(.degrees(-12))
                    .position(x: w * 0.13, y: h * 0.11)
                    .offset(y: bob ? -2 : 2)

                // Tiny double underline beneath HEY!
                SketchyUnderline(amplitude: 1.2, frequency: 6)
                    .stroke(Color.thriveOrange, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    .frame(width: 38, height: 6)
                    .rotationEffect(.degrees(-8))
                    .position(x: w * 0.13, y: h * 0.16)

                // Bursting sparkle (top middle-left)
                StarburstMarkShape(points: 8)
                    .stroke(Color.black, style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
                    .frame(width: 22, height: 22)
                    .rotationEffect(.degrees(15))
                    .position(x: w * 0.30, y: h * 0.11)

                // "JOIN THE VIBE" stack (top-right)
                VStack(alignment: .leading, spacing: -2) {
                    Text("JOIN THE")
                        .font(.system(size: 11, weight: .heavy))
                        .tracking(1.4)
                        .foregroundStyle(.black)
                    Text("VIBE")
                        .font(.system(size: 22, weight: .black))
                        .tracking(-0.5)
                        .foregroundStyle(Color.thriveOrange)
                }
                .rotationEffect(.degrees(8))
                .position(x: w * 0.83, y: h * 0.13)
                .offset(y: bob ? 2 : -2)

                // Curved sketchy arrow from "HEY!" pointing toward center
                SketchyArrowShape(
                    start: CGPoint(x: w * 0.22, y: h * 0.18),
                    end: CGPoint(x: w * 0.34, y: h * 0.36),
                    bow: 18
                )
                .stroke(Color.black, style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
                .opacity(0.85)

                // Curved sketchy arrow from "VIBE" pointing toward center
                SketchyArrowShape(
                    start: CGPoint(x: w * 0.78, y: h * 0.22),
                    end: CGPoint(x: w * 0.66, y: h * 0.38),
                    bow: -18
                )
                .stroke(Color.thriveOrange, style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
                .opacity(0.85)

                // ─────────── CENTER (FOCAL POINT) ───────────

                // Sketchy oval around the wordmark
                SketchyOvalShape(jitter: 3.5, seed: 42, steps: 90)
                    .stroke(Color.thriveOrange,
                            style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round))
                    .frame(width: w * 0.78, height: h * 0.36)
                    .position(x: w * 0.5, y: h * 0.50)

                // Inner ghost oval — gives a "double scribble" hand feel
                SketchyOvalShape(jitter: 4, seed: 17, steps: 90)
                    .stroke(Color.thriveOrange.opacity(0.35),
                            style: StrokeStyle(lineWidth: 1.4, lineCap: .round, lineJoin: .round))
                    .frame(width: w * 0.74, height: h * 0.32)
                    .position(x: w * 0.5, y: h * 0.50)

                // Wordmark + subtitle
                VStack(spacing: 2) {
                    Text("ThriveUp")
                        .font(.system(size: 42, weight: .black))
                        .foregroundStyle(.black)
                        .tracking(-1)

                    HStack(spacing: 5) {
                        Image(systemName: "sparkle")
                            .font(.system(size: 9, weight: .black))
                            .foregroundStyle(Color.thriveOrange)
                        Text("LIVE CAMPUS EVENTS")
                            .font(.system(size: 10, weight: .heavy))
                            .tracking(2)
                            .foregroundStyle(Color.thriveOrange)
                        Image(systemName: "sparkle")
                            .font(.system(size: 9, weight: .black))
                            .foregroundStyle(Color.thriveOrange)
                    }
                }
                .position(x: w * 0.5, y: h * 0.50)
                .scaleEffect(animateEntry ? 1 : 0.92)

                // ─────────── MID TIER ───────────

                // Ticket doodle + EVENTS caption (left)
                doodleStack(symbol: "ticket", caption: "EVENTS", color: .black, symbolSize: 26)
                    .rotationEffect(.degrees(-10))
                    .position(x: w * 0.10, y: h * 0.40)
                    .offset(y: bob ? -3 : 3)

                // Lightbulb + IDEAS caption (right)
                doodleStack(symbol: "lightbulb", caption: "IDEAS!", color: .thriveOrange, symbolSize: 24)
                    .rotationEffect(.degrees(10))
                    .position(x: w * 0.90, y: h * 0.40)
                    .offset(y: bob ? 3 : -3)

                // Music note doodle (mid-left)
                Image(systemName: "music.note")
                    .font(.system(size: 22, weight: .heavy))
                    .foregroundStyle(.black)
                    .rotationEffect(.degrees(-14))
                    .position(x: w * 0.08, y: h * 0.66)
                    .offset(y: bob ? 4 : -4)

                // Calendar doodle (mid-right)
                Image(systemName: "calendar")
                    .font(.system(size: 22, weight: .regular))
                    .foregroundStyle(.black)
                    .rotationEffect(.degrees(-6))
                    .position(x: w * 0.92, y: h * 0.66)
                    .offset(y: bob ? -4 : 4)

                // ─────────── BOTTOM TIER ───────────

                // "LET'S" + "GO!" stack (bottom-left)
                VStack(alignment: .leading, spacing: -4) {
                    Text("LET'S")
                        .font(.system(size: 12, weight: .heavy))
                        .tracking(1.2)
                        .foregroundStyle(.black)
                    Text("GO!")
                        .font(.system(size: 26, weight: .black))
                        .foregroundStyle(Color.thriveOrange)
                }
                .rotationEffect(.degrees(-9))
                .position(x: w * 0.18, y: h * 0.86)

                // Coffee doodle
                Image(systemName: "cup.and.saucer")
                    .font(.system(size: 18, weight: .regular))
                    .foregroundStyle(.black)
                    .rotationEffect(.degrees(-12))
                    .position(x: w * 0.40, y: h * 0.85)
                    .offset(y: bob ? 3 : -3)

                // Heart in sketchy circle
                ZStack {
                    SketchyOvalShape(jitter: 2, seed: 7, steps: 50)
                        .stroke(Color.thriveOrange,
                                style: StrokeStyle(lineWidth: 1.4, lineCap: .round, lineJoin: .round))
                        .frame(width: 30, height: 30)
                    Image(systemName: "heart.fill")
                        .font(.system(size: 12, weight: .black))
                        .foregroundStyle(Color.thriveOrange)
                }
                .position(x: w * 0.55, y: h * 0.86)
                .offset(y: bob ? -2 : 2)

                // "LIVE!" starburst (bottom-right)
                ZStack {
                    StarburstShape(points: 12, innerRatio: 0.65)
                        .fill(Color.thriveOrange)
                        .frame(width: 64, height: 50)
                    Text("LIVE!")
                        .font(.system(size: 13, weight: .black))
                        .tracking(0.5)
                        .foregroundStyle(.white)
                        .rotationEffect(.degrees(-8))
                }
                .rotationEffect(.degrees(8))
                .position(x: w * 0.84, y: h * 0.86)
                .offset(y: bob ? 2 : -2)

                // Confetti dots scattered everywhere
                confettiLayer(in: CGSize(width: w, height: h))
            }
            .opacity(animateEntry ? 1 : 0)
            .onAppear {
                withAnimation(.easeInOut(duration: 3.2).repeatForever(autoreverses: true)) {
                    bob = true
                }
            }
        }
    }

    // MARK: - Subcomponents

    private func handLettered(_ text: String, size: CGFloat, color: Color, weight: Font.Weight) -> some View {
        Text(text)
            .font(.system(size: size, weight: weight))
            .tracking(-0.5)
            .foregroundStyle(color)
    }

    private func doodleStack(symbol: String, caption: String, color: Color, symbolSize: CGFloat) -> some View {
        VStack(spacing: 4) {
            Image(systemName: symbol)
                .font(.system(size: symbolSize, weight: .regular))
                .foregroundStyle(color)
            ZStack {
                Text(caption)
                    .font(.system(size: 10, weight: .heavy))
                    .tracking(1.4)
                    .foregroundStyle(color)
            }
            // Sketchy underline beneath caption
            SketchyUnderline(amplitude: 1.0, frequency: 5)
                .stroke(color, style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
                .frame(width: 40, height: 4)
        }
    }

    private func confettiLayer(in size: CGSize) -> some View {
        // (xRatio, yRatio, color, diameter, isOrange dash?)
        let dots: [(CGFloat, CGFloat, Color, CGFloat)] = [
            (0.05, 0.30, Color.thriveOrange, 5),
            (0.30, 0.28, Color.black, 3),
            (0.42, 0.22, Color.thriveOrange, 4),
            (0.58, 0.20, Color.black, 3),
            (0.70, 0.30, Color.thriveOrange.opacity(0.6), 4),
            (0.95, 0.40, Color.thriveOrange, 5),
            (0.04, 0.55, Color.thriveOrange.opacity(0.7), 4),
            (0.96, 0.55, Color.black, 3),
            (0.30, 0.55, Color.thriveOrange, 3),
            (0.70, 0.55, Color.black.opacity(0.6), 3),
            (0.07, 0.78, Color.thriveOrange, 4),
            (0.96, 0.78, Color.thriveOrange.opacity(0.5), 4),
            (0.32, 0.95, Color.black, 3),
            (0.68, 0.94, Color.thriveOrange, 4),
            (0.50, 0.04, Color.thriveOrange, 3),
            (0.46, 0.96, Color.thriveOrange.opacity(0.7), 3)
        ]
        // Small orange dashes for extra doodle texture
        let dashes: [(CGFloat, CGFloat, Double)] = [
            (0.20, 0.30, 35),
            (0.78, 0.30, -35),
            (0.18, 0.78, -25),
            (0.80, 0.78, 30)
        ]

        return ZStack {
            ForEach(0..<dots.count, id: \.self) { i in
                let d = dots[i]
                Circle()
                    .fill(d.2)
                    .frame(width: d.3, height: d.3)
                    .position(x: size.width * d.0, y: size.height * d.1)
                    .offset(y: bob ? -1.5 : 1.5)
            }
            ForEach(0..<dashes.count, id: \.self) { i in
                let d = dashes[i]
                Capsule()
                    .fill(Color.thriveOrange)
                    .frame(width: 10, height: 2.5)
                    .rotationEffect(.degrees(d.2))
                    .position(x: size.width * d.0, y: size.height * d.1)
            }
        }
    }
}

// MARK: - Background Scribbles (Canvas)

private struct BackgroundScribbles: View {
    var body: some View {
        Canvas { ctx, size in
            // Faint baseline scribble at the bottom (like an underline)
            var baseline = Path()
            let y = size.height * 0.95
            baseline.move(to: CGPoint(x: size.width * 0.06, y: y))
            for i in 0...30 {
                let t = CGFloat(i) / 30
                let x = size.width * 0.06 + (size.width * 0.88) * t
                let wob = sin(Double(t) * 18) * 1.4
                baseline.addLine(to: CGPoint(x: x, y: y + CGFloat(wob)))
            }
            ctx.stroke(
                baseline,
                with: .color(Color.black.opacity(0.08)),
                style: StrokeStyle(lineWidth: 1, lineCap: .round)
            )

            // Tiny corner squiggles
            let corners: [(CGPoint, Double)] = [
                (CGPoint(x: size.width * 0.06, y: size.height * 0.06), 0),
                (CGPoint(x: size.width * 0.94, y: size.height * 0.06), .pi),
                (CGPoint(x: size.width * 0.50, y: size.height * 0.08), 0)
            ]
            for c in corners {
                var p = Path()
                p.move(to: c.0)
                for i in 0...10 {
                    let t = Double(i) / 10
                    let dx = cos(c.1) * CGFloat(t) * 16
                    let wob = sin(t * 12) * 2
                    p.addLine(to: CGPoint(x: c.0.x + dx, y: c.0.y + CGFloat(wob)))
                }
                ctx.stroke(
                    p,
                    with: .color(Color.thriveOrange.opacity(0.35)),
                    style: StrokeStyle(lineWidth: 1.2, lineCap: .round)
                )
            }
        }
    }
}

// MARK: - Sketchy Shape Helpers

/// Imperfect oval — uses pseudo-random sin-based jitter to look hand-drawn.
private struct SketchyOvalShape: Shape {
    var jitter: CGFloat = 4
    var seed: Double = 0
    var steps: Int = 80

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let cx = rect.midX
        let cy = rect.midY
        let rx = rect.width / 2
        let ry = rect.height / 2

        for i in 0...steps {
            let t = Double(i) / Double(steps)
            let angle = t * 2 * .pi
            let jx = sin(t * 11 + seed) * Double(jitter)
            let jy = cos(t * 13 + seed * 1.3) * Double(jitter)
            let x = cx + CGFloat(cos(angle) * (Double(rx) + jx))
            let y = cy + CGFloat(sin(angle) * (Double(ry) + jy))
            if i == 0 {
                path.move(to: CGPoint(x: x, y: y))
            } else {
                path.addLine(to: CGPoint(x: x, y: y))
            }
        }
        return path
    }
}

/// Sketchy curved arrow with arrowhead at end.
private struct SketchyArrowShape: Shape {
    var start: CGPoint
    var end: CGPoint
    var bow: CGFloat = 20  // how much the curve bends; positive = right, negative = left

    func path(in rect: CGRect) -> Path {
        var path = Path()

        let mid = CGPoint(
            x: (start.x + end.x) / 2 + bow,
            y: (start.y + end.y) / 2 - abs(bow) * 0.4
        )
        path.move(to: start)
        path.addQuadCurve(to: end, control: mid)

        // Arrowhead
        let dx = end.x - mid.x
        let dy = end.y - mid.y
        let angle = atan2(dy, dx)
        let arrowLength: CGFloat = 9
        let spread: CGFloat = 0.55

        let p1 = CGPoint(
            x: end.x - cos(angle - spread) * arrowLength,
            y: end.y - sin(angle - spread) * arrowLength
        )
        let p2 = CGPoint(
            x: end.x - cos(angle + spread) * arrowLength,
            y: end.y - sin(angle + spread) * arrowLength
        )
        path.move(to: end)
        path.addLine(to: p1)
        path.move(to: end)
        path.addLine(to: p2)

        return path
    }
}

/// Wavy underline.
private struct SketchyUnderline: Shape {
    var amplitude: CGFloat = 1.5
    var frequency: Double = 6

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let steps = 30
        path.move(to: CGPoint(x: 0, y: rect.midY))
        for i in 1...steps {
            let t = Double(i) / Double(steps)
            let x = rect.width * CGFloat(t)
            let y = rect.midY + CGFloat(sin(t * frequency * .pi)) * amplitude
            path.addLine(to: CGPoint(x: x, y: y))
        }
        return path
    }
}

/// Filled starburst (for "LIVE!" badge).
private struct StarburstShape: Shape {
    var points: Int = 10
    var innerRatio: CGFloat = 0.6

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let cx = rect.midX
        let cy = rect.midY
        let outerRX = rect.width / 2
        let outerRY = rect.height / 2
        let innerRX = outerRX * innerRatio
        let innerRY = outerRY * innerRatio

        for i in 0..<(points * 2) {
            let angle = Double(i) * .pi / Double(points) - .pi / 2
            let isOuter = i % 2 == 0
            let rx = isOuter ? outerRX : innerRX
            let ry = isOuter ? outerRY : innerRY
            let x = cx + CGFloat(cos(angle)) * rx
            let y = cy + CGFloat(sin(angle)) * ry
            if i == 0 {
                path.move(to: CGPoint(x: x, y: y))
            } else {
                path.addLine(to: CGPoint(x: x, y: y))
            }
        }
        path.closeSubpath()
        return path
    }
}

/// Stroked starburst "spark" mark — used as a small decorative element.
private struct StarburstMarkShape: Shape {
    var points: Int = 8

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let cx = rect.midX
        let cy = rect.midY
        let r = min(rect.width, rect.height) / 2
        for i in 0..<points {
            let angle = Double(i) * 2 * .pi / Double(points)
            let dx = CGFloat(cos(angle)) * r
            let dy = CGFloat(sin(angle)) * r
            path.move(to: CGPoint(x: cx, y: cy))
            path.addLine(to: CGPoint(x: cx + dx, y: cy + dy))
        }
        return path
    }
}

// MARK: - Pressable Button Style

private struct PressableButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.easeOut(duration: 0.18), value: configuration.isPressed)
    }
}

// MARK: - Rounded Top Corners Shape

private struct RoundedCornerShape: Shape {
    var radius: CGFloat = 24
    var corners: UIRectCorner = .allCorners

    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}

// MARK: - Forgot Password View (Consistent Style)

struct ForgotPasswordView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var email = ""
    @State private var showSuccess = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color(uiColor: .systemGroupedBackground).ignoresSafeArea()

                VStack(spacing: 24) {
                    HStack {
                        VStack(alignment: .leading, spacing: -5) {
                            Text("Reset")
                                .font(.system(size: 20, weight: .black))
                                .foregroundStyle(.secondary)
                                .tracking(2)
                            Text("Password")
                                .font(.system(size: 42, weight: .black))
                                .foregroundStyle(.primary)
                        }
                        Spacer()
                        Button { dismiss() } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.secondary)
                                .padding(10)
                                .background(Color(uiColor: .secondarySystemBackground))
                                .clipShape(Circle())
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 24)

                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 6) {
                            Image(systemName: "envelope.fill")
                                .font(.system(size: 9, weight: .black))
                            Text("EMAIL")
                                .font(.system(size: 11, weight: .heavy))
                                .tracking(1)
                        }
                        .foregroundStyle(.primary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color(uiColor: .systemGray5))
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                        TextField("Enter your email", text: $email)
                            .font(.system(size: 18, weight: .medium))
                            .keyboardType(.emailAddress)
                            .autocapitalization(.none)
                            .padding(.leading, 4)
                    }
                    .padding(24)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .padding(.horizontal, 20)

                    Spacer()

                    Button {
                        Task {
                            try? await authViewModel.resetPassword(email: email)
                            showSuccess = true
                        }
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(authViewModel.isLoading ? "SENDING…" : "READY?")
                                    .font(.system(size: 14, weight: .heavy))
                                    .tracking(1)
                                    .foregroundStyle(Color.white.opacity(0.8))

                                Text("Reset Password")
                                    .font(.system(size: 24, weight: .bold))
                                    .foregroundStyle(.white)
                            }

                            Spacer()

                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 24, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(12)
                                .background(Color.white.opacity(0.2))
                                .clipShape(Circle())
                        }
                        .padding(24)
                        .background(Color.black)
                        .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
                        .shadow(color: Color.black.opacity(0.2), radius: 15, x: 0, y: 8)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 20)
                    .disabled(!email.isValidEmail)
                    .opacity(authViewModel.isLoading ? 0.7 : 1)
                }
            }
            .alert("Success!", isPresented: $showSuccess) {
                Button("OK") { dismiss() }
            } message: {
                Text("Check your email.")
            }
        }
    }
}

#Preview {
    LoginView().environmentObject(AuthViewModel())
}
