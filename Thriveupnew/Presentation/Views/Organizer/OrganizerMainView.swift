//
//  OrganizerMainView.swift
//  ThriveUp
//
//  Created on 12/13/25.
//

import SwiftUI

struct OrganizerMainView: View {
    @State private var selectedTab = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            // My Events (Organizer's Posted Events)
            OrganizerEventsView()
                .tabItem {
                    Label("My Events", systemImage: selectedTab == 0 ? "calendar.badge.checkmark" : "calendar")
                }
                .tag(0)
            
            // Create Event
            CreateEventView()
                .tabItem {
                    Label("Create", systemImage: selectedTab == 1 ? "plus.circle.fill" : "plus.circle")
                }
                .tag(1)
            
            // Registrations
            OrganizerRegistrationsView()
                .tabItem {
                    Label("Registrations", systemImage: selectedTab == 2 ? "person.3.fill" : "person.3")
                }
                .tag(2)
            
            // Insights
            OrganizerInsightsView()
                .tabItem {
                    Label("Insights", systemImage: selectedTab == 3 ? "chart.bar.fill" : "chart.bar")
                }
                .tag(3)
            
            // Profile
            ProfileView()
                .tabItem {
                    Label("Profile", systemImage: selectedTab == 4 ? "person.circle.fill" : "person.circle")
                }
                .tag(4)
        }
        .tint(.brandPrimary)
    }
}

#Preview {
    OrganizerMainView()
        .environmentObject(AuthViewModel())
}
