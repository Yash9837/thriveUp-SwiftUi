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
                        
                        // Full Width Friend Action Button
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
    
    @ViewBuilder
    private var friendActionCard: some View {
        Button {
            if friendshipStatus == .none {
                sendRequest()
            }
        } label: {
            ZStack(alignment: .center) {
                Color.thriveOrange
                
                // Icon styling (Background graphic)
                GeometryReader { geo in
                    Image(systemName: friendActionIcon)
                        .font(.system(size: 60))
                        .foregroundStyle(.white.opacity(0.1))
                        .offset(x: geo.size.width - 60, y: 10)
                }
                
                HStack(spacing: 12) {
                    if isProcessing {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: friendActionIcon)
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(.white)
                        
                        VStack(alignment: .leading, spacing: 0) {
                            Text(friendActionTitle)
                                .font(.system(size: 18, weight: .black))
                                .foregroundStyle(.white)
                            
                            Text(friendActionSubtitle)
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(.white.opacity(0.8))
                        }
                    }
                }
            }
            .frame(height: 80)
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .shadow(color: Color.thriveOrange.opacity(0.3), radius: 8, x: 0, y: 4)
        }
        .disabled(friendshipStatus != .none || isProcessing)
    }
    
    // MARK: - Logic Helpers
    
    private var friendActionIcon: String {
        switch friendshipStatus {
        case .accepted: return "person.2.fill"
        case .pending: return "clock.fill"
        case .none: return "person.badge.plus"
        default: return "person.fill"
        }
    }
    
    private var friendActionTitle: String {
        switch friendshipStatus {
        case .accepted: return "FRIENDS"
        case .pending: return "PENDING"
        case .none: return "ADD\nFRIEND"
        default: return "ADD"
        }
    }
    
    private var friendActionSubtitle: String {
        switch friendshipStatus {
        case .accepted: return "CONNECTED"
        case .pending: return "WAITING"
        case .none: return "CONNECT"
        default: return "Action"
        }
    }
    
    // Computed property for "Message" availability
    private var canMessage: Bool {
        friendshipStatus == .accepted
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
                to: user.id
            )
            
            await loadFriendshipStatus()
            
            await MainActor.run {
                isProcessing = false
            }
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
                Text(title)
                    .font(.system(size: 12, weight: .heavy))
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
        .clipShape(RoundedRectangle(cornerRadius: 32))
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
