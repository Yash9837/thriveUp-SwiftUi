//
//  BookmarkedEventsView.swift
//  ThriveUp
//
//  Created on 12/12/25.
//

import SwiftUI

struct BookmarkedEventsView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var viewModel = EventsViewModel()
    
    @State private var selectedEvent: EventModel?
    @State private var showEventDetail = false
    
    var bookmarkedEvents: [EventModel] {
        viewModel.events.filter { viewModel.bookmarkedEventIds.contains($0.eventId) }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemBackground)
                    .ignoresSafeArea()
                
                if viewModel.isLoading {
                    ProgressView()
                        .scaleEffect(1.5)
                } else if bookmarkedEvents.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(bookmarkedEvents) { event in
                                EventListCard(
                                    event: event,
                                    isBookmarked: true
                                )
                                .onTapGesture {
                                    selectedEvent = event
                                    showEventDetail = true
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                    }
                }
            }
            .navigationTitle("Bookmarked Events")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .task {
                await viewModel.loadEvents()
                
                if let userId = authViewModel.currentUser?.id {
                    await viewModel.loadBookmarks(userId: userId)
                }
            }
            .sheet(isPresented: $showEventDetail) {
                if let event = selectedEvent {
                    EventDetailView(event: event)
                }
            }
        }
    }
    
    private var emptyState: some View {
        VStack(spacing: 24) {
            Image(systemName: "bookmark.slash")
                .font(.system(size: 80))
                .foregroundColor(.secondary)
            
            Text("No Bookmarked Events")
                .font(.title2)
                .fontWeight(.bold)
            
            Text("Events you bookmark will appear here")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .frame(maxHeight: .infinity)
    }
}

#Preview {
    BookmarkedEventsView()
        .environmentObject(AuthViewModel())
}
