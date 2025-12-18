//
//  NewEventsPopupView.swift
//  ThriveUp
//
//  Created on 12/18/25.
//

import SwiftUI

struct NewEventsPopupView: View {
    let events: [EventModel]
    let onDismiss: () -> Void
    
    @State private var currentIndex = 0
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Header
                VStack(spacing: 8) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 40))
                        .foregroundColor(.brandPrimary)
                        .padding(.top, 20)
                    
                    Text("New Events Just For You!")
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Text("Check out these exciting upcoming events")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 20)
                }
                .padding(.bottom, 24)
                
                // Event Cards Carousel
                TabView(selection: $currentIndex) {
                    ForEach(Array(events.enumerated()), id: \.element.eventId) { index, event in
                        EventPopupCard(event: event)
                            .tag(index)
                            .padding(.horizontal, 20)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .always))
                .indexViewStyle(.page(backgroundDisplayMode: .always))
                .frame(height: 450)
                
                // Page Indicator
                HStack(spacing: 8) {
                    ForEach(0..<events.count, id: \.self) { index in
                        Circle()
                            .fill(currentIndex == index ? Color.brandPrimary : Color.gray.opacity(0.3))
                            .frame(width: 8, height: 8)
                    }
                }
                .padding(.top, 8)
                
                Spacer()
                
                // Dismiss Button
                Button {
                    onDismiss()
                } label: {
                    Text("Got it!")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.brandPrimary)
                        .cornerRadius(12)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        onDismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.gray)
                            .font(.title3)
                    }
                }
            }
        }
        .presentationDetents([.height(650)])
        .presentationDragIndicator(.visible)
    }
}

// MARK: - Event Popup Card

struct EventPopupCard: View {
    let event: EventModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Event Image
            ZStack(alignment: .topTrailing) {
                Rectangle()
                    .fill(Color(.systemGray5))
                    .frame(height: 220)
                    .overlay(
                        AsyncImage(url: URL(string: event.imageName)) { phase in
                            switch phase {
                            case .success(let image):
                                image
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                                    .frame(height: 220)
                                    .clipped()
                            case .failure, .empty:
                                VStack(spacing: 8) {
                                    Image(systemName: "photo")
                                        .foregroundColor(.secondary)
                                        .font(.largeTitle)
                                    Text(event.category)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            @unknown default:
                                EmptyView()
                            }
                        }
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                
                // Category Badge
                Text(event.category)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(.ultraThinMaterial)
                    .foregroundColor(.primary)
                    .cornerRadius(8)
                    .padding(12)
            }
            
            // Event Details
            VStack(alignment: .leading, spacing: 12) {
                Text(event.title)
                    .font(.title3)
                    .fontWeight(.bold)
                    .lineLimit(2)
                    .foregroundColor(.primary)
                
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: "calendar")
                            .font(.subheadline)
                            .foregroundColor(.brandPrimary)
                            .frame(width: 20)
                        Text(event.date)
                            .font(.subheadline)
                            .foregroundColor(.primary)
                    }
                    
                    HStack(spacing: 8) {
                        Image(systemName: "clock")
                            .font(.subheadline)
                            .foregroundColor(.brandPrimary)
                            .frame(width: 20)
                        Text(event.time)
                            .font(.subheadline)
                            .foregroundColor(.primary)
                    }
                    
                    HStack(spacing: 8) {
                        Image(systemName: "mappin.circle.fill")
                            .font(.subheadline)
                            .foregroundColor(.brandPrimary)
                            .frame(width: 20)
                        Text(event.location)
                            .font(.subheadline)
                            .foregroundColor(.primary)
                            .lineLimit(1)
                    }
                }
                
                // Description
                if let description = event.description, !description.isEmpty {
                    Text(description)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(3)
                        .padding(.top, 4)
                }
            }
            .padding(16)
        }
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: 5)
    }
}

#Preview {
    NewEventsPopupView(events: []) {
        print("Dismissed")
    }
}
