//
//  OnboardingView.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import SwiftUI

struct OnboardingView: View {
    
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var currentStep = 0
    @State private var selectedInterests: Set<String> = []
    @State private var selectedTechStack: Set<String> = []
    @State private var isCompleting = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Progress Indicator
            ProgressView(value: Double(currentStep + 1), total: 3)
                .tint(.brandPrimary)
                .padding()
            
            TabView(selection: $currentStep) {
                // Welcome Screen
                WelcomeOnboardingStep()
                    .tag(0)
                
                // Interests Selection
                InterestsSelectionView(selectedInterests: $selectedInterests)
                    .tag(1)
                
                // Tech Stack Selection
                TechStackSelectionView(selectedTechStack: $selectedTechStack)
                    .tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .disabled(isCompleting)
            
            // Navigation Buttons
            HStack(spacing: 16) {
                if currentStep > 0 {
                    Button {
                        withAnimation {
                            currentStep -= 1
                        }
                    } label: {
                        Text("Back")
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(Color(.systemGray5))
                            .foregroundColor(.primary)
                            .cornerRadius(12)
                    }
                }
                
                Button {
                    if currentStep < 2 {
                        withAnimation {
                            currentStep += 1
                        }
                    } else {
                        completeOnboarding()
                    }
                } label: {
                    if isCompleting {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    } else {
                        Text(currentStep == 2 ? "Get Started" : "Next")
                            .fontWeight(.semibold)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(canProceed ? Color.brandPrimary : Color.gray)
                .foregroundColor(.white)
                .cornerRadius(12)
                .disabled(!canProceed || isCompleting)
            }
            .padding()
        }
        .interactiveDismissDisabled()
    }
    
    private var canProceed: Bool {
        switch currentStep {
        case 0:
            return true
        case 1:
            return !selectedInterests.isEmpty
        case 2:
            return !selectedTechStack.isEmpty
        default:
            return false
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
}

// MARK: - Welcome Step

struct WelcomeOnboardingStep: View {
    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            
            Image(systemName: "sparkles")
                .font(.system(size: 80))
                .foregroundColor(.brandPrimary)
            
            VStack(spacing: 12) {
                Text("Welcome to ThriveUp!")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .multilineTextAlignment(.center)
                
                Text("Discover events, connect with like-minded people, and grow your network")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
            
            Spacer()
            
            VStack(alignment: .leading, spacing: 16) {
                OnboardingFeatureRow(
                    icon: "calendar.badge.checkmark",
                    title: "Discover Events",
                    description: "Find events tailored to your interests"
                )
                
                OnboardingFeatureRow(
                    icon: "person.2.fill",
                    title: "Connect",
                    description: "Network with professionals and enthusiasts"
                )
                
                OnboardingFeatureRow(
                    icon: "trophy.fill",
                    title: "Participate",
                    description: "Join hackathons and community challenges"
                )
            }
            .padding(.horizontal, 32)
            
            Spacer()
        }
    }
}

struct OnboardingFeatureRow: View {
    let icon: String
    let title: String
    let description: String
    
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(.brandPrimary)
                .frame(width: 40)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }
}

// MARK: - Interests Selection

struct InterestsSelectionView: View {
    
    @Binding var selectedInterests: Set<String>
    
    let interests = AppConstants.eventCategories
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 12) {
                    Image(systemName: "heart.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.brandPrimary)
                    
                    Text("What are you interested in?")
                        .font(.title2)
                        .fontWeight(.bold)
                        .multilineTextAlignment(.center)
                    
                    Text("Select at least 3 interests to personalize your feed")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 32)
                
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 100))], spacing: 12) {
                    ForEach(interests, id: \.self) { interest in
                        InterestChip(
                            interest: interest,
                            isSelected: selectedInterests.contains(interest)
                        ) {
                            if selectedInterests.contains(interest) {
                                selectedInterests.remove(interest)
                            } else {
                                selectedInterests.insert(interest)
                            }
                        }
                    }
                }
                .padding(.horizontal, 24)
                
                if !selectedInterests.isEmpty {
                    Text("\(selectedInterests.count) selected")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
    }
}

struct InterestChip: View {
    let interest: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(interest)
                .font(.subheadline)
                .fontWeight(.medium)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity)
                .background(isSelected ? Color.brandPrimary : Color(.systemGray6))
                .foregroundColor(isSelected ? .white : .primary)
                .cornerRadius(20)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(isSelected ? Color.brandPrimary : Color.clear, lineWidth: 2)
                )
        }
    }
}

// MARK: - Tech Stack Selection

struct TechStackSelectionView: View {
    
    @Binding var selectedTechStack: Set<String>
    
    let techStack = AppConstants.techStack
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 12) {
                    Image(systemName: "terminal.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.brandPrimary)
                    
                    Text("What's your tech stack?")
                        .font(.title2)
                        .fontWeight(.bold)
                        .multilineTextAlignment(.center)
                    
                    Text("Select technologies you're interested in or working with")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 32)
                
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 100))], spacing: 12) {
                    ForEach(techStack, id: \.self) { tech in
                        TechStackChip(
                            tech: tech,
                            isSelected: selectedTechStack.contains(tech)
                        ) {
                            if selectedTechStack.contains(tech) {
                                selectedTechStack.remove(tech)
                            } else {
                                selectedTechStack.insert(tech)
                            }
                        }
                    }
                }
                .padding(.horizontal, 24)
                
                if !selectedTechStack.isEmpty {
                    Text("\(selectedTechStack.count) selected")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
    }
}

struct TechStackChip: View {
    let tech: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(tech)
                .font(.subheadline)
                .fontWeight(.medium)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity)
                .background(isSelected ? Color.brandPrimary : Color(.systemGray6))
                .foregroundColor(isSelected ? .white : .primary)
                .cornerRadius(20)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(isSelected ? Color.brandPrimary : Color.clear, lineWidth: 2)
                )
        }
    }
}

#Preview {
    OnboardingView()
        .environmentObject(AuthViewModel())
}
