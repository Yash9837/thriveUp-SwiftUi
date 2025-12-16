//
//  SignUpView.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import SwiftUI
import AuthenticationServices

struct SignUpView: View {
    
    @EnvironmentObject var authViewModel: AuthViewModel
    @Environment(\.dismiss) var dismiss
    
    // Step 1: Basic Info
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var showPassword = false
    @State private var showConfirmPassword = false
    
    // Step 2: Contact & Profile
    @State private var phoneNumber = ""
    @State private var college = ""
    @State private var description = ""
    @State private var githubUrl = ""
    @State private var linkedinUrl = ""
    @State private var profileImage: UIImage?
    @State private var showImagePicker = false
    
    // Computed college_id from email
    private var collegeId: String {
        guard email.contains("@") else { return "" }
        let domain = email.split(separator: "@").last?.description ?? ""
        // Extract college_id from domain (e.g., "srmist" from "srmist.edu.in")
        let parts = domain.split(separator: ".")
        return parts.first?.description ?? ""
    }
    
    // Step 3: Interests & Tech Stack (Optional)
    @State private var selectedInterests: [String] = []
    @State private var selectedTechStack: [String] = []
    
    @State private var agreedToTerms = false
    @State private var showTerms = false
    @State private var currentStep = 1
    
    let topColleges = [
        "SRM Institute of Science and Technology",
        "Vellore Institute of Technology (VIT)",
        "Birla Institute of Technology and Science (BITS Pilani)",
        "Manipal Institute of Technology",
        "Amity University",
        "Lovely Professional University (LPU)"
    ]
    
    let availableInterests = ["Cultural", "Fun and Entertainment", "Hackathons", "Tech and Innovation", "Sports", "Education", "Social Impact"]
    let availableTechStack = ["Backend", "Frontend", "Data Science", "UI/UX", "Mobile Dev", "DevOps", "AI/ML", "Blockchain"]
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header
                VStack(spacing: 12) {
                    Image(systemName: "person.crop.circle.badge.plus")
                        .font(.system(size: 60))
                        .foregroundColor(.brandPrimary)
                    
                    Text("Create Account")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text(stepTitle)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding(.top, 20)
                
                // Progress Indicator
                HStack(spacing: 8) {
                    ForEach(1...3, id: \.self) { step in
                        Rectangle()
                            .fill(step <= currentStep ? Color.brandPrimary : Color.gray.opacity(0.3))
                            .frame(height: 4)
                            .cornerRadius(2)
                    }
                }
                .padding(.horizontal)
                
                // Form Content Based on Step
                Group {
                    switch currentStep {
                    case 1:
                        step1BasicInfo
                    case 2:
                        step2ContactProfile
                    case 3:
                        step3InterestsTech
                    default:
                        EmptyView()
                    }
                }
                
                // Navigation Buttons
                HStack(spacing: 12) {
                    if currentStep > 1 {
                        Button {
                            withAnimation {
                                currentStep -= 1
                            }
                        } label: {
                            Text("Back")
                                .fontWeight(.semibold)
                                .frame(maxWidth: .infinity)
                                .frame(height: 50)
                                .background(Color.gray.opacity(0.2))
                                .foregroundColor(.primary)
                                .cornerRadius(12)
                        }
                    }
                    
                    Button {
                        if currentStep < 3 {
                            withAnimation {
                                currentStep += 1
                            }
                        } else {
                            Task {
                                do {
                                    try await authViewModel.signUp(
                                        email: email,
                                        password: password,
                                        name: name,
                                        phoneNumber: phoneNumber,
                                        college: college,
                                        collegeId: collegeId,
                                        description: description.isEmpty ? nil : description,
                                        githubUrl: githubUrl.isEmpty ? nil : githubUrl,
                                        linkedinUrl: linkedinUrl.isEmpty ? nil : linkedinUrl,
                                        interests: selectedInterests,
                                        techStack: selectedTechStack,
                                        profileImage: profileImage
                                    )
                                } catch {
                                    // Error is handled by AuthViewModel's showError flag
                                    print("Sign-up error: \(error.localizedDescription)")
                                }
                            }
                        }
                    } label: {
                        if authViewModel.isLoading {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        } else {
                            Text(currentStep < 3 ? "Next" : "Sign Up")
                                .fontWeight(.semibold)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(isStepValid ? Color.brandPrimary : Color.gray)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                    .disabled(!isStepValid || authViewModel.isLoading)
                }
                
                if currentStep == 1 {
                    // Divider
                    HStack {
                        Rectangle()
                            .frame(height: 1)
                            .foregroundColor(.secondary.opacity(0.3))
                        
                        Text("OR")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Rectangle()
                            .frame(height: 1)
                            .foregroundColor(.secondary.opacity(0.3))
                    }
                    .padding(.vertical, 8)
                    
                    // Apple Sign In
                    SignInWithAppleButton(.signUp) { request in
                        request.requestedScopes = [.fullName, .email]
                    } onCompletion: { result in
                        switch result {
                        case .success(let authorization):
                            if let credential = authorization.credential as? ASAuthorizationAppleIDCredential {
                                Task {
                                    try? await authViewModel.signInWithApple(credential: credential)
                                }
                            }
                        case .failure(let error):
                            print("Apple Sign In failed: \(error.localizedDescription)")
                        }
                    }
                    .signInWithAppleButtonStyle(.black)
                    .frame(height: 50)
                    .cornerRadius(12)
                    
                    // Sign In Link
                    HStack {
                        Text("Already have an account?")
                            .foregroundColor(.secondary)
                        
                        Button {
                            dismiss()
                        } label: {
                            Text("Sign In")
                                .fontWeight(.semibold)
                                .foregroundColor(.brandPrimary)
                        }
                    }
                    .font(.subheadline)
                }
                
                Spacer(minLength: 20)
            }
            .padding(.horizontal, 24)
        }
        .dismissKeyboardOnTap()
        .alert("Error", isPresented: $authViewModel.showError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(authViewModel.errorMessage ?? "An error occurred")
        }
        .sheet(isPresented: $showTerms) {
            TermsAndConditionsView()
        }
        .sheet(isPresented: $showImagePicker) {
            ImagePicker(image: $profileImage)
        }
        .navigationBarBackButtonHidden(false)
    }
    
    // MARK: - Step Views
    
    private var step1BasicInfo: some View {
        VStack(spacing: 16) {
            // Name Field
            VStack(alignment: .leading, spacing: 8) {
                Text("Full Name *")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                TextField("Enter your full name", text: $name)
                    .textFieldStyle(CustomTextFieldStyle())
                    .textContentType(.name)
            }
            
            // Email Field
            VStack(alignment: .leading, spacing: 8) {
                Text("College Email *")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                TextField("Enter your college email (e.g., yg1355@srmist.edu.in)", text: $email)
                    .textFieldStyle(CustomTextFieldStyle())
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .autocapitalization(.none)
                
                if !email.isEmpty && !isCollegeEmail(email) {
                    Text("Please use your college email address (.edu, .ac, or college domain)")
                        .font(.caption)
                        .foregroundColor(.red)
                }
                
                if !email.isEmpty && isCollegeEmail(email) && !collegeId.isEmpty {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                        Text("College ID: \(collegeId)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            
            // Password Field
            VStack(alignment: .leading, spacing: 8) {
                Text("Password *")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                HStack {
                    if showPassword {
                        TextField("Enter your password", text: $password)
                            .textContentType(.newPassword)
                    } else {
                        SecureField("Enter your password", text: $password)
                            .textContentType(.newPassword)
                    }
                    
                    Button {
                        showPassword.toggle()
                    } label: {
                        Image(systemName: showPassword ? "eye.slash.fill" : "eye.fill")
                            .foregroundColor(.secondary)
                    }
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(12)
                
                if !password.isEmpty && password.count < 6 {
                    Text("Password must be at least 6 characters")
                        .font(.caption)
                        .foregroundColor(.red)
                }
            }
            
            // Confirm Password Field
            VStack(alignment: .leading, spacing: 8) {
                Text("Confirm Password *")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                HStack {
                    if showConfirmPassword {
                        TextField("Confirm your password", text: $confirmPassword)
                            .textContentType(.newPassword)
                    } else {
                        SecureField("Confirm your password", text: $confirmPassword)
                            .textContentType(.newPassword)
                    }
                    
                    Button {
                        showConfirmPassword.toggle()
                    } label: {
                        Image(systemName: showConfirmPassword ? "eye.slash.fill" : "eye.fill")
                            .foregroundColor(.secondary)
                    }
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(12)
                
                if !confirmPassword.isEmpty && password != confirmPassword {
                    Text("Passwords do not match")
                        .font(.caption)
                        .foregroundColor(.red)
                }
            }
            
            // Terms and Conditions
            HStack(alignment: .top, spacing: 12) {
                Button {
                    agreedToTerms.toggle()
                } label: {
                    Image(systemName: agreedToTerms ? "checkmark.square.fill" : "square")
                        .font(.title3)
                        .foregroundColor(agreedToTerms ? .brandPrimary : .secondary)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("I agree to the")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Button {
                        showTerms = true
                    } label: {
                        Text("Terms and Conditions")
                            .font(.caption)
                            .foregroundColor(.brandPrimary)
                            .underline()
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
    
    private var step2ContactProfile: some View {
        VStack(spacing: 16) {
            // Profile Image Upload (Optional)
            VStack(alignment: .leading, spacing: 8) {
                Text("Profile Picture (Optional)")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                Button(action: {
                    showImagePicker = true
                }) {
                    VStack(spacing: 12) {
                        if let profileImage = profileImage {
                            Image(uiImage: profileImage)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 120, height: 120)
                                .clipShape(Circle())
                                .overlay(
                                    Circle()
                                        .stroke(Color.brandPrimary, lineWidth: 3)
                                )
                        } else {
                            ZStack {
                                Circle()
                                    .fill(Color(.systemGray6))
                                    .frame(width: 120, height: 120)
                                
                                VStack(spacing: 8) {
                                    Image(systemName: "person.crop.circle.badge.plus")
                                        .font(.system(size: 40))
                                        .foregroundColor(.brandPrimary)
                                    
                                    Text("Add Photo")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                
                if profileImage != nil {
                    Button(action: {
                        profileImage = nil
                    }) {
                        Text("Remove Photo")
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            
            // Phone Number
            VStack(alignment: .leading, spacing: 8) {
                Text("Phone Number *")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                TextField("Enter your phone number", text: $phoneNumber)
                    .textFieldStyle(CustomTextFieldStyle())
                    .textContentType(.telephoneNumber)
                    .keyboardType(.phonePad)
            }
            
            // College Name
            VStack(alignment: .leading, spacing: 8) {
                Text("College/University Name *")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                Menu {
                    ForEach(topColleges, id: \.self) { collegeName in
                        Button(action: {
                            college = collegeName
                        }) {
                            HStack {
                                Text(collegeName)
                                if college == collegeName {
                                    Spacer()
                                    Image(systemName: "checkmark")
                                        .foregroundColor(.brandPrimary)
                                }
                            }
                        }
                    }
                    
                    Divider()
                    
                    Button(action: {
                        // Will allow custom input
                    }) {
                        Text("Other (Type manually)")
                            .foregroundColor(.secondary)
                    }
                } label: {
                    HStack {
                        Text(college.isEmpty ? "Select your college" : college)
                            .foregroundColor(college.isEmpty ? .secondary : .primary)
                            .font(.system(size: 16))
                        
                        Spacer()
                        
                        Image(systemName: "chevron.down")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                }
                
                // Custom college input (shown if "Other" is selected or user wants to type)
                if !topColleges.contains(college) && !college.isEmpty {
                    TextField("Enter your college name", text: $college)
                        .textFieldStyle(CustomTextFieldStyle())
                }
            }
            
            // Description
            VStack(alignment: .leading, spacing: 8) {
                Text("Description (Optional)")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                TextField("e.g., Engineering Student @ XYZ University", text: $description)
                    .textFieldStyle(CustomTextFieldStyle())
                    .lineLimit(2...4)
            }
            
            // GitHub URL
            VStack(alignment: .leading, spacing: 8) {
                Text("GitHub URL (Optional)")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                TextField("https://github.com/username", text: $githubUrl)
                    .textFieldStyle(CustomTextFieldStyle())
                    .textContentType(.URL)
                    .keyboardType(.URL)
                    .autocapitalization(.none)
            }
            
            // LinkedIn URL
            VStack(alignment: .leading, spacing: 8) {
                Text("LinkedIn URL (Optional)")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                TextField("https://linkedin.com/in/username", text: $linkedinUrl)
                    .textFieldStyle(CustomTextFieldStyle())
                    .textContentType(.URL)
                    .keyboardType(.URL)
                    .autocapitalization(.none)
            }
            
            Text("* Required fields")
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
    
    private var step3InterestsTech: some View {
        VStack(spacing: 24) {
            // Interests Section
            VStack(alignment: .leading, spacing: 12) {
                Text("Interests (Optional)")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Text("Select topics you're interested in")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                FlowLayout(spacing: 8) {
                    ForEach(availableInterests, id: \.self) { interest in
                        InterestChip(
                            title: interest,
                            isSelected: selectedInterests.contains(interest)
                        ) {
                            if selectedInterests.contains(interest) {
                                selectedInterests.removeAll { $0 == interest }
                            } else {
                                selectedInterests.append(interest)
                            }
                        }
                    }
                }
            }
            
            Divider()
            
            // Tech Stack Section
            VStack(alignment: .leading, spacing: 12) {
                Text("Tech Stack (Optional)")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Text("Select your technical skills")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                FlowLayout(spacing: 8) {
                    ForEach(availableTechStack, id: \.self) { tech in
                        InterestChip(
                            title: tech,
                            isSelected: selectedTechStack.contains(tech)
                        ) {
                            if selectedTechStack.contains(tech) {
                                selectedTechStack.removeAll { $0 == tech }
                            } else {
                                selectedTechStack.append(tech)
                            }
                        }
                    }
                }
            }
            
            Text("You can skip this step and update later in your profile")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.top, 8)
        }
    }
    
    private var stepTitle: String {
        switch currentStep {
        case 1: return "Step 1: Basic Information"
        case 2: return "Step 2: Contact & Profile"
        case 3: return "Step 3: Interests & Skills"
        default: return "Join ThriveUp today"
        }
    }
    
    private var isStepValid: Bool {
        switch currentStep {
        case 1:
            return !name.isEmpty &&
                   !email.isEmpty &&
                   email.isValidEmail &&
                   isCollegeEmail(email) &&
                   password.count >= 6 &&
                   password == confirmPassword &&
                   agreedToTerms
        case 2:
            return !phoneNumber.isEmpty && phoneNumber.count >= 10 && !college.isEmpty
        case 3:
            return true // Interests and tech stack are optional
        default:
            return false
        }
    }
    
    private func isCollegeEmail(_ email: String) -> Bool {
        guard email.contains("@") else { return false }
        let lowercaseEmail = email.lowercased()
        // Check for common educational domains
        return lowercaseEmail.contains(".edu") || 
               lowercaseEmail.contains(".ac.") ||
               lowercaseEmail.contains("@srmist.") ||
               lowercaseEmail.contains("@vit.") ||
               lowercaseEmail.contains("@iiit") ||
               lowercaseEmail.contains("@nit") ||
               lowercaseEmail.contains("@iit")
    }
}

#Preview {
    NavigationStack {
        SignUpView()
            .environmentObject(AuthViewModel())
    }
}
