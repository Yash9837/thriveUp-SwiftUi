//
//  FlickedView.swift
//  ThriveUp
//
//  Created on 12/12/25.
//

import SwiftUI

//
//  FlickedView.swift
//  ThriveUp
//
//  Created on 12/12/25.
//

import SwiftUI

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
    
    // Animation State
    @State private var animateGradient = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                // MARK: - Premium Background (Consistent with App)
                Color(uiColor: .systemGroupedBackground).ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // MARK: - Playful Header
                    HStack(alignment: .center) {
                        HStack(spacing: 4) {
                            Text("Flick")
                                .font(.system(size: 38, weight: .heavy, design: .rounded))
                                .foregroundStyle(Color.black)
                            
                            Text(".")
                                .font(.system(size: 38, weight: .heavy, design: .rounded))
                                .foregroundStyle(Color.thriveOrange)
                        }
                        
                        Spacer()
                        
                        // Filter Button
                        Button {
                            showCategoryFilter.toggle()
                        } label: {
                            Image(systemName: "slider.horizontal.3")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundStyle(.black)
                                .frame(width: 44, height: 44)
                                .background(Color.white)
                                .clipShape(Circle())
                                .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 10)
                    .padding(.bottom, 20)
                    
                    // MARK: - Main Area
                    if viewModel.isLoading {
                        loadingView
                    } else if viewModel.events.isEmpty || viewModel.currentEventIndex >= viewModel.events.count {
                        emptyStateView
                    } else {
                        // Card Stack
                        ZStack {
                            cardStack
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .padding(.bottom, 30)
                    }
                }
            }
            .toolbar(.hidden, for: .navigationBar)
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
            .fullScreenCover(isPresented: $showCategoryFilter) {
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
            }
        }
    }
    
    // MARK: - Loading
    private var loadingView: some View {
        VStack(spacing: 16) {
            Spacer()
            Circle()
                .trim(from: 0, to: 0.7)
                .stroke(Color.black, lineWidth: 5)
                .frame(width: 44, height: 44)
                .rotationEffect(.degrees(animateGradient ? 360 : 0))
                .animation(.linear(duration: 1).repeatForever(autoreverses: false), value: animateGradient)
            
            Text("LOADING")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .tracking(2)
                .foregroundStyle(.secondary)
            Spacer()
        }
    }
    
    // MARK: - Empty State
    private var emptyStateView: some View {
        VStack(spacing: 24) {
            Spacer()
            
            ZStack {
                Circle()
                    .fill(Color.mint.opacity(0.2))
                    .frame(width: 120, height: 120)
                
                Image(systemName: "star.fill")
                    .font(.system(size: 50))
                    .foregroundStyle(Color.mint)
                    .rotationEffect(.degrees(15))
            }
            
            VStack(spacing: 12) {
                Text("You're All Caught Up!")
                    .font(.system(size: 24, weight: .black, design: .rounded))
                    .foregroundStyle(.black)
                
                Text("Come back later for more vibes.")
                    .font(.system(size: 16, weight: .medium, design: .rounded))
                    .foregroundStyle(.gray)
                    .multilineTextAlignment(.center)
            }
            
            Button {
                Task { await viewModel.refreshEvents() }
            } label: {
                Text("Refresh Feed")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 32)
                    .padding(.vertical, 14)
                    .background(Color.black)
                    .clipShape(Capsule())
                    .shadow(color: .black.opacity(0.2), radius: 10, x: 0, y: 5)
            }
            
            Spacer()
        }
    }
    
    // MARK: - Card Stack
    private var cardStack: some View {
        ZStack {
            let startIndex = viewModel.currentEventIndex
            // Only show top 3 cards
            let endIndex = min(startIndex + 3, viewModel.events.count)
            
            ForEach(startIndex..<endIndex, id: \.self) { index in
                let event = viewModel.events[index]
                let offset = index - viewModel.currentEventIndex
                
                SwipeableEventCard(
                    event: event,
                    onSwipeRight: {
                        guard let userId = authViewModel.currentUser?.id else { return }
                        Task {
                            await viewModel.bookmarkEvent(event, userId: userId)
                            await viewModel.skipEvent(event)
                        }
                    },
                    onSwipeLeft: {
                        Task {
                            await viewModel.skipEvent(event)
                        }
                    },
                    onTap: {
                        selectedEvent = event
                        showEventDetail = true
                    }
                )
                // New "In-Line" Stack Physics
                // Steps down vertically to show depth
                .scaleEffect(1.0 - (CGFloat(offset) * 0.05))
                .offset(y: CGFloat(offset) * 16)
                .opacity(offset == 0 ? 1.0 : (1.0 - (Double(offset) * 0.15)))
                .zIndex(Double(10 - offset))
                .allowsHitTesting(offset == 0)
            }
        }
        .padding(16)
    }
}
