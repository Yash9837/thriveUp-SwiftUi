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
    
    // State properties
    @State private var isMediaMenuOpen = false
    @State private var showChatInfo = false
    @State private var showUserProfile = false
    @State private var displayName: String
    @State private var displayAvatarUrl: String?
    @State private var scrollProxy: ScrollViewProxy?
    @FocusState private var isInputFocused: Bool
    
    // Media State
    @StateObject private var audioRecorder = AudioRecorder()
    @State private var showCamera = false
    @State private var showAudioRecorder = false
    @State private var capturedImage: UIImage?
    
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
        
        // Initialize ViewModel
        _viewModel = StateObject(wrappedValue: ChatViewModel(
            chatId: chatId,
            currentUserId: "temp",
            otherUserId: otherUserId
        ))
    }
    
    var body: some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: 0) {
                // MARK: - Island Style Header
                ZStack(alignment: .top) {
                    // 1. Back Button Island (Top Left)
                    HStack {
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "arrow.left")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundStyle(.primary)
                                .frame(width: 48, height: 48)
                                .background(Color.white)
                                .clipShape(Circle())
                                .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: 5)
                        }
                        
                        Spacer()
                        
                        // 3. Info Button (Top Right)
                        Button {
                            showChatInfo = true
                        } label: {
                            Image(systemName: "info.circle.fill") // Circle i
                                .font(.system(size: 24, weight: .bold)) // Slightly larger for emphasis
                                .foregroundStyle(.primary)
                                .frame(width: 48, height: 48)
                                .background(Color.white)
                                .clipShape(Circle())
                                .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: 5)
                        }
                    }
                    
                    // 2. Profile Island (Center)
                    Button {
                        // Only show profile for direct messages
                        if otherUserName != "Group Chat" && !otherUserId.isEmpty { // weak check for group, better to use type locally if available or assume otherUserId is valid for DM
                             showUserProfile = true
                        }
                    } label: {
                        HStack(spacing: 12) {
                            // Avatar
                            if let avatarUrl = displayAvatarUrl, let url = URL(string: avatarUrl) {
                                CachedAsyncImage(url: url) { image in
                                    image.resizable().aspectRatio(contentMode: .fill)
                                } placeholder: {
                                    Circle().fill(Color.gray.opacity(0.1))
                                }
                                .frame(width: 36, height: 36)
                                .clipShape(Circle())
                            } else {
                                Circle().fill(Color.gray.opacity(0.1))
                                    .frame(width: 36, height: 36)
                                    .overlay(
                                        Text(displayName.prefix(1).uppercased())
                                            .font(.system(size: 16, weight: .bold))
                                            .foregroundStyle(.gray)
                                    )
                            }
                            
                            // Name (First Name Only)
                            Text(displayName.components(separatedBy: " ").first ?? displayName)
                                .font(.system(size: 16, weight: .heavy))
                                .foregroundStyle(.primary)
                        }
                        .padding(.leading, 6)
                        .padding(.trailing, 16)
                        .padding(.vertical, 6)
                        .background(Color.white)
                        .clipShape(Capsule())
                        .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: 5)
                    }
                    .disabled(otherUserName == "Group Chat" || otherUserId.isEmpty) // Disable for groups/invalid
                }
                .padding(.horizontal, 20)
                .padding(.top, 10) // Small top padding
                .zIndex(100) // Ensure it floats above everything
                
                // Messages List
                messagesScrollView
                
                if viewModel.canSendMessage {
                    // iMessage-Style Input Bar Container
                    messageInputBar
                } else {
                    // Restricted Messaging View
                    HStack {
                        Image(systemName: "lock.fill")
                            .foregroundStyle(.secondary)
                        Text("Only the organizer can send messages here")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.secondary)
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
                    .padding()
                }
            }
            // Background Image with Transparency
            .background {
                ZStack {
                    Color.white // Light mode base as requested
                    
                    Image("messagebg") // User requested asset
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .ignoresSafeArea()
                        .opacity(0.2) // 20% opacity
                }
                .ignoresSafeArea()
            }
            // Hide Tab Bar for Full Screen
            .toolbar(.hidden, for: .tabBar)
            
            // Media Drawer Overlay
            if isMediaMenuOpen {
                Color.black.opacity(0.4) // Dark dim
                    .onTapGesture {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            isMediaMenuOpen = false
                        }
                    }
                    .ignoresSafeArea()
                
                // Menu positioned above the + button (Left side, above input bar)
                mediaDrawer
                    .position(x: 145, y: UIScreen.main.bounds.height - 250) // Precise tactile position
                    .transition(.scale(scale: 0.1, anchor: .bottomLeading).combined(with: .opacity).animation(.spring(response: 0.3, dampingFraction: 0.6)))
                    .zIndex(20)
            }
            
            // Audio Recorder Overlay
            if showAudioRecorder {
                Color.black.opacity(0.4)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation { showAudioRecorder = false }
                    }
                    .zIndex(199)
                
                VoiceRecordView(
                    audioRecorder: audioRecorder,
                    onSend: { url in
                        Task {
                            await viewModel.sendAudio(url: url)
                            withAnimation { showAudioRecorder = false }
                        }
                    },
                    onCancel: {
                        audioRecorder.cancelRecording()
                        withAnimation { showAudioRecorder = false }
                    }
                )
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .zIndex(200) // Above everything
            }
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker(selectedImage: $capturedImage)
                .ignoresSafeArea()
        }
        .onChange(of: capturedImage) { image in
            if let image = image, let data = image.jpegData(compressionQuality: 0.7) {
                Task {
                    await viewModel.sendImage(data: data)
                    capturedImage = nil
                }
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            setupViewModel()
            loadOtherUserInfo()
            viewModel.startListening()
            
            // Hide global tab overlay
            AppState.shared.isTabOverlayHidden = true
        }
        .onDisappear {
            viewModel.stopListening()
            // Only show tab overlay if we're going BACK, not forward to ChatInfoView
            // ChatInfoView will handle hiding it and re-showing on its own dismiss
            if !showChatInfo {
                AppState.shared.isTabOverlayHidden = false
            }
        }
        .onChange(of: selectedItem) { newItem in
            handleMediaSelection(newItem)
        }
        .navigationDestination(isPresented: $showChatInfo) {
            ChatInfoView(
                chat: ChatModel(
                    id: chatId,
                    participantIds: [authViewModel.currentUser?.id ?? "", otherUserId].filter{ !$0.isEmpty },
                    participantNames: [], 
                    lastMessage: "",
                    lastMessageTime: Date(),
                    unreadCount: 0,
                    type: "unknown",
                    groupName: otherUserName,
                    groupImageURL: otherUserAvatarUrl
                ),
                currentUserId: authViewModel.currentUser?.id ?? ""
            )
            .navigationBarBackButtonHidden(true)
        }
        .sheet(isPresented: $showUserProfile) {
            BasicUserProfileView(
                userId: otherUserId,
                userName: displayName,
                userImageUrl: displayAvatarUrl
            )
        }
    }
    
    // MARK: - Messages Scroll View
    
    private var messagesScrollView: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 2) { // Tighter spacing for iMessage feel
                    // Load more button
                    if viewModel.messages.count > 20 {
                        Button("Load More") {
                            Task { await viewModel.loadMoreMessages() }
                        }
                        .font(.caption)
                        .padding()
                    }
                    
                    ForEach(viewModel.messages) { message in
                        MessageBubbleView(
                            message: message,
                            isCurrentUser: message.senderId == authViewModel.currentUser?.id,
                            senderAvatarUrl: displayAvatarUrl,
                            canDelete: viewModel.isOrganizer, // Pass permission
                            onDelete: { Task { await viewModel.deleteMessage(message) } }
                        )
                        .id(message.id)
                        .transition(.asymmetric(
                            insertion: .push(from: .bottom).combined(with: .opacity),
                            removal: .scale.combined(with: .opacity)
                        ))
                    }
                    
                    Color.clear.frame(height: 20)
                }
                .padding(.vertical, 20)
                .animation(.spring(response: 0.4, dampingFraction: 0.7), value: viewModel.messages.count)
            }
            .scrollDismissesKeyboard(.interactively)
            .onAppear {
                scrollProxy = proxy
                scrollToBottom()
            }
            .onChange(of: viewModel.messages.count) { _ in scrollToBottom() }
            .onChange(of: isInputFocused) { focused in
                if focused { scrollToBottom() }
            }
        }
    }
    
    // MARK: - iMessage Style Input Bar
    
    private var messageInputBar: some View {
        HStack(alignment: .bottom, spacing: 12) {
            // 1. Plus Button (Circle) - Island Style
            Button {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
                    isMediaMenuOpen.toggle()
                }
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(isMediaMenuOpen ? .white : .primary)
                    .frame(width: 44, height: 44) // Match tactile header size
                    .background(isMediaMenuOpen ? Color.gray : Color.white)
                    .clipShape(Circle())
                    .shadow(color: Color.black.opacity(0.1), radius: 8, x: 0, y: 4) // Island Shadow
                    .rotationEffect(.degrees(isMediaMenuOpen ? 45 : 0))
            }
            .padding(.bottom, 2)
            
            // 2. Text Field (Pill) - Island Style
            HStack {
                TextField("ThriveUp Messages", text: $viewModel.currentMessage, axis: .vertical)
                    .font(.system(size: 17))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12) // Slightly taller for premium feel
                    .focused($isInputFocused)
                    .onChange(of: viewModel.currentMessage) { _ in
                         viewModel.updateTypingIndicator()
                    }
                
                if viewModel.currentMessage.isEmpty {
                   Image(systemName: "mic.fill")
                        .foregroundStyle(.gray)
                        .padding(.trailing, 10)
                }
            }
            .background(Color.white)
            .clipShape(Capsule())
            .shadow(color: Color.black.opacity(0.1), radius: 8, x: 0, y: 4) // Island Shadow
            .frame(minHeight: 44)
            
            // 3. Send Button - Aligned
            if !viewModel.currentMessage.isEmpty {
                Button {
                    Task {
                        let impact = UIImpactFeedbackGenerator(style: .medium)
                        impact.impactOccurred()
                        await viewModel.sendMessage()
                        scrollToBottom()
                    }
                } label: {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 38, height: 38)
                        .background(Color.green)
                        .clipShape(Circle())
                        .shadow(color: Color.green.opacity(0.3), radius: 5, x: 0, y: 3)
                }
                .transition(.scale)
                .padding(.bottom, 3)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .padding(.bottom, 0) // Hug the bottom (safe area handled by parent/overlay)
    }
    
    // MARK: - Media Drawer
    
    private var mediaDrawer: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Photos Option
            PhotosPicker(selection: $selectedItem, matching: .any(of: [.images, .videos])) {
                HStack(spacing: 16) {
                    ZStack {
                        Circle().fill(Color.pink)
                            .frame(width: 44, height: 44)
                        Image(systemName: "photo.fill")
                            .font(.system(size: 20))
                            .foregroundStyle(.white)
                    }
                    Text("Photos")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.primary)
                }
            }
            .buttonStyle(PlainButtonStyle())
            
            // Audio Option
            Button {
                print("🎤 Audio Button Tapped")
                Task {
                    // Close menu first
                    await MainActor.run {
                        withAnimation { isMediaMenuOpen = false }
                    }
                    
                    // Check permissions
                    print("🎤 Checking permissions...")
                    if await audioRecorder.checkPermissions() {
                        print("🎤 Permissions granted, starting recorder...")
                        try? await Task.sleep(nanoseconds: 200_000_000) // Small delay for animation
                        await MainActor.run {
                            withAnimation { showAudioRecorder = true }
                            audioRecorder.startRecording()
                        }
                    } else {
                        print("🎤 Permissions denied or failed")
                    }
                }
            } label: {
                HStack(spacing: 16) {
                    ZStack {
                        Circle().fill(Color.orange)
                            .frame(width: 44, height: 44)
                        Image(systemName: "waveform")
                            .font(.system(size: 20))
                            .foregroundStyle(.white)
                    }
                    Text("Audio")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.primary)
                }
            }
            .buttonStyle(PlainButtonStyle()) // Ensure tap target is good
            
            // Camera Option
            Button {
                print("📸 Camera Button Tapped")
                Task {
                    await MainActor.run {
                        withAnimation { isMediaMenuOpen = false }
                        
                        if UIImagePickerController.isSourceTypeAvailable(.camera) {
                            showCamera = true
                        } else {
                            print("⚠️ Camera not available")
                            // Optional: Show alert or fallback
                        }
                    }
                }
            } label: {
                HStack(spacing: 16) {
                    ZStack {
                        Circle().fill(Color.gray)
                            .frame(width: 44, height: 44)
                        Image(systemName: "camera.fill")
                            .font(.system(size: 20))
                            .foregroundStyle(.white)
                    }
                    Text("Camera")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.primary)
                }
            }
            .buttonStyle(PlainButtonStyle()) // Ensure tap target is good
        }
        .padding(24)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(Color(uiColor: .systemBackground))
                .shadow(color: .black.opacity(0.15), radius: 20, x: 0, y: 10)
        )
        .frame(width: 250) // Fixed width drawer
    }

    // MARK: - Helper Methods
    
    private func handleMediaSelection(_ item: PhotosPickerItem?) {
        guard let item = item else { return }
        
        Task {
            // Close menu
            await MainActor.run { 
                withAnimation { isMediaMenuOpen = false }
            }
            
            // Determines type
            if let data = try? await item.loadTransferable(type: Data.self) {
                 // Check if video or image? 
                 // Simple check: mapped to image for now, rigorous check needs content type
                 // For now assuming image if picking from photos
                 await viewModel.sendImage(data: data)
                 scrollToBottom()
                 selectedItem = nil
            }
        }
    }
    
    private func setupViewModel() {
        if let currentUserId = authViewModel.currentUser?.id, !currentUserId.isEmpty {
            viewModel.currentUserId = currentUserId
        }
    }
    
    private func loadOtherUserInfo() {
        // If we have both name and avatar, we can skip fetching
        if otherUserName != "Unknown" && !otherUserName.isEmpty && otherUserName != "Loading..." && displayAvatarUrl != nil { return }
        
        if otherUserId.isEmpty { return } // Guard for group chats
        
        Task {
            if let doc = try? await Firestore.firestore().collection("users").document(otherUserId).getDocument(),
               let data = doc.data() {
                await MainActor.run {
                    displayName = data["name"] as? String ?? "Unknown User"
                    displayAvatarUrl = data["profileImageURL"] as? String
                }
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
                                CachedAsyncImage(url: url) { image in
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
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .overlay(alignment: .topTrailing) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundStyle(.white)
                    .frame(width: 30, height: 30)
                    .background(Color.red)
                    .clipShape(Circle())
                    .shadow(color: Color.black.opacity(0.2), radius: 5, x: 0, y: 2)
            }
            .padding(20)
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
