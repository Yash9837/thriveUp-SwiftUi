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
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 24) {
                    // Pending Requests Section
                    if !viewModel.pendingRequests.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Pending Requests (\(viewModel.pendingRequests.count))")
                                .font(.system(size: 18, weight: .bold, design: .rounded))
                                .padding(.horizontal, 16)
                            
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
                            }
                        }
                    }
                    
                    // Sent Requests Section
                    if !viewModel.sentRequests.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Sent Requests (\(viewModel.sentRequests.count))")
                                .font(.system(size: 18, weight: .bold, design: .rounded))
                                .padding(.horizontal, 16)
                            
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
                            }
                        }
                    }
                    
                    // Bottom Padding
                    Color.clear.frame(height: 100)
                }
                .padding(.top, 16)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Friend Requests")
            .overlay {
                if viewModel.pendingRequests.isEmpty && viewModel.sentRequests.isEmpty {
                    EmptyRequestsView()
                }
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
}

// MARK: - Friend Request Row

// MARK: - Friend Request Row

struct FriendRequestRow: View {
    let request: FriendRequest
    let onAccept: () -> Void
    let onReject: () -> Void
    let onTapProfile: () -> Void
    
    var body: some View {
        HStack(spacing: 16) {
            // Avatar
            Button(action: onTapProfile) {
                ZStack {
                    Circle()
                        .fill(Color.white)
                        .frame(width: 60, height: 60)
                        .shadow(color: Color.black.opacity(0.1), radius: 4, x: 0, y: 2)
                    
                    AsyncImage(url: URL(string: request.fromUserImageUrl ?? "")) { image in
                        image.resizable()
                            .aspectRatio(contentMode: .fill)
                    } placeholder: {
                        Image(systemName: "person.fill")
                            .font(.system(size: 24))
                            .foregroundColor(.gray.opacity(0.5))
                    }
                    .frame(width: 54, height: 54)
                    .clipShape(Circle())
                }
            }
            .buttonStyle(PlainButtonStyle())
            
            // Info
            VStack(alignment: .leading, spacing: 4) {
                Text(request.fromUserName)
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                
                if let collegeId = request.fromUserCollegeId {
                    Text(collegeId)
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundColor(.secondary)
                }
                
                Text(timeAgo(from: request.createdAt))
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            // Action Buttons
            HStack(spacing: 12) {
                Button(action: onReject) {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.red)
                        .frame(width: 36, height: 36)
                        .background(
                            Circle()
                                .fill(Color.red.opacity(0.1))
                        )
                }
                .buttonStyle(PlainButtonStyle())
                
                Button(action: onAccept) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 36, height: 36)
                        .background(
                            Circle()
                                .fill(Color.black)
                                .shadow(color: .black.opacity(0.3), radius: 3, x: 0, y: 2)
                        )
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 4)
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
    }
    
    private func timeAgo(from date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

// MARK: - Sent Request Row

struct SentRequestRow: View {
    let request: FriendRequest
    let onCancel: () -> Void
    @ObservedObject var viewModel: FriendsViewModel
    @State private var toUser: UserModel?
    
    var body: some View {
        HStack(spacing: 16) {
            // Avatar
            ZStack {
                Circle()
                    .fill(Color.white)
                    .frame(width: 50, height: 50)
                    .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
                
                if let imageUrl = toUser?.profileImageURL, !imageUrl.isEmpty {
                    AsyncImage(url: URL(string: imageUrl)) { image in
                        image.resizable()
                            .aspectRatio(contentMode: .fill)
                    } placeholder: {
                        Image(systemName: "person.fill")
                            .font(.system(size: 20))
                            .foregroundColor(.gray.opacity(0.5))
                    }
                    .frame(width: 50, height: 50)
                    .clipShape(Circle())
                } else {
                    Image(systemName: "person.fill")
                        .font(.system(size: 20))
                        .foregroundColor(.gray.opacity(0.5))
                        .frame(width: 50, height: 50)
                }
            }
            
            // Info
            VStack(alignment: .leading, spacing: 4) {
                if let user = toUser {
                    Text(user.name)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                } else {
                    Text("Loading...")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                        .redacted(reason: .placeholder)
                }
                
                Text(timeAgo(from: request.createdAt))
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            // Cancel Button
            Button(action: onCancel) {
                Text("Cancel")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(.red)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.red.opacity(0.1))
                    .cornerRadius(20)
            }
            .buttonStyle(PlainButtonStyle())
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 4)
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
        .task {
            if toUser == nil {
                toUser = await viewModel.getUser(userId: request.toUserId)
            }
        }
    }
    
    private func timeAgo(from date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

// MARK: - Empty State

struct EmptyRequestsView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "person.2.slash")
                .font(.system(size: 64))
                .foregroundColor(.gray)
            
            Text("No Friend Requests")
                .font(.system(size: 18, weight: .bold, design: .rounded))
            
            Text("When people send you friend requests,\nthey'll appear here")
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }
}

#Preview {
    FriendRequestsView()
        .environmentObject(AuthViewModel())
}
