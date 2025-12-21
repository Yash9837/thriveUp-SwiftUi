//
//  EventSwipeView.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import SwiftUI

struct EventSwipeView: View {
    
    @StateObject private var viewModel = EventsViewModel()
    @EnvironmentObject var authViewModel: AuthViewModel
    
    @State private var showCategoryFilter = false
    @State private var showEventDetail = false
    @State private var selectedEvent: EventModel?
    @State private var showSearch = false
    @State private var searchText = ""
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemBackground)
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Header with filter and search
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
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Discover")
                        .font(.headline)
                        .fontWeight(.bold)
                }
            }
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
            .fullScreenCover(isPresented: $showEventDetail) {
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
        HStack(spacing: 16) {
            // Search Button
            Button {
                showSearch.toggle()
            } label: {
                Image(systemName: "magnifyingglass")
                    .font(.title3)
                    .foregroundColor(.primary)
                    .frame(width: 44, height: 44)
                    .background(Color(.systemGray6))
                    .clipShape(Circle())
            }
            
            // Search Field (when active)
            if showSearch {
                TextField("Search events...", text: $searchText)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .onSubmit {
                        Task {
                            await viewModel.searchEvents(query: searchText)
                        }
                    }
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            }
            
            Spacer()
            
            // Category Filter Button
            Button {
                showCategoryFilter = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "line.3.horizontal.decrease.circle")
                        .font(.title3)
                    
                    if let category = viewModel.selectedCategory {
                        Text(category)
                            .font(.caption)
                            .fontWeight(.medium)
                    }
                }
                .foregroundColor(.primary)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(
                    Capsule()
                        .fill(viewModel.selectedCategory != nil ? Color.brandPrimary.opacity(0.2) : Color(.systemGray6))
                )
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 12)
        .animation(.spring(), value: showSearch)
    }
    
    // MARK: - Action Buttons
    
    private var actionButtons: some View {
        HStack(spacing: 24) {
            // Skip Button
            Button {
                if let event = viewModel.currentEvent {
                    Task {
                        await viewModel.skipEvent(event)
                    }
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.red)
                    .frame(width: 60, height: 60)
                    .background(Circle().fill(Color.white))
                    .shadow(color: .black.opacity(0.1), radius: 10)
            }
            
            // Info Button
            Button {
                selectedEvent = viewModel.currentEvent
                showEventDetail = true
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
                if let event = viewModel.currentEvent {
                    Task {
                        await viewModel.likeEvent(event)
                    }
                }
            } label: {
                Image(systemName: "heart.fill")
                    .font(.title2)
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
    EventSwipeView()
        .environmentObject(AuthViewModel())
}
