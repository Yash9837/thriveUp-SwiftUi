//
//  CategoryEventsView.swift
//  ThriveUp
//
//  Created on 12/13/25.
//

import SwiftUI

struct CategoryEventsView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var viewModel = EventsViewModel()
    
    let category: String
    let events: [EventModel]
    
    @State private var selectedEvent: EventModel?
    @State private var showEventDetail = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Premium Grouped Background
                Color(uiColor: .systemGroupedBackground)
                    .ignoresSafeArea()
                
                if events.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        // District Masonry for consistency
                        DistrictStaggeredGrid(items: events) { event, width in
                            DiscoveryGridCard(
                                event: event,
                                width: width,
                                isBookmarked: viewModel.bookmarkedEventIds.contains(event.eventId)
                            )
                            .onTapGesture {
                                selectedEvent = event
                                showEventDetail = true
                            }
                        }
                        .padding(20)
                    }
                }
            }
            .navigationTitle(category)
            .navigationBarTitleDisplayMode(.large) // Make title prominent
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .font(.headline)
                }
            }
            .task {
                if let userId = authViewModel.currentUser?.id {
                    await viewModel.loadBookmarks(userId: userId)
                }
            }
            .fullScreenCover(isPresented: $showEventDetail) {
                if let event = selectedEvent {
                    EventDetailView(event: event)
                }
            }
        }
    }
    
    private var emptyState: some View {
        VStack(spacing: 24) {
            Image(systemName: "calendar.badge.exclamationmark")
                .font(.system(size: 80))
                .foregroundColor(.secondary)
            
            Text("No Events")
                .font(.title2)
                .fontWeight(.bold)
            
            Text("No events found in this category")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .frame(maxHeight: .infinity)
    }
}

#Preview {
    CategoryEventsView(
        category: "Tech and Innovation",
        events: MockDataService.shared.sampleEvents.filter { $0.category == "Tech and Innovation" }
    )
    .environmentObject(AuthViewModel())
}
