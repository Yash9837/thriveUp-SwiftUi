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
                        Label(" ", systemImage: "circle")
                    }
                    .tag(3)
            }
            
            // Profile image overlay
            Button {
                selectedTab = 3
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
                    .stroke(selectedTab == 3 ? Color.blue : Color.clear, lineWidth: 2)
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
