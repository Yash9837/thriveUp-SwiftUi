//
//  WelcomeOnboardingView.swift
//  ThriveUp
//
//  Created for Aesthetic Onboarding Flow
//

import SwiftUI

//
//  WelcomeOnboardingView.swift
//  ThriveUp
//
//  Created for Aesthetic Onboarding Flow
//

import SwiftUI

struct WelcomeOnboardingView: View {
    @AppStorage("hasSeenWelcomeScreens") private var hasSeenWelcomeScreens = false
    @State private var currentPage = 0
    
    // Onboarding Data Model
    struct OnboardingPageID: Identifiable {
        let id = UUID()
        let image: String
        let title: String
        let subtitle: String
        var isSystemImage: Bool = true
        let accentColor: Color = .thriveOrange
    }
    
    let pages: [OnboardingPageID] = [
        OnboardingPageID(
            image: "onboarding1",
            title: "Discover Events",
            subtitle: "Find local gatherings that spark your interest and fuel your passion.",
            isSystemImage: false
        ),
        OnboardingPageID(
            image: "onboarding2",
            title: "Connect & Chat",
            subtitle: "Build meaningful relationships with like-minded people in your community.",
            isSystemImage: false
        ),
        OnboardingPageID(
            image: "onboarding3",
            title: "Thrive Together",
            subtitle: "Join a community dedicated to growth, engagement, and shared experiences.",
            isSystemImage: false
        )
    ]
    
    var body: some View {
        ZStack {
            // MARK: - 1. Clean Solid White Background
            Color.white.ignoresSafeArea()
            
            // Soft Light Leaks (Studio Lighting)
            GeometryReader { proxy in
                let size = proxy.size
                
                // Top Right Warm Glow
                Circle()
                    .fill(Color.thriveOrange.opacity(0.08))
                    .frame(width: size.width * 1.2, height: size.width * 1.2)
                    .blur(radius: 100)
                    .offset(x: size.width * 0.3, y: -size.height * 0.2)
                
                // Bottom Left Cool Fill (Depth)
                Circle()
                    .fill(Color.white) // Use white overlay to soften
                    .frame(width: size.width, height: size.width)
                    .blur(radius: 50)
            }
            .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // MARK: - 2. Skip Button
                HStack {
                    Spacer()
                    Button {
                        completeOnboarding()
                    } label: {
                        Text("Skip")
                            .font(.system(size: 17, weight: .semibold, design: .rounded))
                            .foregroundStyle(Color.gray.opacity(0.6))
                    }
                    .padding(.top, 60)
                    .padding(.trailing, 30)
                }
                
                Spacer()
                
                // MARK: - 3. Floating Content Area
                TabView(selection: $currentPage) {
                    ForEach(0..<pages.count, id: \.self) { index in
                        OnboardingCard(page: pages[index])
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .frame(height: 550) // Generous height for "Airy" feel
                
                Spacer()
                
                // MARK: - 4. Controls (Indicators & Button)
                VStack(spacing: 40) {
                    // Modern Pill Indicators
                    HStack(spacing: 8) {
                        ForEach(0..<pages.count, id: \.self) { index in
                            Capsule()
                                .fill(currentPage == index ? Color.thriveOrange : Color.gray.opacity(0.2))
                                .frame(width: currentPage == index ? 32 : 8, height: 8)
                                .shadow(color: currentPage == index ? Color.thriveOrange.opacity(0.4) : .clear, radius: 4, y: 2)
                                .animation(.spring(response: 0.4, dampingFraction: 0.7), value: currentPage)
                        }
                    }
                    
                    // Floating Glass Button
                    Button {
                        if currentPage < pages.count - 1 {
                            withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                                currentPage += 1
                            }
                        } else {
                            completeOnboarding()
                        }
                    } label: {
                        HStack(spacing: 12) {
                            Text(currentPage == pages.count - 1 ? "Get Started" : "Continue")
                                .font(.system(size: 18, weight: .bold, design: .rounded))
                            
                            if currentPage != pages.count - 1 {
                                Image(systemName: "arrow.right")
                                    .font(.system(size: 16, weight: .bold))
                            }
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 60)
                        .background(
                            ZStack {
                                Color.thriveOrange
                                
                                // Inner Light Rim
                                RoundedRectangle(cornerRadius: 30)
                                    .stroke(Color.white.opacity(0.2), lineWidth: 1)
                            }
                        )
                        .clipShape(Capsule())
                        // Vibrant glowing shadow
                        .shadow(color: Color.thriveOrange.opacity(0.4), radius: 20, x: 0, y: 10)
                        .shadow(color: Color.thriveOrange.opacity(0.2), radius: 5, x: 0, y: 2)
                    }
                    .padding(.horizontal, 32)
                }
                .padding(.bottom, 60)
            }
        }
        .transition(.opacity)
    }
    
    private func completeOnboarding() {
        withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
            hasSeenWelcomeScreens = true
        }
    }
}

// MARK: - Reusable Card View
struct OnboardingCard: View {
    let page: WelcomeOnboardingView.OnboardingPageID
    @State private var isAnimating = false
    
    var body: some View {
        VStack(spacing: 32) {
             // 1. Floating Icon Island
            ZStack {
                // Matte White Card (Weightless)
                RoundedRectangle(cornerRadius: 40, style: .continuous)
                    .fill(Color.white)
                    // Ultra-soft diffused ambient shadow (Illusion of floating)
                    .shadow(color: Color.black.opacity(0.04), radius: 30, x: 0, y: 15)
                    .shadow(color: Color.black.opacity(0.02), radius: 10, x: 0, y: 5)
                    .frame(width: 200, height: 200)
                
                // Icon with Inner Glow
                if page.isSystemImage {
                    Image(systemName: page.image)
                        .font(.system(size: 80))
                        .foregroundStyle(Color.thriveOrange)
                        .shadow(color: Color.thriveOrange.opacity(0.5), radius: 20, x: 0, y: 10)
                        .scaleEffect(isAnimating ? 1.0 : 0.8)
                        .opacity(isAnimating ? 1 : 0)
                } else {
                    Image(page.image)
                        .resizable()
                        .scaledToFit()
                        .frame(height: 190)
//                        .shadow(color: Color.thriveOrange.opacity(0.3), radius: 20, x: 0, y: 10)
                        .scaleEffect(isAnimating ? 1.0 : 0.8)
                        .opacity(isAnimating ? 1 : 0)
                }
            }
            .padding(.bottom, 10)
            .offset(y: isAnimating ? 0 : -20) // Floating animation
            
            // 2. Typography
            VStack(spacing: 16) {
                Text(page.title)
                    .font(.system(size: 36, weight: .black, design: .rounded))
                    .foregroundStyle(Color.black)
                    .multilineTextAlignment(.center)
                    .offset(y: isAnimating ? 0 : 20)
                    .opacity(isAnimating ? 1 : 0)
                
                Text(page.subtitle)
                    .font(.system(size: 18, weight: .medium, design: .rounded))
                    .foregroundStyle(Color.gray) // Dark Grey Body
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                    .lineSpacing(6)
                    .offset(y: isAnimating ? 0 : 20)
                    .opacity(isAnimating ? 1 : 0)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.7, dampingFraction: 0.7).delay(0.1)) {
                isAnimating = true
            }
        }
    }
}

#Preview {
    WelcomeOnboardingView()
}
