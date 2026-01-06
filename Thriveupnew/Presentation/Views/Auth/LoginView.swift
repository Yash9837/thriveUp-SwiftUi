//
//  LoginView.swift
//  ThriveUp
//
//  "Quirky & Lively" Premium Design
//  Final Polish - User Specific Matches:
//  - "Welcome Back" Small, "ThriveUp" Big + Big Icon
//  - Email/Password Labels: "Organizer Pill" Style
//  - Buttons: "My Tickets" Black Card Style
//

import SwiftUI
import AuthenticationServices

struct LoginView: View {
    
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var email = ""
    @State private var password = ""
    @State private var showPassword = false
    @State private var showForgotPassword = false
    
    // Animation States
    @State private var animateEntry = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Background
                Color(uiColor: .systemGroupedBackground)
                    .ignoresSafeArea()
                
                // MARK: - Scrollable Content
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 32) {
                        
                        // 1. Header Section
                        VStack(alignment: .leading, spacing: 12) {
                            // Row 1: Welcome Back (Big, Black) + to (Grey)
                            HStack(spacing: 8) {
                                Text("Welcome Back")
                                    .font(.system(size: 28, weight: .heavy))
                                    .foregroundStyle(.black)
                                    .tracking(1)
                                
                                Text("to")
                                    .font(.system(size: 28, weight: .heavy))
                                    .foregroundStyle(.secondary)
                                    .tracking(1)
                            }
                            
                            // Row 2: Icon (Big) + Thriveup (Big)
                            HStack(spacing: 12) {
                                if let appIcon = UIImage(named: "AppIcon") {
                                    Image(uiImage: appIcon)
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 48, height: 48) // Bigger Icon
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                } else {
                                    // Fallback
                                    Image("thriveUpLogo")
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 48, height: 48)
                                        .clipShape(Circle())
                                }
                                
                                Text("ThriveUp")
                                    .font(.system(size: 42, weight: .black)) // Bigger Label
                                    .foregroundStyle(.black)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 24)
                        .padding(.top, 40)
                        
                        // 2. Rectangular Input Card
                        VStack(spacing: 0) {
                            
                            // Email Section
                            VStack(alignment: .leading, spacing: 12) {
                                // "Organizer Title" Style Label (Grey Pill)
                                Text("EMAIL")
                                    .font(.system(size: 11, weight: .heavy))
                                    .tracking(1)
                                    .foregroundStyle(.primary)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Color(uiColor: .systemGray5)) // Rounded Rectangle Grey Thing
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                
                                TextField("Enter your email", text: $email)
                                    .font(.system(size: 18, weight: .semibold))
                                    .textContentType(.emailAddress)
                                    .keyboardType(.emailAddress)
                                    .autocapitalization(.none)
                                    .padding(.leading, 4)
                            }
                            .padding(24) // Good spacing
                            
                            // Dividing Line
                            Divider()
                                .padding(.horizontal, 24) // Margin from left and right
                            
                            // Password Section
                            VStack(alignment: .leading, spacing: 12) {
                                // "Organizer Title" Style Label (Grey Pill)
                                Text("PASSWORD")
                                    .font(.system(size: 11, weight: .heavy))
                                    .tracking(1)
                                    .foregroundStyle(.primary)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Color(uiColor: .systemGray5)) // Rounded Rectangle Grey Thing
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                
                                HStack {
                                    if showPassword {
                                        TextField("Enter password", text: $password)
                                            .font(.system(size: 18, weight: .semibold))
                                            .textContentType(.password)
                                    } else {
                                        SecureField("Enter password", text: $password)
                                            .font(.system(size: 18, weight: .semibold))
                                            .textContentType(.password)
                                    }
                                    
                                    Spacer()
                                    
                                    Button {
                                        showPassword.toggle()
                                    } label: {
                                        Image(systemName: showPassword ? "eye.fill" : "eye.slash.fill")
                                            .font(.system(size: 20))
                                            .foregroundStyle(.black)
                                    }
                                }
                                .padding(.leading, 4)
                                
                                // Forgot Password Button (Styled)
                                HStack {
                                    Spacer()
                                    Button {
                                        showForgotPassword = true
                                    } label: {
                                        HStack(spacing: 6) {
                                            Image(systemName: "questionmark.key.fill")
                                                .font(.system(size: 12))
                                            Text("Forgot Password?")
                                        }
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundStyle(.primary)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 10)
                                        .background(Color(uiColor: .systemGray6))
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                    }
                                }
                                .padding(.top, 8)
                            }
                            .padding(24) // Good spacing
                        }
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 28))
                        .shadow(color: Color.black.opacity(0.05), radius: 15, x: 0, y: 8)
                        .padding(.horizontal, 20)
                        
                        // 3. Sign In Button ("My Tickets" Style from ProfileView)
                        Button {
                            let generator = UIImpactFeedbackGenerator(style: .heavy)
                            generator.impactOccurred()
                            Task {
                                try? await authViewModel.signIn(email: email, password: password)
                            }
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(authViewModel.isLoading ? "SIGNING IN..." : "READY?")
                                        .font(.system(size: 14, weight: .heavy))
                                        .tracking(1)
                                        .foregroundStyle(.white.opacity(0.8))
                                    
                                    Text(authViewModel.isLoading ? "Please wait" : "Sign In")
                                        .font(.system(size: 24, weight: .bold)) // Matched ProfileView size
                                        .foregroundStyle(.white)
                                }
                                
                                Spacer()
                                
                                // Custom Circle Arrow
                                Image(systemName: "arrow.right")
                                    .font(.system(size: 24, weight: .bold))
                                    .foregroundStyle(isFormValid ? .black : .white)
                                    .padding(12)
                                    .background(isFormValid ? Color.thriveOrange : Color.white.opacity(0.2))
                                    .clipShape(Circle())
                            }
                            .padding(24)
                            .background(Color.black)
                            .clipShape(RoundedRectangle(cornerRadius: 32)) // Matched ProfileView corner radius
                            .shadow(color: Color.black.opacity(0.2), radius: 15, x: 0, y: 8)
                        }
                        .padding(.horizontal, 20)
                        .disabled(!isFormValid || authViewModel.isLoading)
                        .opacity(authViewModel.isLoading ? 0.8 : 1)
                        
                        // 4. Separator
                        HStack(spacing: 16) {
                            Rectangle().frame(height: 1).foregroundStyle(.gray.opacity(0.3))
                            Text("or").font(.system(size: 14, weight: .semibold)).foregroundStyle(.secondary)
                            Rectangle().frame(height: 1).foregroundStyle(.gray.opacity(0.3))
                        }
                        .padding(.horizontal, 40)
                        
                        // 5. Apple Sign In
                        SignInWithAppleButton(.signIn) { request in
                            request.requestedScopes = [.fullName, .email]
                        } onCompletion: { result in
                            // Handle Apple Sign In
                        }
                        .signInWithAppleButtonStyle(.black)
                        .frame(height: 56)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .shadow(color: Color.black.opacity(0.1), radius: 5, x: 0, y: 3)
                        .padding(.horizontal, 20)
                        
                        // 6. New Here? Create Account (Grey Card)
                        NavigationLink(destination: SignUpView()) {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("NEW HERE?")
                                        .font(.system(size: 14, weight: .heavy))
                                        .tracking(1)
                                        .foregroundStyle(.black.opacity(0.6))
                                    
                                    Text("Create Account")
                                        .font(.system(size: 24, weight: .bold))
                                        .foregroundStyle(.black)
                                }
                                
                                Spacer()
                                
                                Image(systemName: "arrow.up.right")
                                    .font(.system(size: 24, weight: .bold))
                                    .foregroundStyle(.black)
                                    .padding(12)
                                    .background(Color.black.opacity(0.1))
                                    .clipShape(Circle())
                            }
                            .padding(24)
                            .background(Color(uiColor: .systemGray6))
                            .clipShape(RoundedRectangle(cornerRadius: 32))
                            .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 5)
                            .overlay(RoundedRectangle(cornerRadius: 32).stroke(Color.black.opacity(0.05), lineWidth: 1))
                        }
                        .padding(.horizontal, 20)
                        
                        Space(height: 20)
                    }
                }
            }
            .dismissKeyboardOnTap()
            .sheet(isPresented: $showForgotPassword) {
                ForgotPasswordView()
            }
            .alert("Error", isPresented: $authViewModel.showError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(authViewModel.errorMessage ?? "An error occurred")
            }
        }
    }
    
    private var isFormValid: Bool {
        !email.isEmpty && email.isValidEmail && password.count >= 6
    }
    
    private struct Space: View {
        let height: CGFloat
        var body: some View { Spacer().frame(height: height) }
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
                            Text("Reset").font(.system(size: 20, weight: .black)).foregroundStyle(.secondary).tracking(2)
                            Text("Password").font(.system(size: 42, weight: .black)).foregroundStyle(.primary)
                        }
                        Spacer()
                        Button { dismiss() } label: {
                            Image(systemName: "xmark").font(.system(size: 14, weight: .bold)).foregroundStyle(.secondary)
                                .padding(10).background(Color(uiColor: .secondarySystemBackground)).clipShape(Circle())
                        }
                    }
                    .padding(.horizontal, 24).padding(.top, 24)
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("EMAIL")
                            .font(.system(size: 11, weight: .heavy))
                            .tracking(1)
                            .foregroundStyle(.primary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color(uiColor: .systemGray5))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        
                        TextField("Enter your email", text: $email)
                            .font(.system(size: 18, weight: .medium))
                            .keyboardType(.emailAddress).autocapitalization(.none)
                            .padding(.leading, 4)
                    }
                    .padding(24)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                    .padding(.horizontal, 20)
                    
                    Spacer()
                    
                    Button {
                        Task { try? await authViewModel.resetPassword(email: email); showSuccess = true }
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(authViewModel.isLoading ? "SENDING..." : "READY?")
                                    .font(.system(size: 14, weight: .heavy))
                                    .tracking(1)
                                    .foregroundStyle(.white.opacity(0.8))
                                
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
                        .clipShape(RoundedRectangle(cornerRadius: 32))
                        .shadow(color: Color.black.opacity(0.2), radius: 15, x: 0, y: 8)
                    }
                    .padding(.horizontal, 20).padding(.bottom, 20)
                    .disabled(!email.isValidEmail).opacity(authViewModel.isLoading ? 0.7 : 1)
                }
            }
            .alert("Success!", isPresented: $showSuccess) { Button("OK") { dismiss() } } message: { Text("Check your email.") }
        }
    }
}

#Preview {
    LoginView().environmentObject(AuthViewModel())
}
