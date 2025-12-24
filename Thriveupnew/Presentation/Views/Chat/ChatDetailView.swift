//
//  ChatDetailView.swift
//  ThriveUp
//
//  Created on 12/22/25.
//

import SwiftUI
import FirebaseFirestore
import PhotosUI

struct ChatDetailView: View {
    @StateObject private var viewModel: ChatViewModel
    @EnvironmentObject var authViewModel: AuthViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var scrollProxy: ScrollViewProxy?
    @FocusState private var isInputFocused: Bool
    @State private var displayName: String
    @State private var displayAvatarUrl: String?
    @State private var showProfile = false
    
    // Media Picker
    @State private var selectedItem: PhotosPickerItem?
    
    let chatId: String
    let otherUserId: String
    let otherUserName: String
    let otherUserAvatarUrl: String?
    
    init(chatId: String, otherUserId: String, otherUserName: String, otherUserAvatarUrl: String? = nil) {
        self.chatId = chatId
        self.otherUserId = otherUserId
        self.otherUserName = otherUserName
        self.otherUserAvatarUrl = otherUserAvatarUrl
        
        // Initialize display values
        _displayName = State(initialValue: otherUserName)
        _displayAvatarUrl = State(initialValue: otherUserAvatarUrl)
        
        // Initialize ViewModel with placeholder - will update in onAppear
        _viewModel = StateObject(wrappedValue: ChatViewModel(
            chatId: chatId,
            currentUserId: "temp", // Placeholder, updated in setupViewModel
            otherUserId: otherUserId
        ))
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // MARK: - Custom Navigation Bar
            HStack(spacing: 16) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "arrow.left")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(.black)
                }
                
                Button {
                    showProfile = true
                } label: {
                    HStack(spacing: 12) {
                        // Avatar
                        if let avatarUrl = displayAvatarUrl, let url = URL(string: avatarUrl) {
                            AsyncImage(url: url) { image in
                                image.resizable()
                                    .aspectRatio(contentMode: .fill)
                            } placeholder: {
                                Circle().fill(Color.gray.opacity(0.3))
                                    .overlay(Image(systemName: "person.fill").foregroundStyle(.white))
                            }
                            .frame(width: 36, height: 36)
                            .clipShape(Circle())
                        } else {
                            Image(systemName: "person.circle.fill")
                                    .resizable()
                                    .frame(width: 36, height: 36)
                                    .foregroundStyle(.gray.opacity(0.5))
                        }
                        
                        // Name
                        Text(displayName)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.black)
                    }
                }
                
                Spacer()
                
                // Menu (Optional, kept for functionality but minimal)
                Menu {
                    Button {
                        showProfile = true
                    } label: {
                        Label("View Profile", systemImage: "person.circle")
                    }
                    Button(role: .destructive) {
                        // Delete
                    } label: {
                        Label("Delete Chat", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 20)) // Vertical ellipsis often looks cleaner
                        .foregroundStyle(.black)
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 12)
            .background(Color.white) // Forced white background for "Black" text to work in all modes if strict theme
            .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 5)
            .zIndex(1)
            
            // Messages List
            messagesScrollView
            
            // Input Bar
            messageInputBar
        }
        .navigationBarHidden(true) // Hide default nav bar
        .onAppear {
            setupViewModel()
            loadOtherUserInfo()
            viewModel.startListening()
        }
        .onDisappear {
            viewModel.stopListening()
        }
        .alert("Error", isPresented: $viewModel.showError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(viewModel.errorMessage ?? "An error occurred")
        }
        .sheet(isPresented: $showProfile) {
            NavigationStack {
                BasicUserProfileView(
                    userId: otherUserId,
                    userName: displayName,
                    userImageUrl: displayAvatarUrl
                )
            }
        }
    }
    
    // MARK: - Messages Scroll View
    
    private var messagesScrollView: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 2) { // Tighter spacing for IG style
                    // Load more button
                    if viewModel.messages.count > 20 {
                        Button {
                            Task {
                                await viewModel.loadMoreMessages()
                            }
                        } label: {
                            if viewModel.isLoading {
                                ProgressView()
                            } else {
                                Text("Load More")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding()
                    }
                    
                    // Messages
                    ForEach(viewModel.messages) { message in
                        MessageBubbleView(
                            message: message,
                            isCurrentUser: message.senderId == authViewModel.currentUser?.id,
                            senderAvatarUrl: displayAvatarUrl, // Pass the other user's avatar
                            onDelete: {
                                Task {
                                    await viewModel.deleteMessage(message)
                                }
                            }
                        )
                        .id(message.id)
                    }
                    
                    // Typing indicator
                    if viewModel.otherUserTyping {
                        HStack(spacing: 8) {
                            if let avatarUrl = displayAvatarUrl, let url = URL(string: avatarUrl) {
                                AsyncImage(url: url) { image in
                                     image.resizable().aspectRatio(contentMode: .fill)
                                } placeholder: { Circle().fill(Color.gray) }
                                .frame(width: 28, height: 28).clipShape(Circle())
                            }
                            TypingIndicatorBubble(userName: "") // Simplified
                                .id("typing")
                        }
                        .padding(.horizontal, 12)
                    }
                }
                .padding(.top, 16) // Content padding
                .padding(.bottom, 16)
            }
            .scrollDismissesKeyboard(.interactively) // Nice touch
            .onAppear {
                scrollProxy = proxy
                scrollToBottom()
            }
            .onChange(of: viewModel.messages.count) { _ in
                scrollToBottom()
            }
        }
    }
    
    // MARK: - Message Input Bar
    
    private var messageInputBar: some View {
        VStack(spacing: 0) {
            HStack(alignment: .bottom, spacing: 10) {
                // Camera Button
                Button {
                    // Camera action
                } label: {
                    Image(systemName: "camera.fill")
                        .font(.system(size: 22))
                        .foregroundColor(.blue)
                        .frame(width: 32, height: 32)
                }
                .padding(.bottom, 6)
                
                // Text input pill
                HStack(spacing: 8) {
                    TextField("Message...", text: $viewModel.currentMessage, axis: .vertical)
                        .font(.system(size: 16))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8) // Much tighter padding
                        .frame(minHeight: 36)
                        .focused($isInputFocused)
                        .onChange(of: viewModel.currentMessage) { _ in
                            viewModel.updateTypingIndicator()
                        }
                    
                    if !viewModel.currentMessage.isEmpty {
                        Button {
                            Task {
                                await viewModel.sendMessage()
                                scrollToBottom()
                            }
                        } label: {
                            Text("Send")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(.blue)
                        }
                        .padding(.trailing, 12)
                        .padding(.bottom, 8)
                    }
                }
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 20))
                
                if viewModel.currentMessage.isEmpty {
                    // Mic
                    Button {} label: {
                        Image(systemName: "mic.fill")
                            .font(.system(size: 20))
                            .foregroundColor(.primary)
                    }
                    .frame(width: 32, height: 32)
                    .padding(.bottom, 6)
                    
                    // Gallery
                    PhotosPicker(selection: $selectedItem, matching: .any(of: [.images, .videos])) {
                        Image(systemName: "photo")
                            .font(.system(size: 22))
                            .foregroundColor(.primary)
                            .frame(width: 32, height: 32)
                    }
                    .padding(.bottom, 6)
                    .onChange(of: selectedItem) { newItem in
                        Task {
                            if let newItem = newItem {
                                if let data = try? await newItem.loadTransferable(type: Data.self) {
                                    // Check if it's a video or image based on content type or try both
                                    // Simplified: Try image first, validation needed in real app
                                    // In a robust app, check UTType
                                    await viewModel.sendImage(data: data)
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(Color(uiColor: .systemBackground))
        }
    }
    
    // MARK: - Helper Methods
    
    private var canSendMessage: Bool {
        !viewModel.currentMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    private func setupViewModel() {
        // Update viewModel with current user ID from auth
        if let currentUserId = authViewModel.currentUser?.id, !currentUserId.isEmpty {
            viewModel.currentUserId = currentUserId
            print("✅ ChatDetailView: Set currentUserId to \(currentUserId)")
        } else {
            print("⚠️ ChatDetailView: No currentUserId available")
        }
    }
    
    private func loadOtherUserInfo() {
        // If we already have valid info, no need to fetch
        if otherUserName != "Unknown" && !otherUserName.isEmpty && otherUserName != "Loading..." {
            print("ℹ️ Already have user info: \(otherUserName)")
            return
        }
        
        print("🔍 Fetching user info for: \(otherUserId)")
        
        Task {
            do {
                let db = Firestore.firestore()
                let userDoc = try await db.collection("users").document(otherUserId).getDocument()
                
                if let data = userDoc.data() {
                    await MainActor.run {
                        displayName = data["name"] as? String ?? "Unknown User"
                        displayAvatarUrl = data["profileImageURL"] as? String
                        print("✅ Loaded user info - Name: \(displayName), Avatar: \(displayAvatarUrl ?? "none")")
                    }
                } else {
                    print("⚠️ No user data found for: \(otherUserId)")
                }
            } catch {
                print("❌ Error fetching user info: \(error)")
            }
        }
    }
    
    private func scrollToBottom() {
        guard let lastMessage = viewModel.messages.last else { return }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            withAnimation {
                scrollProxy?.scrollTo(lastMessage.id, anchor: .bottom)
            }
        }
    }
}

// MARK: - Basic User Profile View

struct BasicUserProfileView: View {
    let userId: String
    let userName: String
    let userImageUrl: String?
    
    @Environment(\.dismiss) private var dismiss
    @State private var userDetails: UserModel?
    @State private var isLoading = true
    @State private var animateEntry = false
    
    var body: some View {
        ZStack {
            Color(uiColor: .systemGroupedBackground)
                .ignoresSafeArea()
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    
                    // MARK: - Header with Title
                    HStack(alignment: .bottom) {
                        Text(userName)
                            .font(.system(size: 42, weight: .black))
                            .foregroundStyle(Color.primary)
                            .lineLimit(2)
                        
                        Spacer()
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    .offset(y: animateEntry ? 0 : -20)
                    .opacity(animateEntry ? 1 : 0)
                    
                    // MARK: - Profile Image Card
                    ZStack(alignment: .bottomLeading) {
                        Color.white
                        
                        GeometryReader { geo in
                            if let imageUrl = userImageUrl, let url = URL(string: imageUrl) {
                                AsyncImage(url: url) { image in
                                    image.resizable()
                                        .aspectRatio(contentMode: .fill)
                                        .frame(width: geo.size.width, height: geo.size.height)
                                        .clipped()
                                } placeholder: {
                                    Color.gray.opacity(0.1)
                                        .overlay(
                                            ProgressView()
                                        )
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
                        
                        // Overlay with Bio
                        LinearGradient(colors: [.black.opacity(0.7), .clear], startPoint: .bottom, endPoint: .top)
                            .frame(height: 100)
                        
                        if let bio = userDetails?.bio, !bio.isEmpty {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(bio)
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundStyle(.white)
                                    .lineLimit(3)
                            }
                            .padding(20)
                        }
                    }
                    .frame(height: 280)
                    .clipShape(RoundedRectangle(cornerRadius: 32))
                    .shadow(color: Color.black.opacity(0.05), radius: 15, x: 0, y: 8)
                    .padding(.horizontal, 20)
                    .offset(y: animateEntry ? 0 : 30)
                    .opacity(animateEntry ? 1 : 0)
                    
                    if let user = userDetails {
                        // MARK: - College Info
                        if let college = user.college, !college.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    Text("COLLEGE")
                                        .font(.system(size: 12, weight: .heavy))
                                        .tracking(1)
                                        .foregroundStyle(.blue)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Color.blue.opacity(0.1))
                                        .clipShape(RoundedRectangle(cornerRadius: 6))
                                    Spacer()
                                }
                                
                                HStack(spacing: 16) {
                                    RoundedRectangle(cornerRadius: 16)
                                        .fill(Color.blue.opacity(0.1))
                                        .frame(width: 60, height: 60)
                                        .overlay(
                                            Image(systemName: "building.2.fill")
                                                .font(.system(size: 24))
                                                .foregroundColor(.blue)
                                        )
                                    
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(college)
                                            .font(.system(size: 18, weight: .bold))
                                            .foregroundStyle(.primary)
                                        
                                        if let course = user.course, !course.isEmpty {
                                            Text(course)
                                                .font(.system(size: 14))
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    
                                    Spacer()
                                }
                            }
                            .padding(20)
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 32))
                            .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 5)
                            .padding(.horizontal, 20)
                            .offset(y: animateEntry ? 0 : 40)
                            .opacity(animateEntry ? 1 : 0)
                        }
                        
                        // MARK: - Interests & Tech Stack
                        VStack(spacing: 16) {
                            if !user.interests.isEmpty {
                                BentoFlowCardCompact(title: "INTERESTS", items: user.interests, color: .pink)
                            }
                            
                            if !user.techStack.isEmpty {
                                BentoFlowCardCompact(title: "TECH STACK", items: user.techStack, color: .blue)
                            }
                        }
                        .padding(.horizontal, 20)
                        .offset(y: animateEntry ? 0 : 40)
                        .opacity(animateEntry ? 1 : 0)
                        
                        // MARK: - Social Links
                        if (user.githubUrl != nil && !(user.githubUrl?.isEmpty ?? true)) ||
                           (user.linkedinUrl != nil && !(user.linkedinUrl?.isEmpty ?? true)) {
                            VStack(spacing: 12) {
                                if let github = user.githubUrl, !github.isEmpty, let url = URL(string: github) {
                                    Link(destination: url) {
                                        HStack {
                                            Image(systemName: "link.circle.fill")
                                                .font(.system(size: 20))
                                                .foregroundStyle(.blue)
                                            
                                            Text("GitHub Profile")
                                                .font(.system(size: 16, weight: .semibold))
                                                .foregroundStyle(.primary)
                                            
                                            Spacer()
                                            
                                            Image(systemName: "arrow.up.right")
                                                .font(.system(size: 14, weight: .bold))
                                                .foregroundStyle(.secondary)
                                        }
                                        .padding(20)
                                        .background(Color.white)
                                        .clipShape(RoundedRectangle(cornerRadius: 24))
                                        .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 5)
                                    }
                                }
                                
                                if let linkedin = user.linkedinUrl, !linkedin.isEmpty, let url = URL(string: linkedin) {
                                    Link(destination: url) {
                                        HStack {
                                            Image(systemName: "link.circle.fill")
                                                .font(.system(size: 20))
                                                .foregroundStyle(.blue)
                                            
                                            Text("LinkedIn Profile")
                                                .font(.system(size: 16, weight: .semibold))
                                                .foregroundStyle(.primary)
                                            
                                            Spacer()
                                            
                                            Image(systemName: "arrow.up.right")
                                                .font(.system(size: 14, weight: .bold))
                                                .foregroundStyle(.secondary)
                                        }
                                        .padding(20)
                                        .background(Color.white)
                                        .clipShape(RoundedRectangle(cornerRadius: 24))
                                        .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 5)
                                    }
                                }
                            }
                            .padding(.horizontal, 20)
                            .offset(y: animateEntry ? 0 : 50)
                            .opacity(animateEntry ? 1 : 0)
                        }
                    } else if isLoading {
                        ProgressView("Loading profile...")
                            .padding(.top, 40)
                    }
                    
                    // Bottom Padding
                    Color.clear.frame(height: 40)
                }
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Done") {
                    dismiss()
                }
                .font(.system(size: 16, weight: .semibold))
            }
        }
        .task {
            await loadUserDetails()
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                animateEntry = true
            }
        }
    }
    
    private func loadUserDetails() async {
        do {
            let db = Firestore.firestore()
            let doc = try await db.collection("users").document(userId).getDocument()
            
            if let data = doc.data() {
                await MainActor.run {
                    userDetails = UserModel.fromFirestore(doc)
                    isLoading = false
                }
            }
        } catch {
            print("Error loading user details: \(error)")
            isLoading = false
        }
    }
}

// MARK: - Bento Flow Card Compact

struct BentoFlowCardCompact: View {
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
            
            FlowLayout(spacing: 8) {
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

// MARK: - Info Card (Removed since replaced by inline design)

// MARK: - Preview

#Preview {
    NavigationView {
        ChatDetailView(
            chatId: "chat1",
            otherUserId: "user2",
            otherUserName: "John Doe"
        )
        .environmentObject(AuthViewModel())
    }
}
