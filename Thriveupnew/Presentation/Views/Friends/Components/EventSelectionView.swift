//
//  EventSelectionView.swift
//  ThriveUp
//
//  Created on 12/26/25.
//

import SwiftUI

struct EventSelectionView: View {
    @Binding var selectedEvent: String? // Returns Event Name
    let events: [EventModel] // Real Data
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        ZStack {
            Color.black.edgesIgnoringSafeArea(.all)
            
            VStack(spacing: 24) {
                // Header
                VStack(spacing: 8) {
                    Capsule()
                        .fill(Color.gray.opacity(0.3))
                        .frame(width: 40, height: 4)
                        .padding(.top, 10)
                    
                    Text("Tag an Event")
                        .font(.title2.bold())
                        .foregroundStyle(.white)
                    
                    Text("Choose from your confirmed registrations")
                        .font(.subheadline)
                        .foregroundStyle(.gray)
                }
                
                if events.isEmpty {
                    // Empty State
                    Spacer()
                    VStack(spacing: 16) {
                        Image(systemName: "ticket")
                            .font(.system(size: 40))
                            .foregroundStyle(.gray.opacity(0.5))
                        Text("No confirmed events yet.")
                            .font(.headline)
                            .foregroundStyle(.gray)
                    }
                    Spacer()
                } else {
                    // List
                    ScrollView {
                        VStack(spacing: 12) {
                            ForEach(events) { event in
                                Button {
                                    selectedEvent = event.title
                                    dismiss()
                                } label: {
                                    EventRowView(event: event, isSelected: selectedEvent == event.title)
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 40)
                    }
                }
                
                // Skip Button
                Button("Skip / Just Vibe") {
                    selectedEvent = nil
                    dismiss()
                }
                .font(.subheadline.bold())
                .foregroundStyle(.gray)
                .padding(.bottom, 20)
            }
        }
    }
}

// Extracted Subview to fix compiler timeout
struct EventRowView: View {
    let event: EventModel
    let isSelected: Bool
    
    var body: some View {
        HStack {
            // Simple Thumbnail or Icon
            ZStack {
                if let url = URL(string: event.imageName), event.imageName.starts(with: "http") {
                    AsyncImage(url: url) { image in
                        image.resizable().aspectRatio(contentMode: .fill)
                    } placeholder: {
                        Color.gray.opacity(0.3)
                    }
                } else {
                    Color.gray.opacity(0.3)
                    Image(systemName: "calendar")
                        .foregroundStyle(.white.opacity(0.5))
                }
            }
            .frame(width: 48, height: 48)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            
            VStack(alignment: .leading, spacing: 4) {
                Text(event.title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                
                Text(event.date)
                    .font(.caption)
                    .foregroundStyle(.gray)
            }
            
            Spacer()
            
            if isSelected {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(Color.thriveOrange)
            } else {
                Image(systemName: "circle")
                    .font(.system(size: 20))
                    .foregroundStyle(.gray.opacity(0.5))
            }
        }
        .padding(12)
        .background(Color(uiColor: .systemGray6).opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(isSelected ? Color.thriveOrange.opacity(0.5) : Color.white.opacity(0.05), lineWidth: 1)
        )
    }
}

