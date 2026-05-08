//
//  SignUpView.swift
//  ThriveUp
//
//  Premium 3-step signup, matched to the new LoginView design language:
//    • Capsule pill inputs with orange focus state
//    • Hand-drawn doodle progress indicator
//    • Two-line punchy heading with orange highlight word
//    • Orange-gradient capsule primary CTA
//    • Two-color brand discipline (orange + black on white)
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
    @State private var aboutMe = ""
    @State private var githubUrl = ""
    @State private var linkedinUrl = ""

    // Image handling (PhotosPicker)
    @State private var selectedItem: PhotosPickerItem?
    @State private var selectedImageData: Data?

    // Step 3: Interests
    @State private var selectedInterests: [String] = []
    @State private var techStack: [String] = []

    // Misc UI
    @State private var isUniversityExpanded = false
    @State private var agreedToTerms = false
    @State private var showTerms = false
    @State private var currentStep = 1

    // Verification
    @State private var showOTPVerification = false
    @State private var sentOTP = ""
    @State private var isEmailVerified = false

    // Field focus
    @FocusState private var focusedField: SignupField?
    enum SignupField: Hashable {
        case name, email, password, confirmPassword, phone, linkedin, github
    }

    // Animation
    @State private var animateEntry = false

    // Computed college_id
    private var collegeId: String {
        guard email.contains("@") else { return "" }
        let domain = email.split(separator: "@").last?.description ?? ""
        let parts = domain.split(separator: ".")
        return (parts.first?.description ?? "").uppercased()
    }

    // Reference data
    private let topColleges = [
        "SRM Institute of Science and Technology",
        "VIT",
        "BITS Pilani",
        "Manipal",
        "Amity",
        "LPU"
    ]

    private let availableInterests = ["Cultural", "Fun & Ent.", "Hackathons", "Tech", "Sports", "Education", "Social"]
    private let commonTech = ["Swift", "Python", "React", "Node.js", "Flutter", "Kotlin", "AWS", "Figma"]

    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()

            VStack(spacing: 0) {
                // Sticky top: doodle progress + heading
                topBar
                    .padding(.horizontal, 24)
                    .padding(.top, 8)
                    .padding(.bottom, 16)
                    .background(Color.white)

                // Scrollable step content
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 24) {
                        Group {
                            if currentStep == 1 {
                                step1View
                                    .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                                            removal: .move(edge: .leading).combined(with: .opacity)))
                            } else if currentStep == 2 {
                                step2View
                                    .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                                            removal: .move(edge: .leading).combined(with: .opacity)))
                            } else {
                                step3View
                                    .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                                            removal: .move(edge: .leading).combined(with: .opacity)))
                            }
                        }
                        .padding(.horizontal, 24)

                        Color.clear.frame(height: 8)
                    }
                    .padding(.top, 8)
                    .padding(.bottom, 24)
                }

                // Sticky bottom: orange CTA + secondary link
                bottomBar
                    .padding(.horizontal, 24)
                    .padding(.top, 12)
                    .padding(.bottom, 18)
                    .background(
                        LinearGradient(
                            colors: [Color.white.opacity(0), Color.white],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .dismissKeyboardOnTap()
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .sheet(isPresented: $showTerms) { TermsAndConditionsView() }
        .sheet(isPresented: $showOTPVerification) {
            OTPVerificationView(
                email: email,
                sentOTP: $sentOTP,
                isVerified: $isEmailVerified,
                onDismiss: { showOTPVerification = false }
            )
            .presentationDetents([.height(560)])
        }
        .alert("Error", isPresented: $authViewModel.showError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(authViewModel.errorMessage ?? "An error occurred")
        }
        .onChange(of: selectedItem) { _, newItem in
            Task {
                if let data = try? await newItem?.loadTransferable(type: Data.self) {
                    selectedImageData = data
                }
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.7, dampingFraction: 0.85).delay(0.05)) {
                animateEntry = true
            }
        }
    }

    // MARK: - Top Bar (close + progress + heading)

    private var topBar: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Row: close button (left) + step text (right)
            HStack {
                Button {
                    let g = UIImpactFeedbackGenerator(style: .light)
                    g.impactOccurred()
                    if currentStep > 1 {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                            currentStep -= 1
                        }
                    } else {
                        dismiss()
                    }
                } label: {
                    Image(systemName: currentStep > 1 ? "arrow.left" : "xmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(width: 36, height: 36)
                        .background(
                            Circle().fill(Color(uiColor: .systemGray6))
                        )
                }
                .buttonStyle(.plain)

                Spacer()

                HStack(spacing: 4) {
                    Text("STEP")
                        .font(.system(size: 10, weight: .heavy))
                        .tracking(1.5)
                        .foregroundStyle(.secondary)
                    Text("\(currentStep)")
                        .font(.system(size: 12, weight: .black))
                        .foregroundStyle(Color.thriveOrange)
                    Text("OF 3")
                        .font(.system(size: 10, weight: .heavy))
                        .tracking(1.5)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color(uiColor: .systemGray6))
                .clipShape(Capsule())
            }

            // Sketchy progress indicator
            SignupProgressIndicator(currentStep: currentStep, total: 3)
                .frame(height: 22)

            // Two-line heading
            VStack(alignment: .leading, spacing: -2) {
                Text(headingTopLine)
                    .font(.system(size: 28, weight: .heavy))
                    .foregroundStyle(.black)
                    .id("ht\(currentStep)")
                    .transition(.opacity)

                HStack(spacing: 6) {
                    if !headingBottomPrefix.isEmpty {
                        Text(headingBottomPrefix)
                            .font(.system(size: 28, weight: .heavy))
                            .foregroundStyle(.black)
                    }
                    Text(headingHighlight)
                        .font(.system(size: 28, weight: .heavy))
                        .foregroundStyle(Color.thriveOrange)
                }
                .id("hb\(currentStep)")
                .transition(.opacity)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // Subtitle
            Text(subtitle)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.secondary)
                .id("sub\(currentStep)")
                .transition(.opacity)
        }
    }

    private var headingTopLine: String {
        switch currentStep {
        case 1: return "Let's get"
        case 2: return "Tell us about"
        default: return "What's your"
        }
    }

    private var headingBottomPrefix: String { "" }

    private var headingHighlight: String {
        switch currentStep {
        case 1: return "started."
        case 2: return "yourself."
        default: return "vibe?"
        }
    }

    private var subtitle: String {
        switch currentStep {
        case 1: return "Just a few quick details to get you in."
        case 2: return "Help your community get to know you."
        default: return "Pick what excites you. Skip what doesn't."
        }
    }

    // MARK: - Bottom Bar

    private var bottomBar: some View {
        VStack(spacing: 10) {
            // Primary orange CTA
            Button(action: handlePrimaryAction) {
                ZStack {
                    if authViewModel.isLoading {
                        ProgressView().progressViewStyle(.circular).tint(.white)
                    } else {
                        Text(primaryButtonTitle)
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
                                colors: isButtonEnabled
                                    ? [Color.thriveOrange, Color.thriveOrange.opacity(0.88)]
                                    : [Color.thriveOrange.opacity(0.50), Color.thriveOrange.opacity(0.40)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                )
                .shadow(color: Color.thriveOrange.opacity(isButtonEnabled ? 0.32 : 0.10), radius: 14, x: 0, y: 8)
            }
            .buttonStyle(SignupPressableStyle())
            .disabled(!isButtonEnabled || authViewModel.isLoading)

            // Secondary link
            if currentStep == 1 {
                Button {
                    dismiss()
                } label: {
                    HStack(spacing: 4) {
                        Text("Already have an account?")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.secondary)
                        Text("Sign In")
                            .font(.system(size: 13, weight: .heavy))
                            .foregroundStyle(Color.thriveOrange)
                    }
                }
                .buttonStyle(.plain)
            } else {
                Button {
                    let g = UIImpactFeedbackGenerator(style: .light)
                    g.impactOccurred()
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                        currentStep -= 1
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.left")
                            .font(.system(size: 11, weight: .bold))
                        Text("Go back")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var primaryButtonTitle: String {
        switch currentStep {
        case 1: return isEmailVerified ? "Continue" : "Verify Email"
        case 2: return "Continue"
        default: return authViewModel.isLoading ? "Creating…" : "Sign Up"
        }
    }

    private func handlePrimaryAction() {
        let generator = UIImpactFeedbackGenerator(style: .heavy)
        generator.impactOccurred()
        focusedField = nil

        if currentStep == 1 && !isEmailVerified {
            Task {
                try? await authViewModel.sendOTP(to: email)
                showOTPVerification = true
            }
        } else if currentStep < 3 {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                currentStep += 1
            }
        } else {
            Task {
                let imageToUpload = selectedImageData != nil ? UIImage(data: selectedImageData!) : nil
                try? await authViewModel.signUp(
                    email: email, password: password, name: name, phoneNumber: phoneNumber,
                    college: college, collegeId: collegeId, description: aboutMe,
                    githubUrl: githubUrl, linkedinUrl: linkedinUrl,
                    interests: selectedInterests, techStack: techStack, profileImage: imageToUpload,
                    isEmailVerified: isEmailVerified
                )
            }
        }
    }

    // MARK: - Step 1: Basic Info

    private var step1View: some View {
        VStack(spacing: 14) {
            pillInput(
                icon: "person",
                placeholder: "Full name",
                text: $name,
                field: .name,
                contentType: .name,
                submitLabel: .next
            ) {
                focusedField = .email
            }

            pillInput(
                icon: "envelope",
                placeholder: "College email",
                text: $email,
                field: .email,
                contentType: .emailAddress,
                keyboardType: .emailAddress,
                submitLabel: .next
            ) {
                focusedField = .password
            }

            // Email validation hint
            if !email.isEmpty {
                emailValidationHint
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }

            // Password
            pillInput(
                icon: "lock",
                placeholder: "Password",
                text: $password,
                field: .password,
                contentType: .newPassword,
                isSecure: !showPassword,
                trailing: AnyView(eyeToggle(isOn: $showPassword)),
                submitLabel: .next
            ) {
                focusedField = .confirmPassword
            }

            // Confirm Password
            pillInput(
                icon: "lock.shield",
                placeholder: "Confirm password",
                text: $confirmPassword,
                field: .confirmPassword,
                contentType: .newPassword,
                isSecure: !showConfirmPassword,
                trailing: AnyView(
                    HStack(spacing: 8) {
                        if !confirmPassword.isEmpty && password == confirmPassword {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(.green)
                                .transition(.scale)
                        }
                        eyeToggle(isOn: $showConfirmPassword)
                    }
                )
            )

            // Email verified pill
            if isEmailVerified {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 12, weight: .bold))
                    Text("Email verified")
                        .font(.system(size: 12, weight: .heavy))
                        .tracking(0.5)
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Capsule().fill(Color.green))
                .frame(maxWidth: .infinity, alignment: .leading)
                .transition(.scale.combined(with: .opacity))
            }

            // Terms agreement
            termsRow
                .padding(.top, 4)

            Button {
                showTerms = true
            } label: {
                Text("View Terms of Service")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.secondary)
                    .underline()
            }
            .buttonStyle(.plain)
        }
    }

    private var emailValidationHint: some View {
        let isCollege = isCollegeEmail(email)
        let isValidFormat = email.isValidEmail
        let accent: Color = isCollege ? .green : (isValidFormat ? Color.thriveOrange : .red)
        let icon: String = isCollege
            ? "checkmark.seal.fill"
            : (isValidFormat ? "info.circle.fill" : "exclamationmark.triangle.fill")
        let label: String = {
            if isCollege {
                return collegeId.isEmpty ? "College email verified." : "Verified college: \(collegeId)"
            } else if isValidFormat {
                return "OK — but you'll need a college email to register for events."
            } else {
                return "Enter a valid email address."
            }
        }()

        return HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .bold))
            Text(label)
                .font(.system(size: 12, weight: .heavy))
                .tracking(0.3)
                .multilineTextAlignment(.leading)
        }
        .foregroundStyle(accent)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Capsule().fill(accent.opacity(0.10)))
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var termsRow: some View {
        Button {
            let g = UIImpactFeedbackGenerator(style: .light)
            g.impactOccurred()
            withAnimation(.easeInOut(duration: 0.15)) { agreedToTerms.toggle() }
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .stroke(agreedToTerms ? Color.thriveOrange : Color.black.opacity(0.25), lineWidth: 1.5)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(agreedToTerms ? Color.thriveOrange : Color.clear)
                        )
                        .frame(width: 20, height: 20)

                    if agreedToTerms {
                        Image(systemName: "checkmark")
                            .font(.system(size: 11, weight: .black))
                            .foregroundStyle(.white)
                    }
                }

                Text("I agree to the Terms & Privacy Policy")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.black.opacity(0.8))

                Spacer(minLength: 0)
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Step 2: Profile

    private var step2View: some View {
        VStack(spacing: 18) {
            profilePhotoPicker
                .padding(.top, 4)

            universitySelector

            pillInput(
                icon: "phone",
                placeholder: "Phone number",
                text: $phoneNumber,
                field: .phone,
                contentType: .telephoneNumber,
                keyboardType: .phonePad,
                submitLabel: .next
            ) {
                focusedField = .linkedin
            }

            pillInput(
                icon: "link",
                placeholder: "LinkedIn (optional)",
                text: $linkedinUrl,
                field: .linkedin,
                contentType: .URL,
                keyboardType: .URL,
                submitLabel: .next
            ) {
                focusedField = .github
            }

            pillInput(
                icon: "chevron.left.forwardslash.chevron.right",
                placeholder: "GitHub (optional)",
                text: $githubUrl,
                field: .github,
                contentType: .URL,
                keyboardType: .URL
            )
        }
    }

    private var profilePhotoPicker: some View {
        PhotosPicker(selection: $selectedItem, matching: .images) {
            ZStack {
                if let data = selectedImageData, let img = UIImage(data: data) {
                    Image(uiImage: img)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(maxWidth: .infinity)
                        .frame(height: 220)
                        .clipped()
                        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                        .overlay(alignment: .bottomTrailing) {
                            HStack(spacing: 6) {
                                Image(systemName: "camera.fill")
                                    .font(.system(size: 10, weight: .black))
                                Text("CHANGE")
                                    .font(.system(size: 10, weight: .heavy))
                                    .tracking(1.2)
                            }
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(Color.black.opacity(0.65)))
                            .padding(14)
                        }
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .fill(Color(uiColor: .systemGray6))

                        // Sketchy dashed border
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .stroke(
                                Color.thriveOrange.opacity(0.5),
                                style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [8, 6])
                            )
                            .padding(4)

                        VStack(spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill(Color.white)
                                    .frame(width: 72, height: 72)
                                    .shadow(color: Color.black.opacity(0.06), radius: 8, x: 0, y: 4)

                                Image(systemName: "camera.fill")
                                    .font(.system(size: 24, weight: .bold))
                                    .foregroundStyle(Color.thriveOrange)
                            }

                            Text("ADD PROFILE PHOTO")
                                .font(.system(size: 12, weight: .heavy))
                                .tracking(1.4)
                                .foregroundStyle(Color.black.opacity(0.7))

                            Text("Tap to choose from library")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(height: 220)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private var universitySelector: some View {
        VStack(spacing: 0) {
            // Header / toggle row
            Button {
                let g = UIImpactFeedbackGenerator(style: .light)
                g.impactOccurred()
                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                    isUniversityExpanded.toggle()
                }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "graduationcap")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color.black.opacity(0.55))
                        .frame(width: 22)

                    Text(college.isEmpty ? "Select university" : college)
                        .font(.system(size: 16, weight: college.isEmpty ? .medium : .bold))
                        .foregroundStyle(college.isEmpty ? Color(uiColor: .secondaryLabel) : Color.black)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)

                    Spacer()

                    Image(systemName: "chevron.down")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Color.black.opacity(0.55))
                        .rotationEffect(.degrees(isUniversityExpanded ? 180 : 0))
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 16)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if isUniversityExpanded {
                Divider().padding(.horizontal, 18)

                VStack(spacing: 0) {
                    ForEach(topColleges, id: \.self) { item in
                        Button {
                            college = item
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                isUniversityExpanded = false
                            }
                            let g = UIImpactFeedbackGenerator(style: .light)
                            g.impactOccurred()
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: college == item ? "circle.inset.filled" : "circle")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundStyle(college == item ? Color.thriveOrange : Color.black.opacity(0.25))

                                Text(item)
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(college == item ? Color.thriveOrange : Color.black.opacity(0.85))

                                Spacer()
                            }
                            .padding(.horizontal, 18)
                            .padding(.vertical, 12)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 6)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .background(
            RoundedRectangle(cornerRadius: isUniversityExpanded ? 24 : 28, style: .continuous)
                .fill(Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: isUniversityExpanded ? 24 : 28, style: .continuous)
                .stroke(college.isEmpty ? Color.black.opacity(0.10) : Color.thriveOrange.opacity(0.4), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: isUniversityExpanded ? 24 : 28, style: .continuous))
    }

    // MARK: - Step 3: Interests + Tech Stack

    private var step3View: some View {
        VStack(spacing: 22) {
            chipSection(
                title: "INTERESTS",
                accent: Color.thriveOrange,
                selected: $selectedInterests,
                suggestions: availableInterests
            )

            chipSection(
                title: "TECH STACK",
                accent: Color.black,
                selected: $techStack,
                suggestions: commonTech
            )
        }
    }

    private func chipSection(
        title: String,
        accent: Color,
        selected: Binding<[String]>,
        suggestions: [String]
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text(title)
                    .font(.system(size: 11, weight: .heavy))
                    .tracking(1.4)
                    .foregroundStyle(accent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(accent.opacity(0.10)))

                Spacer()

                if !selected.wrappedValue.isEmpty {
                    Text("\(selected.wrappedValue.count) selected")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundStyle(accent)
                }
            }

            VStack(spacing: 12) {
                if !selected.wrappedValue.isEmpty {
                    FlowLayout(spacing: 8) {
                        ForEach(selected.wrappedValue, id: \.self) { item in
                            Button {
                                let g = UIImpactFeedbackGenerator(style: .light)
                                g.impactOccurred()
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                    selected.wrappedValue.removeAll { $0 == item }
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    Text(item)
                                        .font(.system(size: 13, weight: .heavy))
                                    Image(systemName: "xmark")
                                        .font(.system(size: 9, weight: .black))
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(accent)
                                .foregroundStyle(.white)
                                .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                let remaining = suggestions.filter { !selected.wrappedValue.contains($0) }
                if !remaining.isEmpty {
                    FlowLayout(spacing: 8) {
                        ForEach(remaining, id: \.self) { item in
                            Button {
                                let g = UIImpactFeedbackGenerator(style: .light)
                                g.impactOccurred()
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                    selected.wrappedValue.append(item)
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "plus")
                                        .font(.system(size: 9, weight: .black))
                                    Text(item)
                                        .font(.system(size: 13, weight: .heavy))
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(accent.opacity(0.08))
                                .foregroundStyle(accent)
                                .clipShape(Capsule())
                                .overlay(
                                    Capsule().stroke(accent.opacity(0.18), lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Color.white)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(Color.black.opacity(0.06), lineWidth: 1)
            )
        }
    }

    // MARK: - Reusable Pill Input

    private func pillInput(
        icon: String,
        placeholder: String,
        text: Binding<String>,
        field: SignupField,
        contentType: UITextContentType? = nil,
        keyboardType: UIKeyboardType = .default,
        isSecure: Bool = false,
        trailing: AnyView? = nil,
        submitLabel: SubmitLabel = .return,
        onSubmit: (() -> Void)? = nil
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Color.black.opacity(0.55))
                .frame(width: 22)

            Group {
                if isSecure {
                    SecureField(placeholder, text: text)
                        .textContentType(contentType)
                } else {
                    TextField(placeholder, text: text)
                        .textContentType(contentType)
                        .keyboardType(keyboardType)
                        .autocapitalization(field == .name ? .words : .none)
                        .autocorrectionDisabled(field != .name)
                }
            }
            .font(.system(size: 16, weight: .medium))
            .focused($focusedField, equals: field)
            .submitLabel(submitLabel)
            .onSubmit { onSubmit?() }
            .tint(Color.thriveOrange)

            if let trailing = trailing {
                trailing
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .background(Capsule().fill(Color(uiColor: .systemBackground)))
        .overlay(
            Capsule()
                .stroke(focusedField == field ? Color.thriveOrange.opacity(0.6) : Color.black.opacity(0.10),
                        lineWidth: focusedField == field ? 1.5 : 1)
        )
        .animation(.easeOut(duration: 0.18), value: focusedField)
    }

    private func eyeToggle(isOn: Binding<Bool>) -> some View {
        Button {
            let g = UIImpactFeedbackGenerator(style: .light)
            g.impactOccurred()
            withAnimation(.easeInOut(duration: 0.15)) { isOn.wrappedValue.toggle() }
        } label: {
            Image(systemName: isOn.wrappedValue ? "eye.fill" : "eye.slash.fill")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.black.opacity(0.55))
                .frame(width: 24, height: 24)
                .contentTransition(.symbolEffect(.replace))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Validation

    private var isStep1FormFilled: Bool {
        // Relaxed: any well-formed email is accepted. College-email is no longer
        // required at sign-up — instead it's checked when a user tries to
        // register for an event (see EventDetailView). This lets non-college
        // users sign up and use the social / chat features.
        !name.isEmpty
            && !email.isEmpty
            && email.isValidEmail
            && password.count >= 6
            && password == confirmPassword
            && agreedToTerms
    }

    private var isButtonEnabled: Bool {
        switch currentStep {
        case 1:
            if !isEmailVerified { return isStep1FormFilled }
            return isStep1FormFilled && isEmailVerified
        case 2:
            return !phoneNumber.isEmpty && !college.isEmpty
        case 3:
            return true
        default:
            return false
        }
    }

    private func isCollegeEmail(_ email: String) -> Bool {
        AppConstants.Validation.isCollegeEmail(email)
    }
}

// MARK: - Sketchy Progress Indicator

private struct SignupProgressIndicator: View {
    let currentStep: Int
    let total: Int

    var body: some View {
        GeometryReader { geo in
            let dotSize: CGFloat = 18
            let count = CGFloat(total)
            let spacing = (geo.size.width - dotSize * count) / (count - 1)

            ZStack(alignment: .leading) {
                // Sketchy connector line behind dots
                Path { path in
                    let y = geo.size.height / 2
                    path.move(to: CGPoint(x: dotSize / 2, y: y))
                    let endX = geo.size.width - dotSize / 2
                    let steps = 40
                    for i in 1...steps {
                        let t = CGFloat(i) / CGFloat(steps)
                        let x = dotSize / 2 + (endX - dotSize / 2) * t
                        let wob = sin(Double(t) * 14) * 0.8
                        path.addLine(to: CGPoint(x: x, y: y + CGFloat(wob)))
                    }
                }
                .stroke(Color.black.opacity(0.12),
                        style: StrokeStyle(lineWidth: 1.4, lineCap: .round))

                // Filled progress line up to current step
                Path { path in
                    let y = geo.size.height / 2
                    let endIndex = max(0, currentStep - 1)
                    let endX = dotSize / 2 + CGFloat(endIndex) * (dotSize + spacing)
                    path.move(to: CGPoint(x: dotSize / 2, y: y))
                    let steps = 40
                    for i in 1...steps {
                        let t = CGFloat(i) / CGFloat(steps)
                        let x = dotSize / 2 + (endX - dotSize / 2) * t
                        let wob = sin(Double(t) * 14) * 0.8
                        path.addLine(to: CGPoint(x: x, y: y + CGFloat(wob)))
                    }
                }
                .stroke(Color.thriveOrange,
                        style: StrokeStyle(lineWidth: 2, lineCap: .round))

                // Dots
                HStack(spacing: spacing) {
                    ForEach(0..<total, id: \.self) { i in
                        let stepNumber = i + 1
                        let isActive = stepNumber <= currentStep
                        let isCurrent = stepNumber == currentStep

                        ZStack {
                            Circle()
                                .fill(isActive ? Color.thriveOrange : Color.white)
                                .frame(width: dotSize, height: dotSize)

                            Circle()
                                .stroke(isActive ? Color.thriveOrange : Color.black.opacity(0.18),
                                        lineWidth: isCurrent ? 2 : 1.2)
                                .frame(width: dotSize, height: dotSize)

                            if isActive && !isCurrent {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 9, weight: .black))
                                    .foregroundStyle(.white)
                            } else {
                                Text("\(stepNumber)")
                                    .font(.system(size: 10, weight: .black))
                                    .foregroundStyle(isCurrent ? Color.white : Color.black.opacity(0.5))
                            }
                        }
                        .scaleEffect(isCurrent ? 1.15 : 1)
                        .animation(.spring(response: 0.4, dampingFraction: 0.7), value: currentStep)
                    }
                }
            }
        }
    }
}

// MARK: - Pressable Style

private struct SignupPressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.easeOut(duration: 0.18), value: configuration.isPressed)
    }
}

// MARK: - Legacy Compatibility (still used by other call-sites if any)

struct SignUpInputCard: View {
    let label: String
    let icon: String
    @Binding var text: String
    let placeholder: String
    var contentType: UITextContentType? = nil
    var keyboardType: UIKeyboardType = .default

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Color.black.opacity(0.55))
                .frame(width: 22)

            TextField(placeholder, text: $text)
                .font(.system(size: 16, weight: .medium))
                .textContentType(contentType)
                .keyboardType(keyboardType)
                .autocapitalization(.none)
                .tint(Color.thriveOrange)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .background(Capsule().fill(Color(uiColor: .systemBackground)))
        .overlay(Capsule().stroke(Color.black.opacity(0.10), lineWidth: 1))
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
            ZStack {
                Color.white.ignoresSafeArea()

                VStack(spacing: 24) {
                    // Header
                    VStack(spacing: 8) {
                        Text("Check your")
                            .font(.system(size: 26, weight: .heavy))
                            .foregroundStyle(.black)
                        Text("inbox.")
                            .font(.system(size: 26, weight: .heavy))
                            .foregroundStyle(Color.thriveOrange)

                        HStack(spacing: 6) {
                            Image(systemName: "envelope.fill")
                                .font(.system(size: 10, weight: .black))
                                .foregroundStyle(.secondary)
                            Text(email)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Capsule().fill(Color(uiColor: .systemGray6)))
                        .padding(.top, 4)
                    }
                    .padding(.top, 8)

                    // 6-Digit Input
                    ZStack {
                        TextField("", text: $otpInput)
                            .keyboardType(.numberPad)
                            .textContentType(.oneTimeCode)
                            .focused($isFocused)
                            .opacity(0)
                            .frame(width: 1, height: 1)
                            .onChange(of: otpInput) { _, newValue in
                                if newValue.count > 6 {
                                    otpInput = String(newValue.prefix(6))
                                }
                            }

                        HStack(spacing: 10) {
                            ForEach(0..<6, id: \.self) { index in
                                otpBox(at: index)
                            }
                        }
                    }
                    .onTapGesture { isFocused = true }
                    .padding(.horizontal, 12)

                    if let error = errorMessage {
                        HStack(spacing: 6) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 11, weight: .bold))
                            Text(error)
                                .font(.system(size: 12, weight: .heavy))
                        }
                        .foregroundStyle(.red)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(Color.red.opacity(0.10)))
                    }

                    Spacer()

                    // Verify button (orange)
                    Button {
                        let generator = UIImpactFeedbackGenerator(style: .heavy)
                        generator.impactOccurred()
                        isLoading = true

                        if authViewModel.verifyOTP(otpInput) {
                            isVerified = true
                            isLoading = false
                            onDismiss()
                        } else {
                            isLoading = false
                            errorMessage = "Invalid code. Please try again."
                            let errorGen = UINotificationFeedbackGenerator()
                            errorGen.notificationOccurred(.error)
                        }
                    } label: {
                        ZStack {
                            if isLoading {
                                ProgressView().progressViewStyle(.circular).tint(.white)
                            } else {
                                Text("Verify Email")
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
                                        colors: otpInput.count == 6
                                            ? [Color.thriveOrange, Color.thriveOrange.opacity(0.88)]
                                            : [Color.thriveOrange.opacity(0.50), Color.thriveOrange.opacity(0.40)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                        )
                        .shadow(color: Color.thriveOrange.opacity(otpInput.count == 6 ? 0.32 : 0.10), radius: 14, x: 0, y: 8)
                    }
                    .buttonStyle(SignupPressableStyle())
                    .disabled(otpInput.count != 6 || isLoading)

                    // Resend
                    Button {
                        Task {
                            try? await authViewModel.sendOTP(to: email)
                            isFocused = true
                            otpInput = ""
                            errorMessage = nil
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text("Didn't receive it?")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.secondary)
                            Text("Resend code")
                                .font(.system(size: 13, weight: .heavy))
                                .foregroundStyle(Color.thriveOrange)
                        }
                    }
                    .buttonStyle(.plain)
                    .padding(.bottom, 8)
                }
                .padding(24)
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { onDismiss() }
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.black)
                }
            }
            .onAppear { isFocused = true }
        }
    }

    private func otpBox(at index: Int) -> some View {
        let isFilled = otpInput.count > index
        let char: String = {
            guard isFilled else { return "" }
            let charIndex = otpInput.index(otpInput.startIndex, offsetBy: index)
            return String(otpInput[charIndex])
        }()
        let isCurrent = otpInput.count == index

        return ZStack {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color.black.opacity(0.04), radius: 4, x: 0, y: 2)

            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(
                    isFilled ? Color.thriveOrange :
                        (isCurrent ? Color.thriveOrange.opacity(0.5) : Color.black.opacity(0.10)),
                    lineWidth: isFilled || isCurrent ? 2 : 1
                )

            if isFilled {
                Text(char)
                    .font(.system(size: 26, weight: .black))
                    .foregroundStyle(.black)
                    .transition(.scale.combined(with: .opacity))
            } else if isCurrent {
                RoundedRectangle(cornerRadius: 1)
                    .fill(Color.thriveOrange)
                    .frame(width: 2, height: 22)
            }
        }
        .frame(width: 46, height: 56)
        .animation(.easeOut(duration: 0.15), value: isFilled)
    }
}
