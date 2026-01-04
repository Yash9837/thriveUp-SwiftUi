//
//  FriendRequestsView.swift
//  ThriveUp
//
//  Created on 12/22/25.
//

import SwiftUI

struct FriendRequestsView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var viewModel = FriendsViewModel()
    
    @State private var showProfileSheet = false
    @State private var selectedUserId: String?
    
    var body: some View {
        ZStack {
            // Background
            Color(uiColor: .systemGroupedBackground)
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Custom Header
                HStack(alignment: .bottom) {
                    Text("Requests")
                        .font(.system(size: 34, weight: .black))
                        .foregroundStyle(Color.primary)
                    Spacer()
                    // Notification Bell (Visual Only)
                    Image(systemName: "bell.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(Color.thriveOrange)
                        .padding(10)
                        .background(Color.white)
                        .clipShape(Circle())
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 10)
                .background(Color(uiColor: .systemGroupedBackground))
                
                // Scroll Content
                ScrollView {
                    LazyVStack(spacing: 24) {
                        
                        // MARK: - Quirky Stats Row
                        if !viewModel.pendingRequests.isEmpty || !viewModel.sentRequests.isEmpty {
                            HStack(spacing: 16) {
                                if !viewModel.pendingRequests.isEmpty {
                                    QuirkyBentoStatCard(
                                        value: "\(viewModel.pendingRequests.count)",
                                        label: "Pending",
                                        icon: "envelope.badge.fill",
                                        colors: [Color.orange, Color.pink],
                                        rotation: -15
                                    )
                                }
                                
                                if !viewModel.sentRequests.isEmpty {
                                    QuirkyBentoStatCard(
                                        value: "\(viewModel.sentRequests.count)",
                                        label: "Sent",
                                        icon: "paperplane.fill",
                                        colors: [Color.blue, Color.purple],
                                        rotation: 15
                                    )
                                }
                            }
                            .padding(.horizontal, 20)
                            .padding(.top, 10)
                        }
                        
                        // Pending Requests Section
                        if !viewModel.pendingRequests.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("PENDING (\(viewModel.pendingRequests.count))")
                                    .font(.system(size: 11, weight: .heavy))
                                    .tracking(1)
                                    .foregroundStyle(.secondary)
                                    .padding(.horizontal, 20)
                                
                                ForEach(viewModel.pendingRequests) { request in
                                    FriendRequestRow(
                                        request: request,
                                        onAccept: {
                                            Task {
                                                await viewModel.acceptFriendRequest(request: request)
                                            }
                                        },
                                        onReject: {
                                            Task {
                                                await viewModel.rejectFriendRequest(requestId: request.id)
                                            }
                                        },
                                        onTapProfile: {
                                            selectedUserId = request.fromUserId
                                            showProfileSheet = true
                                        }
                                    )
                                    .padding(.horizontal, 20)
                                }
                            }
                            .transition(.move(edge: .top).combined(with: .opacity))
                        }
                        
                        // Sent Requests Section
                        if !viewModel.sentRequests.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("SENT (\(viewModel.sentRequests.count))")
                                    .font(.system(size: 11, weight: .heavy))
                                    .tracking(1)
                                    .foregroundStyle(.secondary)
                                    .padding(.horizontal, 20)
                                
                                ForEach(viewModel.sentRequests) { request in
                                    SentRequestRow(
                                        request: request,
                                        onCancel: {
                                            guard let currentUserId = authViewModel.currentUser?.id else { return }
                                            Task {
                                                await viewModel.cancelFriendRequest(requestId: request.id, currentUserId: currentUserId)
                                            }
                                        },
                                        viewModel: viewModel
                                    )
                                    .padding(.horizontal, 20)
                                }
                            }
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                        }
                        
                        // Bottom Padding
                        Color.clear.frame(height: 100)
                    }
                    .padding(.top, 16)
                    .animation(.spring(response: 0.4, dampingFraction: 0.8), value: viewModel.pendingRequests)
                    .animation(.spring(response: 0.4, dampingFraction: 0.8), value: viewModel.sentRequests)
                }
            }
        }
        .navigationBarHidden(true)
        .overlay {
            if viewModel.pendingRequests.isEmpty && viewModel.sentRequests.isEmpty {
                EmptyRequestsView()
            }
        }
        .sheet(isPresented: $showProfileSheet) {
            // Mock, usually we'd fetch the user profile
            Text("User Profile")
        }
        .onAppear {
            guard let currentUserId = authViewModel.currentUser?.id else { return }
            viewModel.startListening(userId: currentUserId)
        }
        .onDisappear {
            viewModel.stopListening()
        }
    }
}

// MARK: - Friend Request Row

// MARK: - Friend Request Row

// MARK: - Friend Request Row (Premium)
struct FriendRequestRow: View {
    let request: FriendRequest
    let onAccept: () -> Void
    let onReject: () -> Void
    let onTapProfile: () -> Void
    
    // Internal Flash State for Micro-interactions
    @State private var flashColor: Color = .clear
    
    var body: some View {
        HStack(spacing: 16) {
            // Avatar (Larger)
            Button(action: onTapProfile) {
                ZStack {
                    Circle()
                        .fill(Color(uiColor: .systemGray6))
                        .frame(width: 56, height: 56)
                    
                    if let urlString = request.fromUserImageUrl, let url = URL(string: urlString) {
                        CachedAsyncImage(url: url) { image in
                            image.resizable().aspectRatio(contentMode: .fill)
                        } placeholder: {
                            Text(request.fromUserName.prefix(1).uppercased())
                                .font(.system(size: 22, weight: .black))
                                .foregroundStyle(Color.thriveOrange.opacity(0.5))
                        }
                        .frame(width: 56, height: 56)
                        .clipShape(Circle())
                    } else {
                        Text(request.fromUserName.prefix(1).uppercased())
                            .font(.system(size: 22, weight: .black))
                            .foregroundStyle(Color.thriveOrange.opacity(0.5))
                    }
                }
            }
            .buttonStyle(ScaleButtonStyle())
            
            // Info
            VStack(alignment: .leading, spacing: 4) {
                Text(request.fromUserName)
                    .font(.system(size: 17, weight: .black))
                    .foregroundStyle(Color.primary)
                    .lineLimit(1)
                
                HStack(spacing: 4) {
                    if let collegeId = request.fromUserCollegeId {
                        Text(collegeId.uppercased())
                            .font(.system(size: 10, weight: .heavy))
                            .tracking(0.5)
                            .foregroundStyle(Color.thriveOrange)
                        Text("•")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Text(timeAgo(from: request.createdAt))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.secondary)
                }
            }
            
            Spacer()
            
            // Action Buttons
            HStack(spacing: 10) {
                // Reject
                Button {
                    triggerFlash(.red)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                        onReject()
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color.red)
                        .frame(width: 40, height: 40)
                        .background(Color.red.opacity(0.1))
                        .clipShape(Circle())
                }
                .buttonStyle(ScaleButtonStyle())
                
                // Accept (ThriveOrange)
                Button {
                    triggerFlash(Color.thriveOrange)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                        onAccept()
                    }
                } label: {
                    Image(systemName: "checkmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color.white)
                        .frame(width: 44, height: 44)
                        .background(Color.thriveOrange)
                        .clipShape(Circle())
                        .shadow(color: Color.thriveOrange.opacity(0.4), radius: 6, x: 0, y: 3)
                }
                .buttonStyle(ScaleButtonStyle())
            }
        }
        .padding(16)
        // Background with Flash Overlay
        .background(
            ZStack {
                Color.white
                flashColor.opacity(0.15)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(flashColor == .clear ? Color.clear : flashColor.opacity(0.5), lineWidth: 2)
        )
        .shadow(color: Color.black.opacity(0.06), radius: 12, x: 0, y: 5)
    }
    
    private func timeAgo(from date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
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

// MARK: - Sent Request Row (Premium)
struct SentRequestRow: View {
    let request: FriendRequest
    let onCancel: () -> Void
    @ObservedObject var viewModel: FriendsViewModel
    @State private var toUser: UserModel?
    
    // Internal Flash
    @State private var flashColor: Color = .clear
    
    var body: some View {
        HStack(spacing: 16) {
            // Avatar (Recipient - Larger)
            ZStack {
                Circle()
                    .fill(Color(uiColor: .systemGray6))
                    .frame(width: 56, height: 56)
                
                // Show recipient's image if available
                if let urlString = request.toUserImageUrl, let url = URL(string: urlString) {
                    CachedAsyncImage(url: url) { image in
                        image.resizable().aspectRatio(contentMode: .fill)
                    } placeholder: {
                        Text((request.toUserName ?? "?").prefix(1).uppercased())
                            .font(.system(size: 22, weight: .black))
                            .foregroundStyle(Color.thriveOrange.opacity(0.5))
                    }
                    .frame(width: 56, height: 56)
                    .clipShape(Circle())
                } else {
                    Text((request.toUserName ?? "?").prefix(1).uppercased())
                        .font(.system(size: 22, weight: .black))
                        .foregroundStyle(Color.thriveOrange.opacity(0.5))
                }
            }
            
            // Info
            VStack(alignment: .leading, spacing: 4) {
                if let toName = request.toUserName {
                    Text(toName)
                        .font(.system(size: 17, weight: .black))
                        .foregroundStyle(Color.primary)
                        .lineLimit(1)
                } else {
                    Text("Request Sent")
                        .font(.system(size: 17, weight: .black))
                        .foregroundStyle(Color.primary)
                }
                
                HStack(spacing: 4) {
                    Text("Pending")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundStyle(Color.thriveOrange)
                    Text("•")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text(timeAgo(from: request.createdAt))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.secondary)
                }
            }
            
            Spacer()
            
            // Cancel Button
            Button {
                triggerFlash(.red)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                    onCancel()
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color.red)
                    .frame(width: 40, height: 40)
                    .background(Color.red.opacity(0.1))
                    .clipShape(Circle())
            }
            .buttonStyle(ScaleButtonStyle())
        }
        .padding(16)
        .background(
            ZStack {
                Color.white
                flashColor.opacity(0.15)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(flashColor == .clear ? Color.clear : flashColor.opacity(0.5), lineWidth: 2)
        )
        .shadow(color: Color.black.opacity(0.06), radius: 12, x: 0, y: 5)
    }
    
    private func timeAgo(from date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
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

struct EmptyRequestsView: View {
    var body: some View {
        VStack(spacing: 24) {
            ZStack {
                Circle()
                    .fill(Color.thriveOrange.opacity(0.1))
                    .frame(width: 100, height: 100)
                Image(systemName: "tray.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(Color.thriveOrange)
            }
            
            VStack(spacing: 8) {
                Text("No Requests")
                    .font(.system(size: 20, weight: .black))
                    .foregroundStyle(.primary)
                
                Text("You're all caught up!")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(40)
    }
}

#Preview {
    FriendRequestsView()
        .environmentObject(AuthViewModel())
}

// MARK: - Quirky Bento Stat Card
struct QuirkyBentoStatCard: View {
    let value: String
    let label: String
    let icon: String
    let colors: [Color]
    let rotation: Double
    
    var body: some View {
        ZStack(alignment: .bottomLeading) {
            // Background Icon (Zoomed and Tilted)
            GeometryReader { geo in
                Image(systemName: icon)
                    .font(.system(size: 80)) // Huge
                    .foregroundStyle(.white.opacity(0.15))
                    .rotationEffect(.degrees(rotation))
                    .offset(x: geo.size.width - 40, y: 10) // Push to corner
            }
            .clipShape(RoundedRectangle(cornerRadius: 24))
            
            VStack(alignment: .leading, spacing: 4) {
                Text(value)
                    .font(.system(size: 38, weight: .black))
                    .foregroundStyle(.white)
                    .contentTransition(.numericText())
                
                Text(label.uppercased())
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white.opacity(0.9))
                    .tracking(1)
            }
            .padding(20)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 120) // Bento Height
        .background(
            LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .shadow(color: colors.first?.opacity(0.3) ?? .clear, radius: 8, x: 0, y: 4)
    }
}
