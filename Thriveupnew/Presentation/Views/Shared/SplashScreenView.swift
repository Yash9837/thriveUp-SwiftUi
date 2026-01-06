//
//  SplashScreenView.swift
//  ThriveUp
//
//  Created for Aesthetic Orange Theme
//

import SwiftUI

struct SplashScreenView: View {
    @State private var startAnimation = false
    @State private var showText = false
    
    var body: some View {
        ZStack {
            // MARK: - Background
            Color.thriveOrange // Custom Orange Theme
                .ignoresSafeArea()
            
            // Optional Gradient Overlay for depth
            LinearGradient(
                colors: [
                    .white.opacity(0.1),
                    .black.opacity(0.05)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // MARK: - Logo Animation
                ZStack {
                    // Main Logo
                    Image("logo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 150, height: 150)
                        .clipShape(Circle()) // Round the square logo
//                        .shadow(color: .black.opacity(0.15), radius: 10, x: 0, y: 5)
                        .scaleEffect(startAnimation ? 1.0 : 0.6)
                        .opacity(startAnimation ? 1 : 0)
                }
                
                // MARK: - App Title
                VStack(spacing: 8) {
                    Text("ThriveUp")
                        .font(.system(size: 52, weight: .bold, design: .serif)) // Serif Font
                        .foregroundStyle(.white)
                        .tracking(2)
                        .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 2)
                    
                    Text("Connect. Engage. Thrive.")
                        .font(.system(size: 16, weight: .medium, design: .serif)) // Serif Font
                        .foregroundStyle(.white.opacity(0.9))
//                        .italic()
                        .tracking(1)
                }
                .padding(.top, 40) // Increased spacing
                .offset(y: startAnimation ? 20 : 50)
                .opacity(showText ? 1 : 0)
            }
        }
        .onAppear {
            // Sequence Animations
            withAnimation(.spring(response: 0.7, dampingFraction: 0.6)) {
                startAnimation = true
            }
            
            withAnimation(.easeOut(duration: 0.8).delay(0.4)) {
                showText = true
            }
        }
    }
}

#Preview {
    SplashScreenView()
}
