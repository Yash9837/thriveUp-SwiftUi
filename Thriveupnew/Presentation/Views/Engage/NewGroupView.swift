
//
//  NewGroupView.swift
//  ThriveUp
//
//  "Quirky & Lively" Premium Redesign
//
//

import SwiftUI

struct NewGroupView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var friendsViewModel: FriendsViewModel
    @ObservedObject var chatRepository: ChatRepository
    
    var onGroupCreated: (String) -> Void
    
    @State private var groupName = ""
    @State private var selectedFriendIds: Set<String> = []
    @State private var searchText = ""
    @State private var isCreating = false
    
    // UI/Animation State
    @State private var animateEntry = false
    @State private var isBreathing = false
    
    var body: some View {
        ZStack {
            // Background
            Color(uiColor: .systemGroupedBackground)
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 32) {
                        
                        // 1. HEADER
                        headerSection
                            .offset(y: animateEntry ? 0 : -20)
                            .opacity(animateEntry ? 1 : 0)
                        
                        // 2. GROUP ICON PICKER (Placeholder style for now, but premium UI)
                        groupIconSection
                            .offset(y: animateEntry ? 0 : 20)
                            .opacity(animateEntry ? 1 : 0)
                        
                        // 3. GROUP DETAILS (Name)
                        groupDetailsSection
                            .offset(y: animateEntry ? 0 : 30)
                            .opacity(animateEntry ? 1 : 0)
                        
                        // 4. MEMBER SELECTION
                        memberSelectionSection
                            .offset(y: animateEntry ? 0 : 40)
                            .opacity(animateEntry ? 1 : 0)
                        
                        // Space for floating button
                        Color.clear.frame(height: 100)
                    }
                    .padding(.top, 20)
                }
            }
            
            // Floating Action Button
            VStack {
                Spacer()
                createButton
                    .offset(y: animateEntry ? 0 : 100)
                    .opacity(animateEntry ? 1 : 0)
            }
            .padding(.bottom, 20) // Adjust for safe area if needed
        }
        .navigationBarHidden(true)
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
                animateEntry = true
            }
            isBreathing = true
        }
    }
    
    // MARK: - COMPONENTS
    
    private var headerSection: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: -5) {
                Text("Create")
                    .font(.system(size: 20, weight: .black))
                    .foregroundStyle(.secondary)
                    .tracking(2)
                    .opacity(0.8)
                Text("New Group")
                    .font(.system(size: 42, weight: .black))
                    .foregroundStyle(
                        LinearGradient(colors: [.primary, .primary.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
            }
            Spacer()
            
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(.red.opacity(0.8))
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
    }
    
    private var groupIconSection: some View {
        Button {
            // Placeholder action
            let generator = UIImpactFeedbackGenerator(style: .light)
            generator.impactOccurred()
        } label: {
            ZStack {
                Color(uiColor: .systemGray6)
                RoundedRectangle(cornerRadius: 32)
                    .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [10]))
                    .foregroundStyle(.gray.opacity(0.3))
                
                VStack(spacing: 16) {
                    Circle()
                        .fill(Color.white)
                        .frame(width: 80, height: 80)
                        .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 5)
                        .overlay(
                            Image(systemName: "camera.fill")
                                .font(.system(size: 30, weight: .bold))
                                .foregroundStyle(.gray)
                        )
                    Text("ADD GROUP PHOTO")
                        .font(.system(size: 14, weight: .heavy))
                        .foregroundStyle(.gray)
                        .tracking(1)
                }
            }
            .frame(height: 200) // Shorter than profile/event picker
            .padding(.horizontal, 20)
        }
    }
    
    private var groupDetailsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("DETAILS")
                .font(.caption).fontWeight(.black).foregroundStyle(.secondary).tracking(1)
                .padding(.leading, 8)
            
            VStack(alignment: .leading, spacing: 8) {
                TextField("Group Name", text: $groupName)
                    .font(.system(size: 36, weight: .black))
                    .kerning(-1)
                    .submitLabel(.done)
                    .tint(.primary)
                
                Rectangle()
                    .fill(groupName.isEmpty ? Color.gray.opacity(0.2) : Color.blue)
                    .frame(height: 4)
            }
            .padding(20)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .shadow(color: Color.black.opacity(0.03), radius: 10, x: 0, y: 5)
        }
        .padding(.horizontal, 20)
    }
    
    private var memberSelectionSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Title & Count
            HStack {
                Text("MEMBERS")
                    .font(.caption).fontWeight(.black).foregroundStyle(.secondary).tracking(1)
                Spacer()
                if !selectedFriendIds.isEmpty {
                    Text("\(selectedFriendIds.count) selected")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.blue)
                }
            }
            .padding(.horizontal, 24)
            
            // Selected Members Chips
            if !selectedFriendIds.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(Array(selectedFriendIds), id: \.self) { id in
                            if let friend = friendsViewModel.friends.first(where: { $0.friendId == id }) {
                                Button {
                                    withAnimation(.spring(response: 0.3)) {
                                        toggleSelection(for: friend)
                                    }
                                } label: {
                                    HStack(spacing: 6) {
                                        // Small Avatar
                                        if let imageUrl = friend.friendImageUrl, let url = URL(string: imageUrl) {
                                            AsyncImage(url: url) { img in
                                                img.resizable().aspectRatio(contentMode: .fill)
                                            } placeholder: {
                                                Color.gray.opacity(0.3)
                                            }
                                            .frame(width: 24, height: 24)
                                            .clipShape(Circle())
                                        }
                                        
                                        Text(friend.friendName.components(separatedBy: " ").first ?? "")
                                            .font(.system(size: 14, weight: .semibold))
                                        
                                        Image(systemName: "xmark.circle.fill")
                                            .font(.system(size: 14))
                                    }
                                    .padding(.leading, 6)
                                    .padding(.trailing, 12)
                                    .padding(.vertical, 8)
                                    .background(Color.blue)
                                    .foregroundStyle(.white)
                                    .clipShape(Capsule())
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                }
            }
            
            // Search & List Card
            VStack(spacing: 0) {
                // Search
                HStack(spacing: 12) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("Search to add...", text: $searchText)
                        .font(.system(size: 16))
                }
                .padding(16)
                .background(Color(uiColor: .systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .padding(16)
                
                // List
                LazyVStack(spacing: 0) {
                    ForEach(filteredFriends) { friend in
                        let isSelected = selectedFriendIds.contains(friend.friendId)
                        Button {
                            withAnimation(.spring(response: 0.3)) {
                                toggleSelection(for: friend)
                            }
                        } label: {
                            HStack(spacing: 16) {
                                // Avatar
                                if let imageUrl = friend.friendImageUrl, let url = URL(string: imageUrl) {
                                    AsyncImage(url: url) { image in
                                        image.resizable().aspectRatio(contentMode: .fill)
                                    } placeholder: {
                                        Circle().fill(Color.gray.opacity(0.1))
                                    }
                                    .frame(width: 44, height: 44)
                                    .clipShape(Circle())
                                } else {
                                    Circle().fill(Color.gray.opacity(0.1))
                                        .frame(width: 44, height: 44)
                                        .overlay(Text(friend.friendName.prefix(1)).foregroundStyle(.gray).fontWeight(.bold))
                                }
                                
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(friend.friendName)
                                        .font(.system(size: 16, weight: .semibold))
                                        .foregroundStyle(.primary)
                                    
                                    Text("ThriveUp Member")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                
                                Spacer()
                                
                                // Clean Checkmark
                                ZStack {
                                    Circle()
                                        .strokeBorder(isSelected ? Color.blue : Color.gray.opacity(0.3), lineWidth: 2)
                                        .frame(width: 24, height: 24)
                                    
                                    if isSelected {
                                        Circle()
                                            .fill(Color.blue)
                                            .frame(width: 14, height: 14)
                                    }
                                }
                            }
                            .padding(.horizontal, 20)
                            .padding(.vertical, 12)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(PlainButtonStyle())
                        
                        Divider().padding(.leading, 80)
                    }
                }
                .frame(maxHeight: 400) // Limit height
            }
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 5)
            .padding(.horizontal, 20)
        }
    }
    
    private var createButton: some View {
        Button {
            let generator = UIImpactFeedbackGenerator(style: .heavy)
            generator.impactOccurred()
            createGroup()
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(isCreating ? "Creating..." : "Ready?")
                        .font(.system(size: 14, weight: .heavy))
                        .tracking(1)
                        .foregroundStyle(.white.opacity(0.8))
                    
                    Text(isCreating ? "Grouping up..." : "Create Group")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(.white)
                }
                Spacer()
                if isCreating {
                    ProgressView()
                        .tint(.white)
                        .padding(12)
                        .background(Color.white.opacity(0.2))
                        .clipShape(Circle())
                } else {
                    Image(systemName: "arrow.right")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(12)
                        .background(Color.white.opacity(0.2))
                        .clipShape(Circle())
                        .rotationEffect(.degrees(isBreathing ? 10 : 0))
                }
            }
            .padding(24)
            .background(Color.black)
            .clipShape(RoundedRectangle(cornerRadius: 32))
            .shadow(color: Color.black.opacity(0.25), radius: 20, x: 0, y: 10)
            .scaleEffect(isBreathing ? 1.01 : 1.0)
        }
        .padding(.horizontal, 20)
        .disabled(groupName.isEmpty || selectedFriendIds.isEmpty || isCreating)
        .opacity((groupName.isEmpty || selectedFriendIds.isEmpty || isCreating) ? 0.8 : 1)
        .animation(.easeInOut(duration: 2).repeatForever(autoreverses: true), value: isBreathing)
    }
    
    // MARK: - LOGIC
    
    private var filteredFriends: [Friendship] {
        if searchText.isEmpty {
            return friendsViewModel.friends
        }
        return friendsViewModel.friends.filter { $0.friendName.lowercased().contains(searchText.lowercased()) }
    }
    
    private func toggleSelection(for friend: Friendship) {
        if selectedFriendIds.contains(friend.friendId) {
            selectedFriendIds.remove(friend.friendId)
        } else {
            selectedFriendIds.insert(friend.friendId)
        }
    }
    
    private func createGroup() {
        guard let currentUserId = chatRepository.currentUserId else { return }
        
        isCreating = true
        
        Task {
            do {
                let chatId = try await chatRepository.createGroupChat(
                    creatorId: currentUserId,
                    participantIds: Array(selectedFriendIds),
                    groupName: groupName
                )
                
                await MainActor.run {
                    isCreating = false
                    onGroupCreated(chatId)
                    dismiss()
                }
            } catch {
                print("Error creating group: \(error)")
                await MainActor.run {
                    isCreating = false
                }
            }
        }
    }
}
