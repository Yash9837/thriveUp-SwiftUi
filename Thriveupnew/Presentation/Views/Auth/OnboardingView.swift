//
//  OnboardingView.swift
//  ThriveUp
//
//  Post-signup onboarding (Welcome → Interests → Tech Stack)
//  Matched to the new auth design language:
//    • Sticky top bar with sketchy step progress
//    • Two-line punchy heading with orange highlight
//    • Capsule chip selection with orange (interests) + black (tech) accents
//    • Sticky bottom orange-gradient CTA
//

import SwiftUI

struct OnboardingView: View {

    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var currentStep = 0
    @State private var selectedInterests: Set<String> = []
    @State private var selectedTechStack: Set<String> = []
    @State private var isCompleting = false

    private let totalSteps = 3
    private let interests = AppConstants.eventCategories
    private let techOptions = AppConstants.techStack

    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()

            // Soft warm wash
            RadialGradient(
                colors: [Color.thriveOrange.opacity(0.08), Color.clear],
                center: .top,
                startRadius: 30,
                endRadius: 500
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                // Sticky top
                topBar
                    .padding(.horizontal, 24)
                    .padding(.top, 8)
                    .padding(.bottom, 18)
                    .background(Color.white.opacity(0.95))

                // Steps
                Group {
                    if currentStep == 0 {
                        welcomeStep
                            .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                                    removal: .move(edge: .leading).combined(with: .opacity)))
                    } else if currentStep == 1 {
                        interestsStep
                            .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                                    removal: .move(edge: .leading).combined(with: .opacity)))
                    } else {
                        techStep
                            .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                                    removal: .move(edge: .leading).combined(with: .opacity)))
                    }
                }
                .frame(maxHeight: .infinity)

                // Sticky bottom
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
        .interactiveDismissDisabled()
        .ignoresSafeArea(.keyboard, edges: .bottom)
    }

    // MARK: - Top Bar

    private var topBar: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Step pill
            HStack {
                Spacer()
                HStack(spacing: 4) {
                    Text("STEP")
                        .font(.system(size: 10, weight: .heavy))
                        .tracking(1.5)
                        .foregroundStyle(Color.black.opacity(0.5))
                    Text("\(currentStep + 1)")
                        .font(.system(size: 12, weight: .black))
                        .foregroundStyle(Color.thriveOrange)
                    Text("OF \(totalSteps)")
                        .font(.system(size: 10, weight: .heavy))
                        .tracking(1.5)
                        .foregroundStyle(Color.black.opacity(0.5))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color(uiColor: .systemGray6))
                .clipShape(Capsule())
            }

            // Sketchy progress
            OnboardingSketchyProgress(currentStep: currentStep + 1, total: totalSteps)
                .frame(height: 22)

            // Two-line heading
            VStack(alignment: .leading, spacing: -2) {
                Text(headingTop)
                    .font(.system(size: 28, weight: .heavy))
                    .foregroundStyle(Color.black)
                    .id("ot\(currentStep)")
                    .transition(.opacity)

                Text(headingHighlight)
                    .font(.system(size: 28, weight: .heavy))
                    .foregroundStyle(Color.thriveOrange)
                    .id("oh\(currentStep)")
                    .transition(.opacity)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // Subtitle
            Text(subtitle)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Color.black.opacity(0.55))
                .id("os\(currentStep)")
                .transition(.opacity)
        }
    }

    private var headingTop: String {
        switch currentStep {
        case 0: return "Welcome to"
        case 1: return "What are you"
        default: return "What's your"
        }
    }

    private var headingHighlight: String {
        switch currentStep {
        case 0: return "ThriveUp."
        case 1: return "into?"
        default: return "stack?"
        }
    }

    private var subtitle: String {
        switch currentStep {
        case 0: return "Let's set up your feed in two quick steps."
        case 1: return "Pick at least 3 — we'll tune your feed accordingly."
        default: return "Pick the tools you build (or want to build) with."
        }
    }

    // MARK: - Bottom Bar

    private var bottomBar: some View {
        VStack(spacing: 10) {
            Button(action: handlePrimary) {
                ZStack {
                    if isCompleting {
                        ProgressView().progressViewStyle(.circular).tint(.white)
                    } else {
                        HStack(spacing: 8) {
                            Text(primaryTitle)
                                .font(.system(size: 17, weight: .bold))
                                .foregroundStyle(Color.white)

                            if currentStep == totalSteps - 1 {
                                Image(systemName: "sparkles")
                                    .font(.system(size: 14, weight: .black))
                                    .foregroundStyle(Color.white)
                            } else {
                                Image(systemName: "arrow.right")
                                    .font(.system(size: 14, weight: .black))
                                    .foregroundStyle(Color.white)
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(
                    Capsule().fill(
                        LinearGradient(
                            colors: canProceed
                                ? [Color.thriveOrange, Color.thriveOrange.opacity(0.88)]
                                : [Color.thriveOrange.opacity(0.50), Color.thriveOrange.opacity(0.40)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                )
                .shadow(color: Color.thriveOrange.opacity(canProceed ? 0.32 : 0.10), radius: 14, x: 0, y: 8)
            }
            .buttonStyle(OnboardingPressableStyle())
            .disabled(!canProceed || isCompleting)

            if currentStep > 0 {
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
                    .foregroundStyle(Color.black.opacity(0.5))
                }
                .buttonStyle(.plain)
            } else {
                // Spacer to maintain consistent bottom-bar height
                Color.clear.frame(height: 17)
            }
        }
    }

    private var primaryTitle: String {
        switch currentStep {
        case 0: return "Let's go"
        case totalSteps - 1: return isCompleting ? "Setting up…" : "Finish"
        default: return "Continue"
        }
    }

    private var canProceed: Bool {
        switch currentStep {
        case 0: return true
        case 1: return selectedInterests.count >= 3
        case 2: return !selectedTechStack.isEmpty
        default: return false
        }
    }

    private func handlePrimary() {
        let g = UIImpactFeedbackGenerator(style: .heavy)
        g.impactOccurred()

        if currentStep < totalSteps - 1 {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                currentStep += 1
            }
        } else {
            completeOnboarding()
        }
    }

    private func completeOnboarding() {
        isCompleting = true
        Task {
            try? await authViewModel.completeOnboarding(
                interests: Array(selectedInterests),
                techStack: Array(selectedTechStack)
            )
            isCompleting = false
        }
    }

    // MARK: - Step 0: Welcome

    private var welcomeStep: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 24) {
                // Hero illustration
                WelcomeHeroIllustration()
                    .frame(height: 240)
                    .padding(.horizontal, 16)
                    .padding(.top, 8)

                // Feature list
                VStack(spacing: 12) {
                    featureRow(
                        icon: "calendar.badge.checkmark",
                        title: "Discover events",
                        subtitle: "Curated to your interests"
                    )
                    featureRow(
                        icon: "person.2.fill",
                        title: "Connect & vibe",
                        subtitle: "Chat, plan, show up together"
                    )
                    featureRow(
                        icon: "trophy.fill",
                        title: "Level up",
                        subtitle: "Hackathons, fests, all the action"
                    )
                }
                .padding(.horizontal, 24)

                Color.clear.frame(height: 12)
            }
        }
    }

    private func featureRow(icon: String, title: String, subtitle: String) -> some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color.thriveOrange.opacity(0.12))
                    .frame(width: 46, height: 46)
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .heavy))
                    .foregroundStyle(Color.thriveOrange)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 15, weight: .heavy))
                    .foregroundStyle(Color.black)
                Text(subtitle)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.black.opacity(0.55))
            }

            Spacer()
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.black.opacity(0.06), lineWidth: 1)
        )
    }

    // MARK: - Step 1: Interests

    private var interestsStep: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                chipSelectionGrid(
                    options: interests,
                    selection: $selectedInterests,
                    accent: Color.thriveOrange
                )
                .padding(.horizontal, 24)
                .padding(.top, 8)

                if !selectedInterests.isEmpty {
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 11, weight: .bold))
                        Text("\(selectedInterests.count) selected")
                            .font(.system(size: 12, weight: .heavy))
                    }
                    .foregroundStyle(Color.thriveOrange)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(Color.thriveOrange.opacity(0.10)))
                    .transition(.scale.combined(with: .opacity))
                }

                if selectedInterests.count < 3 {
                    Text("Pick at least \(3 - selectedInterests.count) more")
                        .font(.system(size: 12, weight: .heavy))
                        .foregroundStyle(Color.black.opacity(0.45))
                }

                Color.clear.frame(height: 8)
            }
        }
    }

    // MARK: - Step 2: Tech Stack

    private var techStep: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                chipSelectionGrid(
                    options: techOptions,
                    selection: $selectedTechStack,
                    accent: Color.black
                )
                .padding(.horizontal, 24)
                .padding(.top, 8)

                if !selectedTechStack.isEmpty {
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 11, weight: .bold))
                        Text("\(selectedTechStack.count) selected")
                            .font(.system(size: 12, weight: .heavy))
                    }
                    .foregroundStyle(Color.black)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(Color.black.opacity(0.08)))
                    .transition(.scale.combined(with: .opacity))
                }

                Color.clear.frame(height: 8)
            }
        }
    }

    // MARK: - Chip Grid

    private func chipSelectionGrid(
        options: [String],
        selection: Binding<Set<String>>,
        accent: Color
    ) -> some View {
        FlowLayout(spacing: 10) {
            ForEach(options, id: \.self) { option in
                let isSelected = selection.wrappedValue.contains(option)

                Button {
                    let g = UIImpactFeedbackGenerator(style: .light)
                    g.impactOccurred()
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                        if isSelected {
                            selection.wrappedValue.remove(option)
                        } else {
                            selection.wrappedValue.insert(option)
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        if isSelected {
                            Image(systemName: "checkmark")
                                .font(.system(size: 10, weight: .black))
                        } else {
                            Image(systemName: "plus")
                                .font(.system(size: 10, weight: .black))
                        }
                        Text(option)
                            .font(.system(size: 14, weight: .heavy))
                    }
                    .foregroundStyle(isSelected ? Color.white : accent)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(
                        Capsule().fill(isSelected ? accent : accent.opacity(0.08))
                    )
                    .overlay(
                        Capsule().stroke(isSelected ? Color.clear : accent.opacity(0.20), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// MARK: - Welcome Hero Illustration (custom doodle)

private struct WelcomeHeroIllustration: View {
    @State private var bob = false

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            ZStack {
                // Spotlight
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.thriveOrange.opacity(0.30), Color.clear],
                            center: .center, startRadius: 10, endRadius: w * 0.5
                        )
                    )
                    .frame(width: w * 0.85, height: w * 0.85)
                    .position(x: w / 2, y: h * 0.55)

                // Sketchy oval
                WelcomeOval(jitter: 4, seed: 42, steps: 90)
                    .stroke(Color.thriveOrange,
                            style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round))
                    .frame(width: w * 0.6, height: h * 0.55)
                    .position(x: w * 0.5, y: h * 0.5)

                WelcomeOval(jitter: 5, seed: 17, steps: 90)
                    .stroke(Color.thriveOrange.opacity(0.30),
                            style: StrokeStyle(lineWidth: 1.4, lineCap: .round, lineJoin: .round))
                    .frame(width: w * 0.55, height: h * 0.5)
                    .position(x: w * 0.5, y: h * 0.5)

                // Centered "ThriveUp" wordmark with subtitle
                VStack(spacing: 4) {
                    Text("ThriveUp")
                        .font(.system(size: 36, weight: .black))
                        .foregroundStyle(Color.black)
                        .tracking(-1)

                    HStack(spacing: 5) {
                        Image(systemName: "sparkle")
                            .font(.system(size: 8, weight: .black))
                            .foregroundStyle(Color.thriveOrange)
                        Text("LET'S GO")
                            .font(.system(size: 10, weight: .heavy))
                            .tracking(1.6)
                            .foregroundStyle(Color.thriveOrange)
                        Image(systemName: "sparkle")
                            .font(.system(size: 8, weight: .black))
                            .foregroundStyle(Color.thriveOrange)
                    }
                }
                .position(x: w * 0.5, y: h * 0.5)

                // Floating doodles
                doodle("party.popper.fill", color: Color.thriveOrange, size: 28)
                    .position(x: w * 0.15, y: h * 0.20)
                    .offset(y: bob ? -5 : 5)
                    .rotationEffect(.degrees(-18))

                doodle("sparkles", color: Color.thriveOrange, size: 24)
                    .position(x: w * 0.85, y: h * 0.18)
                    .offset(y: bob ? 5 : -5)

                doodle("music.note", color: Color.black, size: 18)
                    .position(x: w * 0.10, y: h * 0.78)
                    .offset(y: bob ? 4 : -4)
                    .rotationEffect(.degrees(-12))

                doodle("heart.fill", color: Color.thriveOrange, size: 16)
                    .position(x: w * 0.88, y: h * 0.78)
                    .offset(y: bob ? -4 : 4)

                doodle("star.fill", color: Color.black, size: 14)
                    .position(x: w * 0.50, y: h * 0.10)
                    .offset(y: bob ? -3 : 3)

                // Confetti
                confetti(in: CGSize(width: w, height: h))
            }
            .onAppear {
                withAnimation(.easeInOut(duration: 2.6).repeatForever(autoreverses: true)) { bob = true }
            }
        }
    }

    private func doodle(_ symbol: String, color: Color, size: CGFloat) -> some View {
        Image(systemName: symbol)
            .font(.system(size: size, weight: .black))
            .foregroundStyle(color)
            .shadow(color: color.opacity(0.20), radius: 4, x: 0, y: 2)
    }

    private func confetti(in size: CGSize) -> some View {
        let dots: [(CGFloat, CGFloat, Color, CGFloat)] = [
            (0.06, 0.40, Color.thriveOrange, 4),
            (0.94, 0.40, Color.black, 3),
            (0.30, 0.08, Color.thriveOrange.opacity(0.6), 4),
            (0.70, 0.08, Color.black.opacity(0.5), 3),
            (0.20, 0.92, Color.thriveOrange, 4),
            (0.80, 0.92, Color.thriveOrange.opacity(0.6), 4)
        ]
        return ZStack {
            ForEach(0..<dots.count, id: \.self) { i in
                Circle()
                    .fill(dots[i].2)
                    .frame(width: dots[i].3, height: dots[i].3)
                    .position(x: size.width * dots[i].0, y: size.height * dots[i].1)
                    .offset(y: bob ? -2 : 2)
            }
        }
    }
}

// MARK: - Sketchy Progress Indicator

private struct OnboardingSketchyProgress: View {
    let currentStep: Int
    let total: Int

    var body: some View {
        GeometryReader { geo in
            let dotSize: CGFloat = 18
            let count = CGFloat(total)
            let spacing = (geo.size.width - dotSize * count) / (count - 1)

            ZStack(alignment: .leading) {
                // Sketchy connector behind dots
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

                // Filled progress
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
                                    .foregroundStyle(Color.white)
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

private struct WelcomeOval: Shape {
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

private struct OnboardingPressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.easeOut(duration: 0.18), value: configuration.isPressed)
    }
}

#Preview {
    OnboardingView()
        .environmentObject(AuthViewModel())
}
