//
//  UserProfileView.swift
//  ThriveUp
//
//  Created on 12/22/25.
//

import SwiftUI

struct UserProfileView: View {
    let user: UserModel
    @EnvironmentObject var authViewModel: AuthViewModel
    @EnvironmentObject var friendsViewModel: FriendsViewModel
    @Environment(\.dismiss) var dismiss
    
    @State private var friendshipStatus: FriendshipStatus?
    @State private var isProcessing = false
    @State private var animateEntry = false
    
    var body: some View {
        ZStack {
            // MARK: - Canvas Background
            Color(uiColor: .systemGroupedBackground)
                .ignoresSafeArea()
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    
                    // MARK: - 1. Header
                    HStack(alignment: .bottom) {
                        Text("Profile")
                            .font(.system(size: 42, weight: .black))
                            .foregroundStyle(Color.primary)
                        
                        Spacer()
                        
                        // Close Action
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 50, height: 50)
                                .background(Color.black)
                                .clipShape(Circle())
                                .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: 5)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    .offset(y: animateEntry ? 0 : -20)
                    .opacity(animateEntry ? 1 : 0)
                    
                    // MARK: - 2. Bento Layout: Vertical Stack
                    VStack(spacing: 16) {
                        // Big Avatar Card (Full Width)
                        ZStack(alignment: .bottomLeading) {
                            Color.white
                            
                            // Image
                            GeometryReader { geo in
                                if let imageUrl = user.profileImageURL,
                                   let url = URL(string: imageUrl) {
                                    AsyncImage(url: url) { image in
                                        image.resizable()
                                            .aspectRatio(contentMode: .fill)
                                            .frame(width: geo.size.width, height: geo.size.height)
                                            .clipped()
                                    } placeholder: {
                                        Color.gray.opacity(0.1)
                                    }
                                } else {
                                    Image(systemName: "person.fill")
                                        .resizable()
                                        .aspectRatio(contentMode: .fit)
                                        .foregroundStyle(.gray.opacity(0.3))
                                        .padding(40)
                                        .frame(width: geo.size.width, height: geo.size.height)
                                }
                            }
                            
                            // Overlay Gradient
                            LinearGradient(colors: [.black.opacity(0.8), .clear], startPoint: .bottom, endPoint: .top)
                                .frame(height: 180)
                            
                            // Overlay Content
                            VStack(alignment: .leading, spacing: 6) {
                                // Name & College
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(user.name)
                                        .font(.system(size: 32, weight: .bold))
                                        .foregroundStyle(.white)
                                        .lineLimit(2)
                                    
                                    if let college = user.college ?? user.collegeId {
                                        Text(college)
                                            .font(.system(size: 16, weight: .medium))
                                            .foregroundStyle(.white.opacity(0.9))
                                    }
                                }
                                
                                // Bio & Description
                                if let description = user.description, !description.isEmpty {
                                    Text(description)
                                        .font(.system(size: 14, weight: .regular))
                                        .foregroundStyle(.white.opacity(0.85))
                                        .lineLimit(3)
                                        .padding(.top, 4)
                                } else if let bio = user.bio, !bio.isEmpty {
                                    Text(bio)
                                        .font(.system(size: 14, weight: .regular))
                                        .foregroundStyle(.white.opacity(0.85))
                                        .lineLimit(3)
                                        .padding(.top, 4)
                                }
                                
                                // Social Links
                                HStack(spacing: 12) {
                                    if let linkedin = user.linkedinUrl, !linkedin.isEmpty {
                                        Link(destination: URL(string: linkedin) ?? URL(string: "https://linkedin.com")!) {
                                            HStack(spacing: 6) {
                                                Image(systemName: "link")
                                                    .font(.system(size: 12, weight: .bold))
                                                Text("LinkedIn")
                                                    .font(.system(size: 12, weight: .bold))
                                            }
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 8)
                                            .background(.ultraThinMaterial)
                                            .clipShape(Capsule())
                                            .foregroundStyle(.white)
                                        }
                                    }
                                    
                                    if let github = user.githubUrl, !github.isEmpty {
                                        Link(destination: URL(string: github) ?? URL(string: "https://github.com")!) {
                                            HStack(spacing: 6) {
                                                Image(systemName: "curlybraces")
                                                    .font(.system(size: 12, weight: .bold))
                                                Text("GitHub")
                                                    .font(.system(size: 12, weight: .bold))
                                            }
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 8)
                                            .background(.ultraThinMaterial)
                                            .clipShape(Capsule())
                                            .foregroundStyle(.white)
                                        }
                                    }
                                }
                                .padding(.top, 8)
                            }
                            .padding(24)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 380) // Taller to fit description/links
                        .clipShape(RoundedRectangle(cornerRadius: 32))
                        .shadow(color: Color.black.opacity(0.05), radius: 15, x: 0, y: 8)
                        
                        // Full Width Friend Action Card (White Card + Gradient Button)
                        friendActionCard
                    }
                    .padding(.horizontal, 20)
                    .offset(y: animateEntry ? 0 : 30)
                    .opacity(animateEntry ? 1 : 0)
                    
                    // MARK: - 3. Content Rows
                    VStack(spacing: 16) {
                        // Interests
                        if !user.interests.isEmpty {
                            UserProfileBentoFlowCard(title: "INTERESTS", items: user.interests, color: .thriveOrange)
                        }
                        
                        // Tech Stack
                        if !user.techStack.isEmpty {
                            UserProfileBentoFlowCard(title: "TECH STACK", items: user.techStack, color: .black)
                        }
                    }
                    .padding(.horizontal, 20)
                    .offset(y: animateEntry ? 0 : 40)
                    .opacity(animateEntry ? 1 : 0)
                    
                    Spacer(minLength: 40)
                }
            }
        }
        .task {
            await loadFriendshipStatus()
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
                animateEntry = true
            }
        }
    }
    
    // MARK: - Action Cards
    
    @State private var flashColor: Color = .clear
    
    @ViewBuilder
    private var friendActionCard: some View {
        HStack {
            // Label Section
            VStack(alignment: .leading, spacing: 4) {
                Text(friendActionSubtitle.uppercased())
                    .font(.system(size: 10, weight: .black))
                    .tracking(1)
                    .foregroundStyle(Color.secondary)
                
                Text(friendActionTitle)
                    .font(.system(size: 20, weight: .black)) // 20pt Black
                    .foregroundStyle(Color.primary)
            }
            
            Spacer()
            
            // Premium Gradient Pill Button
            Button {
                if friendshipStatus == .none {
                    triggerFlash(.thriveOrange)
                    sendRequest()
                }
            } label: {
                if isProcessing {
                    ProgressView()
                        .tint(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(Color.thriveOrange)
                        .clipShape(Capsule())
                } else if friendshipStatus == .accepted {
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark")
                            .font(.system(size: 14, weight: .black))
                        Text("FRIENDS")
                            .font(.system(size: 14, weight: .black))
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .foregroundStyle(.white)
                    .background(
                        LinearGradient(colors: [.green, .mint], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                    .clipShape(Capsule())
                    .shadow(color: Color.green.opacity(0.4), radius: 6, y: 3)
                    
                } else if friendshipStatus == .pending {
                    Text("PENDING")
                        .font(.system(size: 14, weight: .black))
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .foregroundStyle(Color.thriveOrange)
                        .background(Color.thriveOrange.opacity(0.1))
                        .clipShape(Capsule())
                        
                } else {
                    // "Add Friend" State
                    HStack(spacing: 6) {
                        Image(systemName: "plus")
                            .font(.system(size: 14, weight: .black))
                        Text("CONNECT")
                            .font(.system(size: 14, weight: .black))
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .foregroundStyle(.white)
                    .background(
                        LinearGradient(colors: [Color.thriveOrange, Color.orange], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                    .clipShape(Capsule())
                    .shadow(color: Color.thriveOrange.opacity(0.4), radius: 6, y: 3)
                }
            }
            .buttonStyle(ScaleButtonStyle())
            .disabled(friendshipStatus == .pending || isProcessing)
        }
        .padding(20)
        // Background & Flash
        .background(
            ZStack {
                Color.white
                flashColor.opacity(0.2)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .strokeBorder(flashColor == .clear ? Color.clear : flashColor.opacity(0.5), lineWidth: 2)
        )
        .shadow(color: Color.black.opacity(0.06), radius: 10, x: 0, y: 5)
    }
    
    // MARK: - Logic Helpers
    
    private var friendActionTitle: String {
        switch friendshipStatus {
        case .accepted: return "You are Friends"
        case .pending: return "Request Sent"
        case .none: return "Add Friend"
        default: return "Connect"
        }
    }
    
    private var friendActionSubtitle: String {
        switch friendshipStatus {
        case .accepted: return "Status"
        case .pending: return "Status"
        case .none: return "Action"
        default: return "Action"
        }
    }
    
    private func loadFriendshipStatus() async {
        guard let currentUserId = authViewModel.currentUser?.id else { return }
        friendshipStatus = await friendsViewModel.getFriendshipStatus(currentUserId: currentUserId, otherUserId: user.id)
    }
    
    private func sendRequest() {
        guard let currentUser = authViewModel.currentUser else { return }
        isProcessing = true
        
        Task {
            await friendsViewModel.sendFriendRequest(
                from: currentUser,
                to: user
            )
            
            await loadFriendshipStatus()
            
            await MainActor.run {
                isProcessing = false
            }
        }
    }
    
    private func triggerFlash(_ color: Color) {
        withAnimation(.easeIn(duration: 0.1)) {
            flashColor = color
        }
        withAnimation(.easeOut(duration: 0.4).delay(0.2)) {
            flashColor = .clear
        }
    }
}

// MARK: - Local Bento Components

fileprivate struct UserProfileBentoFlowCard: View {
    let title: String
    let items: [String]
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(title.uppercased())
                    .font(.system(size: 10, weight: .black)) // 10pt Black Uppercase
                    .tracking(1)
                    .foregroundStyle(color)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(color.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                Spacer()
            }
            
            SharedFlowLayout(spacing: 8) {
                ForEach(items, id: \.self) { item in
                    Text(item)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.primary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Color(uiColor: .systemGray6))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
        }
        .padding(20)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 24)) // 24pt
        .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 5)
    }
}

fileprivate struct SharedFlowLayout: Layout {
    var spacing: CGFloat = 8
    
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = computeRows(proposal: proposal, subviews: subviews)
        let height = rows.last?.maxY ?? 0
        return CGSize(width: proposal.width ?? 0, height: height)
    }
    
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = computeRows(proposal: proposal, subviews: subviews)
        for row in rows {
            for element in row.elements {
                element.subview.place(at: CGPoint(x: bounds.minX + element.x, y: bounds.minY + element.y), proposal: .unspecified)
            }
        }
    }
    
    struct Row {
        var elements: [Element]
        var maxY: CGFloat
    }
    
    struct Element {
        var subview: LayoutSubview
        var x: CGFloat
        var y: CGFloat
    }
    
    func computeRows(proposal: ProposedViewSize, subviews: Subviews) -> [Row] {
        var rows: [Row] = []
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var currentRowHeight: CGFloat = 0
        var currentElements: [Element] = []
        
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            
            if currentX + size.width > (proposal.width ?? 0) {
                // New row
                rows.append(Row(elements: currentElements, maxY: currentY + currentRowHeight))
                currentX = 0
                currentY += currentRowHeight + spacing
                currentRowHeight = 0
                currentElements = []
            }
            
            currentElements.append(Element(subview: subview, x: currentX, y: currentY))
            currentX += size.width + spacing
            currentRowHeight = max(currentRowHeight, size.height)
        }
        
        if !currentElements.isEmpty {
            rows.append(Row(elements: currentElements, maxY: currentY + currentRowHeight))
        }
        
        return rows
    }
}
