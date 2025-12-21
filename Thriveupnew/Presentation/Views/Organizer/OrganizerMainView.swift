//
//  OrganizerMainView.swift
//  ThriveUp
//

import SwiftUI

struct OrganizerMainView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var selectedTab = 0
    
    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            TabView(selection: $selectedTab) {
                OrganizerEventsView()
                    .tabItem {
                        Label("Events", systemImage: "calendar.circle.fill")
                    }
                    .tag(0)
                
                CreateEventView()
                    .tabItem {
                        Label("Create", systemImage: "plus.circle.fill")
                    }
                    .tag(1)
                
                OrganizerRegistrationsView()
                    .tabItem {
                        Label("People", systemImage: "person.3.fill")
                    }
                    .tag(2)
                
                OrganizerInsightsView()
                    .tabItem {
                        Label("Insights", systemImage: "chart.bar.fill")
                    }
                    .tag(3)
                
                ProfileView()
                    .tabItem {
                        Label(" ", systemImage: "circle")
                    }
                    .tag(4)
            }
            
            // Profile image overlay
            Button {
                selectedTab = 4
            } label: {
                if let url = authViewModel.currentUser?.profileImageURL,
                   !url.isEmpty {
                    AsyncImage(url: URL(string: url)) { image in
                        image.resizable().scaledToFill()
                    } placeholder: {
                        Image(systemName: "person.crop.circle.fill")
                            .resizable()
                            .foregroundColor(.gray)
                    }
                } else {
                    Image(systemName: "person.crop.circle.fill")
                        .resizable()
                        .foregroundColor(.gray)
                }
            }
            .frame(width: 40, height: 40)
            .clipShape(Circle())
            .overlay(
                Circle()
                    .stroke(selectedTab == 4 ? Color.blue : Color.clear, lineWidth: 2)
            )
            .padding(.trailing, 40)
            .padding(.bottom, -1)
        }
    }
}

#Preview {
    OrganizerMainView()
        .environmentObject(AuthViewModel())
}
