//
//  GroupsListView.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import SwiftUI

struct GroupsListView: View {
    @StateObject private var eventGroupRepository = EventGroupRepository()
    @StateObject private var userGroupRepository = UserGroupRepository()
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var selectedTab = 0
    @State private var searchText = ""
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Segmented Control
                Picker("Group Type", selection: $selectedTab) {
                    Text("Event Groups").tag(0)
                    Text("User Groups").tag(1)
                }
                .pickerStyle(.segmented)
                .padding()
                
                // Content
                if selectedTab == 0 {
                    eventGroupsList
                } else {
                    userGroupsList
                }
            }
            .navigationTitle("Groups")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        // Create new group
                    } label: {
                        Image(systemName: "plus.circle.fill")
                    }
                }
            }
            .onAppear {
                loadGroups()
            }
        }
    }
    
    // MARK: - Event Groups List
    
    private var eventGroupsList: some View {
        ZStack {
            if filteredEventGroups.isEmpty {
                emptyStateView(
                    icon: "calendar.badge.plus",
                    title: "No Event Groups",
                    message: "Join events to automatically get added to their group chats"
                )
            } else {
                List {
                    ForEach(filteredEventGroups) { group in
                        NavigationLink(destination: groupDetailView(eventGroup: group)) {
                            EventGroupRowView(group: group)
                        }
                    }
                }
                .searchable(text: $searchText, prompt: "Search event groups")
            }
        }
    }
    
    // MARK: - User Groups List
    
    private var userGroupsList: some View {
        ZStack {
            if filteredUserGroups.isEmpty {
                emptyStateView(
                    icon: "person.3",
                    title: "No User Groups",
                    message: "Create or join groups to connect with like-minded people"
                )
            } else {
                List {
                    ForEach(filteredUserGroups) { group in
                        NavigationLink(destination: groupDetailView(userGroup: group)) {
                            UserGroupRowView(group: group)
                        }
                    }
                }
                .searchable(text: $searchText, prompt: "Search user groups")
            }
        }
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
    
    private var filteredUserGroups: [UserGroupModel] {
        if searchText.isEmpty {
            return userGroupRepository.userGroups
        }
        return userGroupRepository.userGroups.filter { group in
            group.name.lowercased().contains(searchText.lowercased()) ||
            (group.description?.lowercased().contains(searchText.lowercased()) ?? false)
        }
    }
    
    // MARK: - Empty State
    
    private func emptyStateView(icon: String, title: String, message: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 64))
                .foregroundColor(.gray)
            Text(title)
                .font(.title2)
                .fontWeight(.semibold)
            Text(message)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .padding()
    }
    
    // MARK: - Detail Views
    
    private func groupDetailView(eventGroup: EventGroupModel) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "calendar.circle.fill")
                .font(.system(size: 64))
                .foregroundColor(.blue)
            
            Text(eventGroup.eventName)
                .font(.title2)
                .fontWeight(.bold)
            
            Text("\(eventGroup.memberIds.count) members")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            Text("Group chat coming in next phase")
                .font(.body)
                .foregroundColor(.secondary)
                .padding()
        }
        .navigationTitle("Event Group")
    }
    
    private func groupDetailView(userGroup: UserGroupModel) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "person.3.fill")
                .font(.system(size: 64))
                .foregroundColor(.purple)
            
            Text(userGroup.name)
                .font(.title2)
                .fontWeight(.bold)
            
            if let description = userGroup.description {
                Text(description)
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            
            Text("\(userGroup.memberIds.count) members")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            Text("Group features coming in next phase")
                .font(.body)
                .foregroundColor(.secondary)
                .padding()
        }
        .navigationTitle("User Group")
    }
    
    // MARK: - Helper Methods
    
    private func loadGroups() {
        guard let userId = authViewModel.currentUser?.id else { return }
        Task {
            do {
                eventGroupRepository.eventGroups = try await eventGroupRepository.fetchUserEventGroups(userId: userId)
                userGroupRepository.userGroups = try await userGroupRepository.fetchUserGroups(userId: userId)
            } catch {
                print("Error loading groups: \(error)")
            }
        }
    }
}

// MARK: - Event Group Row View

struct EventGroupRowView: View {
    let group: EventGroupModel
    
    var body: some View {
        HStack(spacing: 12) {
            // Icon
            ZStack {
                Circle()
                    .fill(Color.blue.opacity(0.2))
                    .frame(width: 50, height: 50)
                
                Image(systemName: "calendar.circle.fill")
                    .font(.title2)
                    .foregroundColor(.blue)
            }
            
            // Content
            VStack(alignment: .leading, spacing: 4) {
                Text(group.eventName)
                    .font(.headline)
                    .lineLimit(1)
                
                Text("\(group.memberIds.count) members")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
        .padding(.vertical, 4)
    }
}

// MARK: - User Group Row View

struct UserGroupRowView: View {
    let group: UserGroupModel
    
    var body: some View {
        HStack(spacing: 12) {
            // Icon
            ZStack {
                Circle()
                    .fill(Color.purple.opacity(0.2))
                    .frame(width: 50, height: 50)
                
                Image(systemName: "person.3.fill")
                    .font(.title2)
                    .foregroundColor(.purple)
            }
            
            // Content
            VStack(alignment: .leading, spacing: 4) {
                Text(group.name)
                    .font(.headline)
                    .lineLimit(1)
                
                Text("\(group.memberIds.count) members")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    GroupsListView()
        .environmentObject(AuthViewModel())
}
