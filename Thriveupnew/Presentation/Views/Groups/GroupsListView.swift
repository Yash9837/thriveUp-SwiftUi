//
//  GroupsListView.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import SwiftUI

//
//  GroupsListView.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import SwiftUI

struct GroupsListView: View {
    @StateObject private var eventGroupRepository = EventGroupRepository()
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var searchText = ""
    
    var body: some View {
        ZStack {
            Color(uiColor: .systemGroupedBackground).ignoresSafeArea()
            
            if filteredEventGroups.isEmpty {
                emptyStateView(
                    icon: "calendar.badge.plus",
                    title: "No Event Groups",
                    message: "Join events to get added to their group chats",
                    color: .blue
                )
            } else {
                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: 12) {
                        // Search Bar
                        searchBar
                        
                        ForEach(filteredEventGroups) { group in
                            NavigationLink(destination: groupDetailView(eventGroup: group)) {
                                EventGroupCard(group: group)
                            }
                            .buttonStyle(ScaleButtonStyle())
                        }
                        
                        Color.clear.frame(height: 100)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                }
            }
        }
        .onAppear {
            loadGroups()
        }
    }
    
    // MARK: - Search Bar
    
    private var searchBar: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.secondary)
            
            TextField("Search event groups...", text: $searchText)
                .font(.system(size: 15, weight: .medium))
            
            if !searchText.isEmpty {
                Button { searchText = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(14)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: Color.black.opacity(0.04), radius: 8, y: 3)
    }
    
    // MARK: - Filtered Groups
    
    private var filteredEventGroups: [EventGroupModel] {
        if searchText.isEmpty {
            return eventGroupRepository.eventGroups
        }
        return eventGroupRepository.eventGroups.filter { group in
            group.eventName.lowercased().contains(searchText.lowercased())
        }
    }
    
    // MARK: - Empty State
    
    private func emptyStateView(icon: String, title: String, message: String, color: Color) -> some View {
        VStack(spacing: 24) {
            Spacer()
            
            ZStack {
                Circle()
                    .fill(color.opacity(0.1))
                    .frame(width: 120, height: 120)
                
                Image(systemName: icon)
                    .font(.system(size: 48))
                    .foregroundStyle(color)
            }
            
            VStack(spacing: 8) {
                Text(title)
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(.primary)
                
                Text(message)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }
            
            Spacer()
        }
    }
    
    // MARK: - Detail Views
    
    private func groupDetailView(eventGroup: EventGroupModel) -> some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header Card
                VStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .fill(LinearGradient(colors: [.blue, .cyan], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 100, height: 100)
                        
                        Image(systemName: "calendar.circle.fill")
                            .font(.system(size: 48))
                            .foregroundStyle(.white)
                    }
                    
                    Text(eventGroup.eventName)
                        .font(.system(size: 24, weight: .bold))
                        .multilineTextAlignment(.center)
                    
                    HStack(spacing: 8) {
                        Image(systemName: "person.3.fill")
                        .font(.system(size: 12))
                        Text("\(eventGroup.memberIds.count) members")
                            .font(.system(size: 14, weight: .semibold))
                    }
                    .foregroundStyle(.secondary)
                }
                .padding(24)
                .frame(maxWidth: .infinity)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 24))
                .shadow(color: .black.opacity(0.05), radius: 10, y: 5)
                
                // Members List
                VStack(alignment: .leading, spacing: 16) {
                    Text("Members")
                        .font(.system(size: 18, weight: .bold))
                        .padding(.horizontal, 4)
                    
                    if eventGroup.memberIds.isEmpty {
                        Text("No members yet")
                            .foregroundStyle(.secondary)
                            .padding()
                    } else {
                        ForEach(eventGroup.memberIds, id: \.self) { memberId in
                            HStack {
                                    Circle()
                                        .fill(Color.gray.opacity(0.2))
                                        .frame(width: 40, height: 40)
                                        .overlay(Image(systemName: "person.fill").foregroundStyle(.gray))
                                    
                                    Text("Member") // Ideally we'd fetch names
                                        .font(.system(size: 16, weight: .medium))
                                    
                                    Spacer()
                            }
                            .padding()
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                }
            }
            .padding(20)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("Event Group")
        .navigationBarTitleDisplayMode(.inline)
    }
    
    // MARK: - Helper Methods
    
    private func loadGroups() {
        guard let userId = authViewModel.currentUser?.id else { return }
        Task {
            do {
                eventGroupRepository.eventGroups = try await eventGroupRepository.fetchUserEventGroups(userId: userId)
            } catch {
                print("Error loading groups: \(error)")
            }
        }
    }
}

// MARK: - Event Group Card

struct EventGroupCard: View {
    let group: EventGroupModel
    
    var body: some View {
        HStack(spacing: 16) {
            // Icon with gradient
            ZStack {
                Circle()
                    .fill(LinearGradient(colors: [.blue, .cyan], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 56, height: 56)
                
                Image(systemName: "calendar")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(.white)
            }
            
            // Content
            VStack(alignment: .leading, spacing: 6) {
                Text(group.eventName)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                
                HStack(spacing: 6) {
                    Image(systemName: "person.3.fill")
                        .font(.system(size: 11))
                    Text("\(group.memberIds.count) members")
                        .font(.system(size: 13, weight: .medium))
                }
                .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(16)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: Color.black.opacity(0.04), radius: 8, y: 4)
    }
}

#Preview {
    GroupsListView()
        .environmentObject(AuthViewModel())
}
