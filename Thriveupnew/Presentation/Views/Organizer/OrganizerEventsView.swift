//
//  OrganizerEventsView.swift
//  ThriveUp
//
//  Created on 12/13/25.
//

import SwiftUI

struct OrganizerEventsView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var eventRepository = EventRepository()
    
    @State private var myEvents: [EventModel] = []
    @State private var isLoading = false
    @State private var selectedEvent: EventModel?
    @State private var showEventDetail = false
    @State private var showEventInsights = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemBackground)
                    .ignoresSafeArea()
                
                if isLoading {
                    ProgressView("Loading your events...")
                } else if myEvents.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(myEvents) { event in
                                OrganizerEventCard(event: event)
                                    .onTapGesture {
                                        selectedEvent = event
                                        showEventInsights = true
                                    }
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                    }
                }
            }
            .navigationTitle("My Events")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        Task {
                            await loadMyEvents()
                        }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                }
            }
            .task {
                await loadMyEvents()
            }
            .refreshable {
                await loadMyEvents()
            }
            .sheet(isPresented: $showEventInsights) {
                if let event = selectedEvent {
                    EventInsightsDetailView(event: event)
                }
            }
        }
    }
    
    private var emptyState: some View {
        VStack(spacing: 24) {
            Image(systemName: "calendar.badge.plus")
                .font(.system(size: 80))
                .foregroundColor(.secondary)
            
            Text("No Events Yet")
                .font(.title2)
                .fontWeight(.bold)
            
            Text("Create your first event to get started")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
    }
    
    private func loadMyEvents() async {
        guard let userId = authViewModel.currentUser?.id else { return }
        
        isLoading = true
        do {
            myEvents = try await eventRepository.fetchEventsByOrganizer(userId: userId)
            isLoading = false
        } catch {
            print("Error loading events: \(error.localizedDescription)")
            isLoading = false
        }
    }
}

// MARK: - Organizer Event Card

struct OrganizerEventCard: View {
    let event: EventModel
    
    var body: some View {
        HStack(spacing: 12) {
            // Event Image
            Rectangle()
                .fill(Color(.systemGray5))
                .frame(width: 80, height: 80)
                .overlay(
                    AsyncImage(url: URL(string: event.imageName)) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: 80, height: 80)
                                .clipped()
                        case .failure, .empty:
                            Image(systemName: "photo")
                                .foregroundColor(.secondary)
                        @unknown default:
                            EmptyView()
                        }
                    }
                )
                .cornerRadius(12)
            
            // Event Info
            VStack(alignment: .leading, spacing: 6) {
                Text(event.title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .lineLimit(2)
                    .foregroundColor(.primary)
                
                HStack(spacing: 4) {
                    Image(systemName: "calendar")
                        .font(.caption2)
                    Text(event.date)
                        .font(.caption)
                }
                .foregroundColor(.secondary)
                
                HStack(spacing: 4) {
                    Image(systemName: "person.3.fill")
                        .font(.caption2)
                    Text("\(event.attendanceCount) registered")
                        .font(.caption)
                }
                .foregroundColor(.brandPrimary)
                
                Text(event.category)
                    .font(.caption2)
                    .fontWeight(.medium)
                    .foregroundColor(.brandPrimary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.brandPrimary.opacity(0.1))
                    .cornerRadius(6)
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .foregroundColor(.secondary)
                .font(.caption)
        }
        .padding(12)
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
}

#Preview {
    OrganizerEventsView()
        .environmentObject(AuthViewModel())
}
