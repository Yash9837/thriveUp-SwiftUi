//
//  FlickedView.swift
//  ThriveUp
//
//  Created on 12/12/25.
//

import SwiftUI

struct FlickedView: View {
    @StateObject private var viewModel = EventsViewModel()
    @EnvironmentObject var authViewModel: AuthViewModel
    
    @State private var selectedEvent: EventModel?
    @State private var showEventDetail = false
    @State private var showCategoryFilter = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemBackground)
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Header
                    header
                    
                    if viewModel.isLoading {
                        loadingView
                    } else if viewModel.events.isEmpty {
                        emptyStateView
                    } else {
                        // Card Stack
                        cardStack
                            .frame(maxHeight: .infinity)
                        
                        // Action Buttons
                        actionButtons
                        
                        // Remaining Events Counter
                        Text("\(viewModel.remainingEventsCount) events remaining")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.bottom, 8)
                    }
                }
            }
            .navigationTitle("Flicked")
            .navigationBarTitleDisplayMode(.inline)
            .task {
                if let interests = authViewModel.currentUser?.interests {
                    await viewModel.loadEventsByInterests(interests: interests)
                } else {
                    await viewModel.loadEvents()
                }
                
                if let userId = authViewModel.currentUser?.id {
                    await viewModel.loadBookmarks(userId: userId)
                }
            }
            .refreshable {
                await viewModel.refreshEvents()
            }
            .sheet(isPresented: $showCategoryFilter) {
                CategoryFilterView(
                    selectedCategory: $viewModel.selectedCategory,
                    onApply: {
                        Task {
                            await viewModel.filterByCategory(viewModel.selectedCategory)
                        }
                        showCategoryFilter = false
                    }
                )
            }
            .sheet(isPresented: $showEventDetail) {
                if let event = selectedEvent {
                    EventDetailView(event: event)
                }
            }
            .alert("Error", isPresented: $viewModel.showError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(viewModel.errorMessage ?? "An error occurred")
            }
        }
    }
    
    // MARK: - Header
    
    private var header: some View {
        HStack {
            Text("Swipe to discover")
                .font(.headline)
                .foregroundColor(.secondary)
            
            Spacer()
            
            Button {
                showCategoryFilter.toggle()
            } label: {
                Image(systemName: "line.3.horizontal.decrease.circle")
                    .font(.title3)
                    .foregroundColor(.primary)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
    }
    
    // MARK: - Action Buttons
    
    private var actionButtons: some View {
        HStack(spacing: 40) {
            // Skip Button
            Button {
                Task {
                    if viewModel.currentEventIndex < viewModel.events.count {
                        await viewModel.skipEvent(viewModel.events[viewModel.currentEventIndex])
                    }
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(.red)
                    .frame(width: 60, height: 60)
                    .background(Circle().fill(Color.white))
                    .shadow(color: .black.opacity(0.1), radius: 10)
            }
            
            // Info Button
            Button {
                if viewModel.currentEventIndex < viewModel.events.count {
                    selectedEvent = viewModel.events[viewModel.currentEventIndex]
                    showEventDetail = true
                }
            } label: {
                Image(systemName: "info.circle")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.blue)
                    .frame(width: 50, height: 50)
                    .background(Circle().fill(Color.white))
                    .shadow(color: .black.opacity(0.1), radius: 10)
            }
            
            // Like Button
            Button {
                Task {
                    if viewModel.currentEventIndex < viewModel.events.count {
                        await viewModel.likeEvent(viewModel.events[viewModel.currentEventIndex])
                    }
                }
            } label: {
                Image(systemName: "heart.fill")
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(.green)
                    .frame(width: 60, height: 60)
                    .background(Circle().fill(Color.white))
                    .shadow(color: .black.opacity(0.1), radius: 10)
            }
        }
        .padding(.vertical, 20)
        .padding(.bottom, 10)
    }
    
    // MARK: - Loading View
    
    private var loadingView: some View {
        VStack(spacing: 20) {
            ProgressView()
                .scaleEffect(1.5)
            
            Text("Finding amazing events...")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxHeight: .infinity)
    }
    
    // MARK: - Empty State
    
    private var emptyStateView: some View {
        VStack(spacing: 24) {
            Image(systemName: "calendar.badge.exclamationmark")
                .font(.system(size: 80))
                .foregroundColor(.secondary)
            
            Text("No Events Found")
                .font(.title2)
                .fontWeight(.bold)
            
            Text("Try adjusting your filters or check back later for new events")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            
            Button {
                Task {
                    await viewModel.refreshEvents()
                }
            } label: {
                Text("Refresh")
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
                    .padding(.horizontal, 32)
                    .padding(.vertical, 12)
                    .background(Color.brandPrimary)
                    .cornerRadius(25)
            }
        }
        .frame(maxHeight: .infinity)
    }
    
    // MARK: - Card Stack
    
    private var cardStack: some View {
        ZStack {
            let startIndex = viewModel.currentEventIndex
            let endIndex = min(startIndex + 3, viewModel.events.count)
            
            ForEach(startIndex..<endIndex, id: \.self) { index in
                let event = viewModel.events[index]
                let offset = index - viewModel.currentEventIndex
                
                EventCardView(
                    event: event,
                    onLike: {
                        Task {
                            await viewModel.likeEvent(event)
                        }
                    },
                    onSkip: {
                        Task {
                            await viewModel.skipEvent(event)
                        }
                    },
                    onBookmark: {
                        guard let userId = authViewModel.currentUser?.id else { return }
                        Task {
                            await viewModel.bookmarkEvent(event, userId: userId)
                        }
                    },
                    isBookmarked: viewModel.bookmarkedEventIds.contains(event.eventId)
                )
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .scaleEffect(offset == 0 ? 1.0 : 0.95 - Double(offset) * 0.05)
                .offset(y: CGFloat(offset) * 10)
                .opacity(offset == 0 ? 1.0 : 0.5)
                .allowsHitTesting(offset == 0)
                .onTapGesture {
                    if offset == 0 {
                        selectedEvent = event
                        showEventDetail = true
                    }
                }
            }
        }
    }
}

#Preview {
    FlickedView()
        .environmentObject(AuthViewModel())
}
