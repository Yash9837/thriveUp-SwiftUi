//
//  SignUpView.swift
//  ThriveUp
//
//  "Quirky & Lively" Premium Redesign
//  Matched to LoginView Aesthetic (Pill Labels, Black Buttons, Right Arrows)
//

import SwiftUI
import AuthenticationServices
import PhotosUI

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
    
    // Image handling (PhotosPicker)
    @State private var profileImage: UIImage?
    @State private var selectedItem: PhotosPickerItem?
    @State private var selectedImageData: Data?
    
    // Computed college_id
    private var collegeId: String {
        guard email.contains("@") else { return "" }
        let domain = email.split(separator: "@").last?.description ?? ""
        let parts = domain.split(separator: ".")
        return (parts.first?.description ?? "").uppercased()
    }
    
    // Step 3: Interests
    @State private var selectedInterests: [String] = []
    @State private var techStack: [String] = []
    
    @State private var isUniversityExpanded = false
    
    @State private var agreedToTerms = false
    @State private var showTerms = false
    @State private var currentStep = 1
    
    // Verification (rest same)
    @State private var showOTPVerification = false
    @State private var sentOTP = ""
    @State private var isEmailVerified = false
    
    // Animation
    @State private var animateEntry = false
    
    let topColleges = [
        "SRM Institute of Science and Technology",
        "VIT",
        "BITS Pilani",
        "Manipal",
        "Amity",
        "LPU"
    ]
    
    let availableInterests = ["Cultural", "Fun & Ent.", "Hackathons", "Tech", "Sports", "Education", "Social"]
    let availableTechStack = ["Backend", "Frontend", "Data Science", "UI/UX", "Mobile", "DevOps", "AI/ML", "Web3"]
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(uiColor: .systemGroupedBackground).ignoresSafeArea()
                
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 32) {
                        
                        // MARK: - Header
                        VStack(alignment: .leading, spacing: 6) {
                            Text(currentStep == 1 ? "Let's Get" : (currentStep == 2 ? "Complete" : "Pick Your"))
                                .font(.system(size: 20, weight: .bold))
                                .foregroundStyle(.secondary)
                                .tracking(1)
                            
                            Text(currentStep == 1 ? "Started!" : (currentStep == 2 ? "Profile!" : "Interests!"))
                                .font(.system(size: 42, weight: .black))
                                .foregroundStyle(.black)
                                .transition(.push(from: .bottom).combined(with: .opacity))
                                .id("Title\(currentStep)")
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 24)
                        .padding(.top, 40)
                        
                        // MARK: - Step Content
                        VStack(spacing: 24) {
                            if currentStep == 1 {
                                step1View.transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading)))
                            } else if currentStep == 2 {
                                step2View.transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading)))
                            } else {
                                step3View.transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading)))
                            }
                        }
                        .padding(.horizontal, 24)
                        
                        // MARK: - Action Buttons
                        VStack(spacing: 20) {
                            // Primary Action
                            Button {
                                let generator = UIImpactFeedbackGenerator(style: .heavy)
                                generator.impactOccurred()
                                if currentStep == 1 && !isEmailVerified {
                                    Task {
                                        try? await authViewModel.sendOTP(to: email)
                                        showOTPVerification = true
                                    }
                                } else if currentStep < 3 {
                                    withAnimation { currentStep += 1 }
                                } else {
                                    Task {
                                        let imageToUpload = selectedImageData != nil ? UIImage(data: selectedImageData!) : nil
                                        try? await authViewModel.signUp(
                                            email: email, password: password, name: name, phoneNumber: phoneNumber,
                                            college: college, collegeId: collegeId, description: description,
                                            githubUrl: githubUrl, linkedinUrl: linkedinUrl,
                                            interests: selectedInterests, techStack: techStack, profileImage: imageToUpload,
                                            isEmailVerified: isEmailVerified
                                        )
                                    }
                                }
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(currentStep == 3 ? "ALL SET?" : (currentStep == 1 && !isEmailVerified ? "VERIFY" : "READY?"))
                                            .font(.system(size: 14, weight: .heavy))
                                            .tracking(1)
                                            .foregroundStyle(.white.opacity(0.8))
                                        
                                        Text(currentStep == 3 ? (authViewModel.isLoading ? "Creating..." : "Sign Up") : (currentStep == 1 && !isEmailVerified ? "Verify Email" : "Next Step"))
                                            .font(.system(size: 24, weight: .bold))
                                            .foregroundStyle(.white)
                                    }
                                    Spacer()
                                    
                                    if authViewModel.isLoading {
                                        ProgressView().tint(.white)
                                    } else {
                                        Image(systemName: "arrow.right")
                                            .font(.system(size: 24, weight: .bold))
                                            .foregroundStyle(isButtonEnabled ? .white : .white.opacity(0.5))
                                            .padding(12)
                                            .background(isButtonEnabled ? Color.thriveOrange : Color.white.opacity(0.1))
                                            .clipShape(Circle())
                                    }
                                }
                                .padding(24)
                                .background(Color.black)
                                .clipShape(RoundedRectangle(cornerRadius: 32))
                                .shadow(color: Color.black.opacity(0.2), radius: 15, x: 0, y: 8)
                            }
                            .disabled(!isButtonEnabled || authViewModel.isLoading)
                            .opacity(isStepValid ? 1 : 0.8)
                            
                            // Back / Cancel
                            if currentStep > 1 {
                                Button("Go Back") { withAnimation { currentStep -= 1 } }
                                    .font(.system(size: 16, weight: .bold)).foregroundStyle(.secondary)
                            } else {
                                Button("Already have an account? Sign In") { dismiss() }
                                    .font(.system(size: 14, weight: .bold)).foregroundStyle(.secondary)
                            }
                        }
                        .padding(.horizontal, 24)
                        .padding(.bottom, 40)
                    }
                }
            }
            .navigationBarHidden(true)
            .dismissKeyboardOnTap()
            .sheet(isPresented: $showTerms) { TermsAndConditionsView() }
            .sheet(isPresented: $showOTPVerification) { OTPVerificationView(email: email, sentOTP: $sentOTP, isVerified: $isEmailVerified, onDismiss: { showOTPVerification = false }).presentationDetents([.height(550)]) }
            .alert("Error", isPresented: $authViewModel.showError) { Button("OK", role: .cancel) { } } message: { Text(authViewModel.errorMessage ?? "An error occurred") }
            .onChange(of: selectedItem) { newItem in
                Task {
                    if let data = try? await newItem?.loadTransferable(type: Data.self) {
                        selectedImageData = data
                    }
                }
            }
        }
    }
    
    // MARK: - Step 1: Basic Info (No changes)
    private var step1View: some View {
        VStack(spacing: 20) {
            SignUpInputCard(label: "FULL NAME", icon: "person.fill", text: $name, placeholder: "Your Name", contentType: .name)
            
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("COLLEGE EMAIL")
                        .font(.system(size: 11, weight: .heavy))
                        .tracking(1)
                        .foregroundStyle(.primary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color(uiColor: .systemGray5))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    
                    HStack {
                        Image(systemName: "envelope.fill").foregroundStyle(.thriveOrange)
                        TextField("email@college.edu", text: $email)
                            .font(.system(size: 18, weight: .semibold))
                            .textContentType(.emailAddress)
                            .keyboardType(.emailAddress)
                            .autocapitalization(.none)
                    }
                }
                .padding(24)
                .background(Color.white)
                
                if !email.isEmpty {
                    VStack(alignment: .leading) {
                        Rectangle().frame(height: 1).foregroundStyle(Color(uiColor: .systemGray6)).padding(.bottom, 12)
                        if !isCollegeEmail(email) {
                            HStack(spacing: 6) {
                                Image(systemName: "exclamationmark.triangle.fill").font(.caption)
                                Text("Please use a valid college email (.edu, .ac, etc)").font(.caption).fontWeight(.bold)
                            }
                            .foregroundStyle(.red)
                        } else if !collegeId.isEmpty {
                            HStack(spacing: 6) {
                                Image(systemName: "checkmark.circle.fill").font(.caption)
                                Text("Valid College ID: \(collegeId)").font(.caption).fontWeight(.bold)
                            }
                            .foregroundStyle(.green)
                        }
                    }
                    .padding(.horizontal, 24).padding(.bottom, 16).background(Color.white)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 24)).shadow(color: Color.black.opacity(0.05), radius: 10)
            
            VStack(alignment: .leading, spacing: 12) {
                Text("PASSWORD").font(.system(size: 11, weight: .heavy)).tracking(1).foregroundStyle(.primary).padding(.horizontal, 10).padding(.vertical, 6).background(Color(uiColor: .systemGray5)).clipShape(RoundedRectangle(cornerRadius: 8))
                HStack {
                    Image(systemName: "lock.fill").foregroundStyle(.thriveOrange)
                    if showPassword { TextField("Password", text: $password).font(.system(size: 18, weight: .semibold)) } else { SecureField("Password", text: $password).font(.system(size: 18, weight: .semibold)) }
                    Button { showPassword.toggle() } label: { Image(systemName: showPassword ? "eye" : "eye.slash").foregroundStyle(.black) }
                }
                Divider()
                Text("CONFIRM").font(.system(size: 11, weight: .heavy)).tracking(1).foregroundStyle(.primary).padding(.horizontal, 10).padding(.vertical, 6).background(Color(uiColor: .systemGray5)).clipShape(RoundedRectangle(cornerRadius: 8))
                HStack {
                    Image(systemName: "lock.fill").foregroundStyle(.thriveOrange)
                    if showConfirmPassword { TextField("Confirm", text: $confirmPassword).font(.system(size: 18, weight: .semibold)) } else { SecureField("Confirm", text: $confirmPassword).font(.system(size: 18, weight: .semibold)) }
                    if !confirmPassword.isEmpty && password == confirmPassword { Image(systemName: "checkmark.seal.fill").foregroundStyle(.green).font(.system(size: 20)).transition(.scale) }
                }
            }
            .padding(24).background(Color.white).clipShape(RoundedRectangle(cornerRadius: 24)).shadow(color: Color.black.opacity(0.05), radius: 10)
            
            if isEmailVerified {
                HStack { Image(systemName: "checkmark.seal.fill").foregroundStyle(.green); Text("Email Verified").font(.system(size: 14, weight: .bold)).foregroundStyle(.green); Spacer() }.padding(.horizontal, 4)
            }
            
            Button { withAnimation { agreedToTerms.toggle() } } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("TERMS & CONDITIONS").font(.system(size: 11, weight: .heavy)).tracking(1).foregroundStyle(.secondary)
                        Text("I agree to the Terms").font(.system(size: 16, weight: .bold)).foregroundStyle(.primary)
                    }
                    Spacer()
                    Image(systemName: agreedToTerms ? "checkmark.circle.fill" : "circle").font(.system(size: 28)).foregroundStyle(agreedToTerms ? .thriveOrange : Color(uiColor: .systemGray4))
                }
                .padding(20).background(Color.white).clipShape(RoundedRectangle(cornerRadius: 24)).shadow(color: Color.black.opacity(0.05), radius: 10)
            }
            .buttonStyle(.plain)
            
            Button("View Terms of Service") { showTerms = true }.font(.system(size: 12, weight: .bold)).foregroundStyle(.secondary).padding(.top, -8)
        }
    }
    
    // MARK: - Step 2: Profile (Premium Redesign)
    private var step2View: some View {
        VStack(spacing: 32) {
            // 1. TALL PROFILE PICKER ("Craft Event" Style)
            // 1. TALL PROFILE PICKER ("Craft Event" Style)
            PhotosPicker(selection: $selectedItem, matching: .images) {
                ZStack {
                    if let data = selectedImageData, let img = UIImage(data: data) {
                        Image(uiImage: img)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(height: 320)
                            .clipped()
                            .overlay(alignment: .bottomTrailing) {
                                Text("CHANGE PHOTO")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(.black.opacity(0.6))
                                    .clipShape(Capsule())
                                    .padding(16)
                            }
                    } else {
                        ZStack {
                            Color(uiColor: .systemGray6)
                            RoundedRectangle(cornerRadius: 32)
                                .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [10]))
                                .foregroundStyle(.gray.opacity(0.3))
                            
                            VStack(spacing: 16) {
                                Circle()
                                    .fill(Color.white)
                                    .frame(width: 80, height: 80)
                                    .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 5)
                                    .overlay(
                                        Image(systemName: "person.fill")
                                            .font(.system(size: 30, weight: .bold))
                                            .foregroundStyle(.gray)
                                    )
                                Text("ADD PROFILE PHOTO")
                                    .font(.system(size: 14, weight: .heavy))
                                    .foregroundStyle(.gray)
                                    .tracking(1)
                            }
                        }
                        .frame(height: 320)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 32))
                .shadow(color: Color.black.opacity(0.1), radius: 15, x: 0, y: 8)
            }
            .padding(.horizontal, 4)
            
            // 2. UNIVERSITY (Black Card Selector)
            VStack(alignment: .leading, spacing: 0) {
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                        isUniversityExpanded.toggle()
                    }
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("UNIVERSITY")
                                .font(.system(size: 10, weight: .heavy))
                                .tracking(1)
                                .foregroundStyle(.white.opacity(0.6))
                            
                            Text(college.isEmpty ? "Select University" : college)
                                .font(.system(size: 20, weight: .black))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        
                        Spacer()
                        
                        Image(systemName: "chevron.down.circle.fill")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(.white)
                            .rotationEffect(.degrees(isUniversityExpanded ? 180 : 0))
                    }
                    .padding(24)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                
                if isUniversityExpanded {
                    VStack(spacing: 0) {
                        Divider().background(Color.white.opacity(0.15)).padding(.horizontal, 20)
                        
                        VStack(alignment: .leading, spacing: 0) {
                            ForEach(topColleges, id: \.self) { item in
                                Button {
                                    college = item
                                    withAnimation { isUniversityExpanded = false }
                                } label: {
                                    HStack {
                                        Text(item)
                                            .font(.system(size: 16, weight: .medium))
                                            .foregroundStyle(college == item ? .white : .white.opacity(0.7))
                                        Spacer()
                                        if college == item {
                                            Image(systemName: "checkmark").foregroundStyle(.green)
                                        }
                                    }
                                    .padding(.vertical, 12)
                                    .padding(.horizontal, 24)
                                }
                            }
                        }
                        .padding(.vertical, 12)
                    }
                    .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .background(
                LinearGradient(colors: [Color(white: 0.15), .black], startPoint: .topLeading, endPoint: .bottomTrailing)
            )
            .clipShape(RoundedRectangle(cornerRadius: 28))
            .shadow(color: Color.black.opacity(0.2), radius: 12, x: 0, y: 6)
            .padding(.horizontal, 4)
            
            // 3. CONTACT & SOCIALS
            SignUpInputCard(label: "PHONE NUMBER", icon: "phone.fill", text: $phoneNumber, placeholder: "1234567890", contentType: .telephoneNumber, keyboardType: .phonePad)
            
            SignUpInputCard(label: "LINKEDIN (OPTIONAL)", icon: "link", text: $linkedinUrl, placeholder: "linkedin.com/in/...", contentType: .URL, keyboardType: .URL)
            
            SignUpInputCard(label: "GITHUB (OPTIONAL)", icon: "link", text: $githubUrl, placeholder: "github.com/...", contentType: .URL, keyboardType: .URL)
        }
    }
    
    // MARK: - Step 3: Skills & Interests (Premium Redesign)
    private var step3View: some View {
        VStack(spacing: 32) {
            // 1. INTERESTS (Orange Theme)
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("INTERESTS")
                        .font(.caption).fontWeight(.black).foregroundStyle(.secondary).tracking(1)
                    Spacer()
                    if !selectedInterests.isEmpty {
                        Text("\(selectedInterests.count) selected").font(.caption).bold().foregroundStyle(.thriveOrange)
                    }
                }
                .padding(.horizontal, 12)
                
                VStack(spacing: 16) {
                    // Selected Chips
                    if !selectedInterests.isEmpty {
                        FlowLayout(spacing: 8) {
                            ForEach(selectedInterests, id: \.self) { item in
                                Button { withAnimation { selectedInterests.removeAll { $0 == item } } } label: {
                                    HStack(spacing: 4) {
                                        Text(item).font(.subheadline).bold()
                                        Image(systemName: "xmark").font(.caption).bold()
                                    }
                                    .padding(.horizontal, 12).padding(.vertical, 8)
                                    .background(Color.thriveOrange).foregroundStyle(.white).clipShape(Capsule())
                                }
                            }
                        }
                    }
                    
                    // Quick Add Suggestions
                    FlowLayout(spacing: 8) {
                        ForEach(availableInterests.filter { !selectedInterests.contains($0) }.prefix(6), id: \.self) { item in
                            Button { withAnimation { selectedInterests.append(item) } } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "plus").font(.caption).bold()
                                    Text(item).font(.subheadline).bold()
                                }
                                .padding(.horizontal, 12).padding(.vertical, 8)
                                .background(Color.thriveOrange.opacity(0.1)).foregroundStyle(.thriveOrange).clipShape(Capsule())
                            }
                        }
                    }
                }
                .padding(20)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 24))
                .shadow(color: Color.black.opacity(0.05), radius: 10)
            }
            
            // 2. TECH STACK (Blue Theme)
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("TECH STACK")
                        .font(.caption).fontWeight(.black).foregroundStyle(.secondary).tracking(1)
                    Spacer()
                    if !techStack.isEmpty {
                        Text("\(techStack.count) selected").font(.caption).bold().foregroundStyle(.blue)
                    }
                }
                .padding(.horizontal, 12)
                
                VStack(spacing: 16) {
                    // Selected Chips
                    if !techStack.isEmpty {
                        FlowLayout(spacing: 8) {
                            ForEach(techStack, id: \.self) { item in
                                Button { withAnimation { techStack.removeAll { $0 == item } } } label: {
                                    HStack(spacing: 4) {
                                        Text(item).font(.subheadline).bold()
                                        Image(systemName: "xmark").font(.caption).bold()
                                    }
                                    .padding(.horizontal, 12).padding(.vertical, 8)
                                    .background(Color.blue).foregroundStyle(.white).clipShape(Capsule())
                                }
                            }
                        }
                    }
                    
                    // Quick Add (Common Tech)
                    let commonTech = ["Swift", "Python", "React", "Node.js", "Flutter", "Kotlin", "AWS", "Figma"]
                    FlowLayout(spacing: 8) {
                        ForEach(commonTech.filter { !techStack.contains($0) }, id: \.self) { item in
                            Button { withAnimation { techStack.append(item) } } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "plus").font(.caption).bold()
                                    Text(item).font(.subheadline).bold()
                                }
                                .padding(.horizontal, 12).padding(.vertical, 8)
                                .background(Color.blue.opacity(0.1)).foregroundStyle(.blue).clipShape(Capsule())
                            }
                        }
                    }
                }
                .padding(20)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 24))
                .shadow(color: Color.black.opacity(0.05), radius: 10)
            }
        }
    }
    
    // Validation
    private var isStepValid: Bool {
        switch currentStep {
        case 1: 
            return isStep1FormFilled && isEmailVerified
        case 2: return !phoneNumber.isEmpty && !college.isEmpty
        case 3: return true
        default: return false
        }
    }
    
    private var isStep1FormFilled: Bool {
        !name.isEmpty && !email.isEmpty && isCollegeEmail(email) && password.count >= 6 && password == confirmPassword && agreedToTerms
    }
    
    private var isButtonEnabled: Bool {
        switch currentStep {
        case 1:
            // Allow Verify click if form is filled, even if not yet verified
            if !isEmailVerified { return isStep1FormFilled }
            return isStep1FormFilled && isEmailVerified
        case 2: return !phoneNumber.isEmpty && !college.isEmpty
        case 3: return true
        default: return false
        }
    }
    
    private func isCollegeEmail(_ email: String) -> Bool {
        guard email.contains("@") else { return false }
        let low = email.lowercased()
        return low.contains(".edu") || low.contains(".ac") || low.contains("srm") || low.contains("vit")
    }
}

// MARK: - Helpers

struct SignUpInputCard: View {
    let label: String
    let icon: String
    @Binding var text: String
    let placeholder: String
    var contentType: UITextContentType? = nil
    var keyboardType: UIKeyboardType = .default
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Organizer Pill Label
            Text(label)
                .font(.system(size: 11, weight: .heavy))
                .tracking(1)
                .foregroundStyle(.primary)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color(uiColor: .systemGray5))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            
            HStack {
                Image(systemName: icon).foregroundStyle(.thriveOrange)
                TextField(placeholder, text: $text)
                    .font(.system(size: 18, weight: .semibold)) // Increased font weight
                    .textContentType(contentType)
                    .keyboardType(keyboardType)
                    .autocapitalization(.none)
            }
        }
        .padding(24) // Increased padding
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .shadow(color: Color.black.opacity(0.05), radius: 10)
    }
}

// MARK: - OTP Verification View
struct OTPVerificationView: View {
    let email: String
    @Binding var sentOTP: String
    @Binding var isVerified: Bool
    var onDismiss: () -> Void
    
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var otpInput = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @FocusState private var isFocused: Bool
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                // Header
                VStack(spacing: 8) {
                    Text("Check Your\nInbox!")
                        .font(.system(size: 34, weight: .black))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.black)
                        .padding(.top, 20)
                    
                    Text("We sent a code to \(email)")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color(uiColor: .systemGray6))
                        .clipShape(Capsule())
                }
                
                // 6-Digit Input
                ZStack {
                    // Hidden TextField for input handling
                    TextField("", text: $otpInput)
                        .keyboardType(.numberPad)
                        .textContentType(.oneTimeCode)
                        .focused($isFocused)
                        .opacity(0)
                        .onChange(of: otpInput) { newValue in
                            if newValue.count > 6 {
                                otpInput = String(newValue.prefix(6))
                            }
                        }
                    
                    // Visible Boxes
                    HStack(spacing: 12) {
                        ForEach(0..<6, id: \.self) { index in
                            ZStack {
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(Color.white)
                                    .shadow(color: Color.black.opacity(0.05), radius: 5, y: 2)
                                
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(otpInput.count > index ? Color.thriveOrange : Color(uiColor: .systemGray5), lineWidth: 2)
                                
                                if otpInput.count > index {
                                    let charIndex = otpInput.index(otpInput.startIndex, offsetBy: index)
                                    Text(String(otpInput[charIndex]))
                                        .font(.system(size: 28, weight: .bold))
                                        .foregroundStyle(.black)
                                        .transition(.scale)
                                }
                            }
                            .frame(width: 48, height: 60)
                        }
                    }
                }
                .onTapGesture {
                    isFocused = true
                }
                
                if let error = errorMessage {
                    HStack {
                        Image(systemName: "exclamationmark.triangle.fill")
                        Text(error)
                    }
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(.red)
                }
                
                Spacer()
                
                // Verify Button (Black Card)
                Button {
                    let generator = UIImpactFeedbackGenerator(style: .medium)
                    generator.impactOccurred()
                    isLoading = true
                    
                    if authViewModel.verifyOTP(otpInput) {
                        isVerified = true
                        isLoading = false
                        onDismiss()
                    } else {
                        isLoading = false
                        errorMessage = "Invalid Code. Please try again."
                        let errorGen = UINotificationFeedbackGenerator()
                        errorGen.notificationOccurred(.error)
                    }
                } label: {
                    HStack {
                        Text("VERIFY EMAIL")
                            .font(.system(size: 18, weight: .heavy))
                            .foregroundStyle(.white)
                        
                        Spacer()
                        
                        if isLoading {
                            ProgressView().tint(.white)
                        } else {
                            Image(systemName: "arrow.right")
                                .font(.system(size: 24, weight: .bold))
                                .foregroundStyle(otpInput.count == 6 ? .white : .white.opacity(0.5))
                                .padding(12)
                                .background(otpInput.count == 6 ? Color.thriveOrange : Color.white.opacity(0.1))
                                .clipShape(Circle())
                        }
                    }
                    .padding(24)
                    .background(Color.black)
                    .clipShape(RoundedRectangle(cornerRadius: 32))
                    .shadow(color: Color.black.opacity(0.2), radius: 15, x: 0, y: 8)
                }
                .disabled(otpInput.count != 6 || isLoading)
                .opacity(otpInput.count == 6 ? 1 : 0.6)
                
                // Resend Link
                Button {
                    Task {
                        try? await authViewModel.sendOTP(to: email)
                        isFocused = true
                    }
                } label: {
                    Text("Didn't receive it? **Resend Code**")
                        .font(.system(size: 14))
                        .foregroundStyle(.secondary)
                }
                .padding(.bottom, 20)
            }
            .padding(24)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { onDismiss() }
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.black)
                }
            }
            .onAppear {
                isFocused = true
            }
        }
    }
}
