//
//  CategoryFilterView.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import SwiftUI

struct CategoryFilterView: View {
    
    @Environment(\.dismiss) var dismiss
    @Binding var selectedCategory: String?
    let onApply: () -> Void
    
    @State private var tempCategory: String?
    @State private var isPressed = false
    @State private var animateEntrance = false
    
    let categories = AppConstants.eventCategories
    
    var body: some View {
        NavigationStack {
            ZStack {
                // MARK: - Technical Background
                Color.white
                    .ignoresSafeArea()
                
                // Dot Grid Pattern
                GeometryReader { proxy in
                    let width = proxy.size.width
                    let height = proxy.size.height
                    Path { path in
                        let step: CGFloat = 20
                        for x in stride(from: 0, to: width, by: step) {
                            for y in stride(from: 0, to: height, by: step) {
                                path.addEllipse(in: CGRect(x: x, y: y, width: 2, height: 2))
                            }
                        }
                    }
                    .fill(Color(uiColor: .systemGray5))
                }
                .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    
                    // MARK: - Header (Clean)
                    HStack {
                        Text("Filters")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(Color.primary)
                        
                        Spacer()
                        
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(Color.primary)
                                .padding(8)
                                .background(Color(uiColor: .systemGray6))
                                .clipShape(Circle())
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 24)
                    .padding(.bottom, 16)
                    .background(Color.white.opacity(0.95))
                    
                    // Divider
                    Rectangle()
                        .fill(Color(uiColor: .systemGray6))
                        .frame(height: 1)
                    
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 32) {
                            
                            // Section: Status
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Active Selection")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(Color.secondary)
                                
                                HStack {
                                    Text(tempCategory ?? "All Categories")
                                        .font(.system(size: 28, weight: .black))
                                        .foregroundStyle(Color.primary)
                                    
                                    if tempCategory != nil {
                                        Button {
                                            withAnimation { tempCategory = nil }
                                        } label: {
                                            Image(systemName: "xmark.circle.fill")
                                                .font(.system(size: 20))
                                                .foregroundStyle(Color(uiColor: .systemGray3))
                                        }
                                        .padding(.leading, 4)
                                    }
                                }
                            }
                            
                            // Section: Parameters
                            VStack(alignment: .leading, spacing: 16) {
                                Text("Browse by Category")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(Color.secondary)
                                
                                FlowLayout(spacing: 12) {
                                                                    // "All" Option
                                    FilterCapsule(
                                        title: "All",
                                        isSelected: tempCategory == nil
                                    ) {
                                        withAnimation(.spring(response: 0.3)) {
                                            tempCategory = nil
                                        }
                                    }
                                    
                                    ForEach(categories, id: \.self) { category in
                                        FilterCapsule(
                                            title: category,
                                            isSelected: tempCategory == category
                                        ) {
                                            withAnimation(.spring(response: 0.3)) {
                                                if tempCategory == category {
                                                    tempCategory = nil
                                                } else {
                                                    tempCategory = category
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                            
                            Spacer(minLength: 40)
                        }
                        .padding(24)
                    }
                    
                    // MARK: - Footer (Action)
                    VStack(spacing: 0) {
                        Rectangle()
                            .fill(Color(uiColor: .systemGray6))
                            .frame(height: 1)
                        
                        Button {
                            let generator = UIImpactFeedbackGenerator(style: .medium)
                            generator.impactOccurred()
                            selectedCategory = tempCategory
                            onApply()
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                Text("Show Events")
                                    .font(.system(size: 18, weight: .bold))
                                Image(systemName: "arrow.right")
                                    .font(.system(size: 18, weight: .bold))
                            }
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 20)
                            .background(Color.black)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .shadow(color: .black.opacity(0.15), radius: 8, y: 4)
                        }
                        .padding(24)
                        .background(Color.white)
                    }
                }
            }
            .navigationBarHidden(true)
            .onAppear {
                tempCategory = selectedCategory
                animateEntrance = true
            }
        }
    }
}

// MARK: - Technical Components

struct TechnicalLine: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: 0))
        path.addLine(to: CGPoint(x: rect.width, y: 0))
        return path
    }
}

struct FilterCapsule: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .bold)) // Removed monospaced
                .foregroundStyle(isSelected ? .white : .primary)
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .background(isSelected ? Color.black : Color.white)
                .clipShape(Capsule()) // Switched back to Capsule for friendlier look
                .overlay(
                    Capsule()
                        .stroke(Color.gray.opacity(0.1), lineWidth: 1)
                )
                .shadow(color: isSelected ? Color.black.opacity(0.3) : Color.black.opacity(0.05), radius: 8, x: 0, y: 4)
        }
        .scaleEffect(isSelected ? 1.05 : 1.0)
        .animation(.spring(response: 0.2), value: isSelected)
    }
}

struct BouncyButtonStyle: ButtonStyle {
    @Binding var isPressed: Bool
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.spring(response: 0.2), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { pressed in
                isPressed = pressed
            }
    }
}

#Preview {
    CategoryFilterView(
        selectedCategory: .constant("Technology"),
        onApply: {}
    )
}
