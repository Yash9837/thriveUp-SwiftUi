//
//  EventsViewModel.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import Foundation
import FirebaseFirestore
import Combine

@MainActor
class EventsViewModel: ObservableObject {
    
    @Published var events: [EventModel] = []
    @Published var currentEventIndex = 0
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var showError = false
    
    @Published var selectedCategory: String?
    @Published var bookmarkedEventIds: Set<String> = []
    
    private let eventRepository = EventRepository()
    private let userRepository = UserRepository()
    private var eventListener: ListenerRegistration?
    
    // MARK: - Event Discovery
    
    func loadEvents(category: String? = nil) async {
        isLoading = true
        errorMessage = nil
        
        print("🔄 Loading events - Category: \(category ?? "all")")
        
        do {
            var fetchedEvents: [EventModel] = []
            
            if let category = category {
                print("📱 Fetching events by category: \(category)")
                fetchedEvents = try await eventRepository.fetchEventsByCategory(category: category, limit: 50)
            } else {
                print("📱 Fetching upcoming events")
                fetchedEvents = try await eventRepository.fetchUpcomingEvents(limit: 50)
            }
            
            // Filter to show only accepted events to regular users
            events = fetchedEvents.filter { event in
                event.status?.lowercased() == "accepted" || event.status?.lowercased() == "approved"
            }
            
            print("✅ Successfully fetched \(fetchedEvents.count) events from Firebase")
            print("✅ Showing \(events.count) accepted events")
            
            // Shuffle for discovery variety
            events.shuffle()
            currentEventIndex = 0
            isLoading = false
            
        } catch {
            print("❌ Firebase error: \(error.localizedDescription)")
            print("⚠️ Using mock data as fallback")
            
            // Fallback to mock data on error
            events = MockDataService.shared.sampleEvents
            if let category = category {
                events = events.filter { $0.category == category }
            }
            events.shuffle()
            currentEventIndex = 0
            isLoading = false
            
            // Show error to user
            errorMessage = "Could not load events from server. Showing sample data.\n\nError: \(error.localizedDescription)"
            showError = true
        }
    }
    
    func loadEventsByInterests(interests: [String]) async {
        isLoading = true
        errorMessage = nil
        
        do {
            var fetchedEvents: [EventModel] = []
            
            if interests.isEmpty {
                fetchedEvents = try await eventRepository.fetchUpcomingEvents(limit: 50)
            } else {
                // Fetch events matching user interests
                var allEvents: [EventModel] = []
                
                for interest in interests.prefix(3) { // Limit to 3 categories to avoid too many queries
                    let categoryEvents = try await eventRepository.fetchEventsByCategory(category: interest, limit: 20)
                    allEvents.append(contentsOf: categoryEvents)
                }
                
                // Remove duplicates
                fetchedEvents = Array(Set(allEvents))
            }
            
            // Filter to show only accepted events to regular users
            events = fetchedEvents.filter { event in
                event.status?.lowercased() == "accepted" || event.status?.lowercased() == "approved"
            }
            
            // Shuffle
            events.shuffle()
            currentEventIndex = 0
            isLoading = false
            
        } catch {
            isLoading = false
            errorMessage = error.localizedDescription
            showError = true
        }
    }
    
    func refreshEvents() async {
        await loadEvents(category: selectedCategory)
    }
    
    // MARK: - Event Actions
    
    func likeEvent(_ event: EventModel) async {
        // Move to next event
        if currentEventIndex < events.count - 1 {
            currentEventIndex += 1
        }
        
        // Could add analytics or save preference here
        print("Liked event: \(event.title)")
    }
    
    func skipEvent(_ event: EventModel) async {
        // Move to next event
        if currentEventIndex < events.count - 1 {
            currentEventIndex += 1
        }
        
        print("Skipped event: \(event.title)")
    }
    
    func bookmarkEvent(_ event: EventModel, userId: String) async {
        do {
            if bookmarkedEventIds.contains(event.eventId) {
                try await userRepository.removeBookmark(userId: userId, eventId: event.eventId)
                bookmarkedEventIds.remove(event.eventId)
            } else {
                try await userRepository.addBookmark(userId: userId, eventId: event.eventId)
                bookmarkedEventIds.insert(event.eventId)
            }
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
    
    func loadBookmarks(userId: String) async {
        do {
            let bookmarks = try await userRepository.fetchBookmarkedEvents(userId: userId)
            bookmarkedEventIds = Set(bookmarks)
        } catch {
            print("Error loading bookmarks: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Event Details
    
    func fetchEventDetails(eventId: String) async -> EventModel? {
        do {
            return try await eventRepository.fetchEvent(eventId: eventId)
        } catch {
            errorMessage = error.localizedDescription
            showError = true
            return nil
        }
    }
    
    // MARK: - Search
    
    func searchEvents(query: String) async {
        guard !query.isEmpty else {
            await loadEvents()
            return
        }
        
        isLoading = true
        
        do {
            events = try await eventRepository.searchEvents(query: query, limit: 30)
            currentEventIndex = 0
            isLoading = false
        } catch {
            isLoading = false
            errorMessage = error.localizedDescription
            showError = true
        }
    }
    
    // MARK: - Category Filter
    
    func filterByCategory(_ category: String?) async {
        selectedCategory = category
        await loadEvents(category: category)
    }
    
    // MARK: - Helpers
    
    var currentEvent: EventModel? {
        guard currentEventIndex < events.count else { return nil }
        return events[currentEventIndex]
    }
    
    var hasMoreEvents: Bool {
        currentEventIndex < events.count - 1
    }
    
    var remainingEventsCount: Int {
        max(0, events.count - currentEventIndex)
    }
    
    // MARK: - Real-time Updates
    
    func observeEvents(category: String? = nil) {
        // Remove existing listener
        eventListener?.remove()
        
        // This would set up real-time listener if needed
        // For now, we'll use manual refresh
    }
    
    func stopObserving() {
        eventListener?.remove()
        eventListener = nil
    }
    
    deinit {
        eventListener?.remove()
        eventListener = nil
    }
}
