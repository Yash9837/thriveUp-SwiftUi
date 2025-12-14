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
    
    let categories = AppConstants.eventCategories
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Header
                    VStack(spacing: 8) {
                        Image(systemName: "line.3.horizontal.decrease.circle.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.brandPrimary)
                        
                        Text("Filter by Category")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        Text("Select a category to discover specific events")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 20)
                    
                    // All Categories Option
                    CategoryCard(
                        title: "All Categories",
                        icon: "square.grid.2x2",
                        isSelected: tempCategory == nil
                    ) {
                        tempCategory = nil
                    }
                    
                    Divider()
                        .padding(.vertical, 8)
                    
                    // Category Grid
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 150))], spacing: 16) {
                        ForEach(categories, id: \.self) { category in
                            CategoryCard(
                                title: category,
                                icon: iconForCategory(category),
                                isSelected: tempCategory == category
                            ) {
                                tempCategory = category
                            }
                        }
                    }
                }
                .padding()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Apply") {
                        selectedCategory = tempCategory
                        onApply()
                    }
                    .fontWeight(.semibold)
                    .foregroundColor(.brandPrimary)
                }
            }
            .onAppear {
                tempCategory = selectedCategory
            }
        }
    }
    
    private func iconForCategory(_ category: String) -> String {
        switch category.lowercased() {
        case "technology":
            return "laptopcomputer"
        case "business":
            return "briefcase.fill"
        case "arts":
            return "paintpalette.fill"
        case "music":
            return "music.note"
        case "sports":
            return "figure.run"
        case "education":
            return "book.fill"
        case "health":
            return "heart.fill"
        case "food":
            return "fork.knife"
        case "networking":
            return "person.2.fill"
        case "entertainment":
            return "star.fill"
        case "community":
            return "building.2.fill"
        case "workshop":
            return "hammer.fill"
        default:
            return "tag.fill"
        }
    }
}

// MARK: - Category Card

struct CategoryCard: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 32))
                    .foregroundColor(isSelected ? .white : .brandPrimary)
                
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(isSelected ? .white : .primary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(isSelected ? Color.brandPrimary : Color(.systemGray6))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isSelected ? Color.brandPrimary : Color.clear, lineWidth: 2)
            )
            .shadow(color: isSelected ? Color.brandPrimary.opacity(0.3) : .clear, radius: 8)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    CategoryFilterView(
        selectedCategory: .constant("Technology"),
        onApply: {}
    )
}
