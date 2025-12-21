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
    @State private var animateEntry = false
    @State private var isEditing = false
    
    var bookmarkedEvents: [EventModel] {
        viewModel.events.filter { viewModel.bookmarkedEventIds.contains($0.eventId) }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Background (System Grouped - Match Discovery)
                Color(uiColor: .systemGroupedBackground)
                    .ignoresSafeArea()
                
                // Content
                VStack(spacing: 0) {
                    // MARK: - Quirky Header
                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Bookmarked Events")
                                .font(.system(size: 32, weight: .black))
                                .foregroundStyle(.primary)
                            
                            Text("\(bookmarkedEvents.count) items saved")
                                .font(.system(size: 15, weight: .semibold)) // Slightly larger than before for readabilty
                                .foregroundStyle(.secondary)
                        }
                        
                        Spacer()
                        
                        Button {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                dismiss()
                            }
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 40, height: 40)
                                .background(Color.black.opacity(0.8))
                                .clipShape(Circle())
                        }
                        .buttonStyle(ScaleButtonStyle())
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 24)
                    .padding(.bottom, 10)
                    .zIndex(1)
                    
                    // MARK: - Content
                    if viewModel.isLoading {
                        QuirkyLoadingView()
                    } else if bookmarkedEvents.isEmpty {
                        emptyState
                            .transition(.scale.combined(with: .opacity))
                    } else {
                        ScrollView {
                            VStack(spacing: 0) {
                                DistrictStaggeredGrid(items: bookmarkedEvents) { event, width in
                                    ZStack(alignment: .topTrailing) {
                                        DiscoveryGridCard(
                                            event: event,
                                            width: width,
                                            isBookmarked: false // Hide icon in card itself
                                        )
                                        .rotationEffect(.degrees(isEditing ? -1.5 : 0))
                                        .animation(
                                            isEditing ? .easeInOut(duration: 0.14).repeatForever(autoreverses: true) : .default,
                                            value: isEditing
                                        )
                                        .onTapGesture {
                                            if isEditing {
                                                // Shake or do nothing, maybe exit? Apple usually requires tapping "Done" or background.
                                                // We'll let background tap handle exit.
                                            } else {
                                                selectedEvent = event
                                                showEventDetail = true
                                            }
                                        }
                                        .onLongPressGesture(minimumDuration: 0.4) {
                                            if !isEditing {
                                                let generator = UIImpactFeedbackGenerator(style: .medium)
                                                generator.impactOccurred()
                                                withAnimation { isEditing = true }
                                            }
                                        }
                                        
                                        // Delete Button Overlay (iOS Style)
                                        if isEditing {
                                            Button {
                                                Task {
                                                    if let userId = authViewModel.currentUser?.id {
                                                        await viewModel.bookmarkEvent(event, userId: userId)
                                                    }
                                                }
                                            } label: {
                                                Image(systemName: "minus")
                                                    .font(.system(size: 16, weight: .bold))
                                                    .foregroundStyle(.white)
                                                    .frame(width: 24, height: 24)
                                                    .background(Color.gray)
                                                    .clipShape(Circle())
                                            }
                                            .offset(x: 8, y: -8)
                                            .transition(.scale)
                                        }
                                    }
                                }
                                .padding(20)
                            }
                        }
                        .offset(y: animateEntry ? 0 : 40)
                        .opacity(animateEntry ? 1 : 0)
                        .onTapGesture {
                            if isEditing {
                                withAnimation { isEditing = false }
                            }
                        }
                    }
                }
            }
            .navigationBarHidden(true)
            .task {
                await viewModel.loadEvents()
                if let userId = authViewModel.currentUser?.id {
                    await viewModel.loadBookmarks(userId: userId)
                }
                withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
                    animateEntry = true
                }
            }
            .fullScreenCover(item: $selectedEvent) { event in
                EventDetailView(event: event)
            }
        }
    }
    
    // MARK: - Playful Empty State
    private var emptyState: some View {
        VStack(spacing: 24) {
            ZStack {
                Circle()
                    .fill(Color(uiColor: .systemGray6))
                    .frame(width: 180, height: 180)
                
                Image(systemName: "archivebox.circle.fill")
                    .font(.system(size: 80))
                    .foregroundStyle(Color.gray.opacity(0.4))
            }
            .padding(.bottom, 10)
            
            VStack(spacing: 12) {
                Text("It's a Ghost Town!")
                    .font(.system(size: 32, weight: .black, design: .rounded))
                    .foregroundStyle(.primary)
                
                Text("You haven't saved any cool events yet.\nGo find some vibes!")
                    .font(.system(size: 16, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }
            
            Button {
                dismiss()
            } label: {
                Text("GO EXPLORE")
                    .font(.system(size: 16, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 32)
                    .padding(.vertical, 16)
                    .background(Color.black)
                    .clipShape(Capsule())
                    .shadow(color: .black.opacity(0.2), radius: 10, x: 0, y: 5)
            }
            .buttonStyle(ScaleButtonStyle())
            .padding(.top, 20)
        }
        .frame(maxHeight: .infinity)
    }
}

#Preview {
    BookmarkedEventsView()
        .environmentObject(AuthViewModel())
}
