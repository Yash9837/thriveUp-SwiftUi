//
//  OrganizerMainView.swift
//  ThriveUp
//

import SwiftUI

struct OrganizerMainView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var selectedTab = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            OrganizerEventsView()
                .tabItem {
                    Label("Dashboard", systemImage: "rectangle.3.group.fill")
                }
                .tag(0)

            CreateEventView()
                .tabItem {
                    Label("Create", systemImage: "plus.circle.fill")
                }
                .tag(1)

            OrganizerChatListView()
                .tabItem {
                    Label("Messages", systemImage: "bubble.left.and.bubble.right.fill")
                }
                .tag(2)

            ProfileView()
                .tabItem {
                    Label("Profile", systemImage: "person.crop.circle")
                }
                .tag(3)
        }
    }
}

#Preview {
    OrganizerMainView()
        .environmentObject(AuthViewModel())
}
