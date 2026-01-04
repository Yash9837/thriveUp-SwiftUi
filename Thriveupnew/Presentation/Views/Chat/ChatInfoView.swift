//
//  ChatInfoView.swift
//  ThriveUp
//
//  Created on 12/22/25.
//

import SwiftUI
import PhotosUI
import FirebaseFirestore
import Combine

struct ChatInfoView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel: ChatInfoViewModel
    
    // UI Interaction States
    @State private var scrollOffset: CGFloat = 0
    
    // Feature States
    @State private var showImagePicker = false
    @State private var selectedItem: PhotosPickerItem?
    @State private var showDeleteConfirmation = false
    @State private var isEditing = false
    @State private var editedName = ""
    
    // Navigation / Sheets
    @State private var showSearchAlert = false
    @State private var showAddMemberSheet = false
    @State private var showMediaGallery = false
    @State private var selectedMediaItem: SharedMediaItem?
    
    init(chat: ChatModel, currentUserId: String) {
        _viewModel = StateObject(wrappedValue: ChatInfoViewModel(chat: chat, currentUserId: currentUserId))
    }
    
    var body: some View {
        ZStack(alignment: .top) {
            Color(uiColor: .systemGroupedBackground).ignoresSafeArea()
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    headerSection
                    contentBody
                }
            }
            .ignoresSafeArea()
            
            customNavigationBar
        }
        .photosPicker(isPresented: $showImagePicker, selection: $selectedItem, matching: .images)
        .onChange(of: selectedItem) { newItem in
            Task {
                if let data = try? await newItem?.loadTransferable(type: Data.self) {
                    viewModel.updateGroupPhoto(data)
                }
            }
        }
        .alert("Search", isPresented: $showSearchAlert) { Button("OK", role: .cancel) { } } message: { Text("Not implemented") }
        .alert("Coming Soon", isPresented: $showAddMemberSheet) { Button("OK", role: .cancel) { } }
        .alert("Leave Group?", isPresented: $showDeleteConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Leave", role: .destructive) { }
        }
        .sheet(isPresented: $showMediaGallery) { SharedMediaGalleryView(media: viewModel.sharedMedia) }
        .sheet(item: $selectedMediaItem) { item in MediaDetailView(item: item) }
        .onAppear {
            AppState.shared.isTabOverlayHidden = true
        }
        .onDisappear {
            // Restore tab overlay when leaving this view
            AppState.shared.isTabOverlayHidden = false 
        }
    }
    
    // MARK: - Sections
    
    private var headerSection: some View {
        GeometryReader { geo in
            let minY = geo.frame(in: .global).minY
            let height = 400 + (minY > 0 ? minY : 0) // Stretch logic
            
            ZStack(alignment: .bottom) {
                // Image Layer (tappable for groups)
                if viewModel.isGroup && viewModel.isOrganizer {
                    PhotosPicker(selection: $selectedItem, matching: .images) {
                        headerImageView(height: height)
                    }
                    .buttonStyle(PlainButtonStyle())
                } else {
                    headerImageView(height: height)
                }
                
                // Text Gradient
                LinearGradient(
                    colors: [.black.opacity(0.6), .clear],
                    startPoint: .bottom,
                    endPoint: .top
                )
                .frame(height: 200)
                
                // Name & Info
                headerInfoOverlay(minY: minY)
                
                // Floating Edit Button for Groups
                if viewModel.isGroup && viewModel.isOrganizer {
                    VStack {
                        Spacer()
                        HStack {
                            Spacer()
                            PhotosPicker(selection: $selectedItem, matching: .images) {
                                ZStack {
                                    Circle()
                                        .fill(Color.thriveOrange)
                                        .frame(width: 48, height: 48)
                                        .shadow(color: Color.thriveOrange.opacity(0.4), radius: 8, x: 0, y: 4)
                                    Image(systemName: "pencil")
                                        .font(.system(size: 18, weight: .bold))
                                        .foregroundStyle(.white)
                                }
                            }
                            .buttonStyle(ScaleButtonStyle())
                        }
                        .padding(.trailing, 20)
                        .padding(.bottom, 80) // Above the name overlay
                    }
                }
            }
            .frame(width: geo.size.width, height: height)
            .offset(y: minY > 0 ? -minY : 0) // Fix top
        }
        .frame(height: 400)
    }
    
    private func headerInfoOverlay(minY: CGFloat) -> some View {
        VStack(spacing: 8) {
            if isEditing {
                TextField("Group Name", text: $editedName)
                    .font(.system(size: 32, weight: .black))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white)
                    .tint(.white)
                    .submitLabel(.done)
                    .onSubmit {
                        viewModel.updateGroupName(editedName)
                        isEditing = false
                    }
            } else {
                Text(viewModel.displayName)
                    .font(.system(size: 36, weight: .black))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .shadow(color: .black.opacity(0.3), radius: 4, x: 0, y: 2)
                    .onTapGesture {
                        if viewModel.isGroup && viewModel.isOrganizer {
                            editedName = viewModel.displayName
                            isEditing = true
                        }
                    }
            }
            
            HStack(spacing: 6) {
                if viewModel.isGroup {
                    Image(systemName: "person.2.fill")
                        .font(.footnote.weight(.bold))
                    Text("\(viewModel.participants.count) members")
                        .font(.system(size: 16, weight: .bold))
                } else {
                    Text("Direct Message")
                        .font(.system(size: 14, weight: .bold))
                }
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(.ultraThinMaterial)
            .clipShape(Capsule())
            .overlay(
                Capsule()
                    .stroke(Color.white.opacity(0.2), lineWidth: 1)
            )
        }
        .padding(.bottom, 50)
        .padding(.horizontal, 20)
        .offset(y: minY > 0 ? -minY/2 : 0)
    }
    
    private var contentBody: some View {
        VStack(spacing: 32) {
            // Spacer to replace overlap
            Color.clear.frame(height: 20)
            
            actionsRow
            
            // Section 1.5: Admin Settings
            if viewModel.isOrganizer {
                adminSettingsSection
            }
            
            // Section 1: Shared Media (More prominent)
            sharedMediaSection
            
            // Section 2: Participants
            if viewModel.isGroup {
                participantsSection
            }
            
            // Section 3: Danger Zone
            dangerZone
        }
        .background(Color(uiColor: .systemGroupedBackground))
    }

    private var actionsRow: some View {
        HStack(spacing: 16) {
            actionButton(
                icon: viewModel.isMuted ? "bell.slash.fill" : "bell.fill",
                label: viewModel.isMuted ? "Unmute" : "Mute",
                isActive: viewModel.isMuted
            ) { viewModel.toggleMute() }
            
            actionButton(icon: "magnifyingglass", label: "Search") {
                showSearchAlert = true
            }
            
            if viewModel.isGroup {
                actionButton(icon: "person.badge.plus.fill", label: "Add") {
                    showAddMemberSheet = true
                }
            }
        }
        .padding(.horizontal, 20)
    }
    
    private var adminSettingsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionHeader(title: "Group Settings") { }
            
            Toggle(isOn: Binding(
                get: { viewModel.chat.onlyOrganizerMessaging },
                set: { _ in viewModel.toggleOrganizerMessagingOnly() }
            )) {
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.purple.opacity(0.1))
                            .frame(width: 40, height: 40)
                        Image(systemName: "megaphone.fill")
                            .foregroundStyle(.purple)
                    }
                    Text("Only Organizer Messaging")
                        .font(.system(size: 16, weight: .semibold))
                    Spacer()
                }
            }
            .padding(16)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .padding(.horizontal, 20)
        }
    }

    private var sharedMediaSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionHeader(title: "Shared Media", actionTitle: "See All") {
                showMediaGallery = true
            }
            
            if viewModel.sharedMedia.isEmpty {
                emptyState(icon: "photo.on.rectangle", text: "No media shared yet")
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 16) { // Bigger spacing
                        ForEach(Array(viewModel.sharedMedia.prefix(10))) { item in
                            SharedMediaThumbnail(item: item)
                                .onTapGesture {
                                    selectedMediaItem = item
                                }
                        }
                    }
                    .padding(.horizontal, 20)
                }
            }
        }
    }
    
    // Bento-style Participant Rows
    private var participantsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionHeader(title: "Participants", actionTitle: "\(viewModel.participants.count)") { }
            
            VStack(spacing: 12) { // Tighter spacing for card feel
                ForEach(viewModel.participants) { participant in
                    participantRow(participant)
                }
            }
            .padding(.horizontal, 20)
        }
    }
    
    private func participantRow(_ participant: ChatInfoViewModel.Participant) -> some View {
        HStack(spacing: 16) {
            // Avatar
            if let imageUrl = participant.imageUrl, let url = URL(string: imageUrl) {
                CachedAsyncImage(url: url) { img in
                    img.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    Color.gray.opacity(0.1)
                }
                .frame(width: 52, height: 52)
                .clipShape(Circle())
            } else {
                Circle()
                    .fill(Color.thriveOrange.opacity(0.1)) // Brand color background
                    .frame(width: 52, height: 52)
                    .overlay(
                        Text(participant.name.prefix(1).uppercased())
                            .font(.system(size: 20, weight: .heavy))
                            .foregroundStyle(Color.thriveOrange)
                    )
            }
            
            Text(participant.name)
                .font(.system(size: 17, weight: .bold)) // Bolder text
                .foregroundStyle(.primary)
            
            Spacer()
        }
        .padding(12)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: Color.black.opacity(0.03), radius: 5, x: 0, y: 2) // Subtle lift
    }
    
    private var dangerZone: some View {
        VStack(spacing: 12) {
            Button {
                if viewModel.isGroup {
                    showDeleteConfirmation = true
                }
            } label: {
                Text(viewModel.isGroup ? "Leave Group" : "Block User")
                    .font(.system(size: 17, weight: .heavy))
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(Color.red.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .stroke(Color.red.opacity(0.2), lineWidth: 1)
                    )
            }
            .buttonStyle(ScaleButtonStyle())
        }
        .padding(20)
        .padding(.bottom, 40)
    }

    private var customNavigationBar: some View {
        VStack {
            HStack {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 20, weight: .bold)) // Bold icon
                        .foregroundStyle(.white)
                        .padding(12)
                        .background(.ultraThinMaterial) // Apple-like blur
                        .clipShape(Circle())
                        .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
                }
                .buttonStyle(ScaleButtonStyle())
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 50)
            Spacer()
        }
    }
    
    // MARK: - Subviews Headers
    
    @ViewBuilder
    func headerImageView(height: CGFloat) -> some View {
        if let imageUrl = viewModel.displayImageUrl, let url = URL(string: imageUrl) {
            CachedAsyncImage(url: url) { image in
                image.resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: UIScreen.main.bounds.width, height: height)
                    .clipped()
            } placeholder: {
                Rectangle().fill(Color.gray.opacity(0.3))
            }
        } else if let localImage = viewModel.chatImage {
            // Show locally selected image before upload completes
            Image(uiImage: localImage)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: UIScreen.main.bounds.width, height: height)
                .clipped()
        } else {
            ZStack {
                Rectangle().fill(Color(uiColor: .systemGray6))
                Image(systemName: viewModel.isGroup ? "person.3.fill" : "person.fill")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 120)
                    .foregroundStyle(Color.thriveOrange.opacity(0.3))
            }
            .frame(height: height)
        }
    }

    func actionButton(icon: String, label: String, isActive: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(isActive ? Color.thriveOrange : Color.white)
                        .frame(height: 70)
                        .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 5)
                        .overlay(
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .stroke(isActive ? Color.white.opacity(0.2) : Color.black.opacity(0.05), lineWidth: 1)
                        )
                    
                    Image(systemName: icon)
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(isActive ? .white : .primary)
                }
                Text(label)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.secondary)
            }
        }
        .buttonStyle(ScaleButtonStyle())
        .frame(maxWidth: .infinity)
    }
    
    func sectionHeader(title: String, actionTitle: String? = nil, action: @escaping () -> Void) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 20, weight: .heavy)) // Heavier font
                .foregroundStyle(.primary)
            Spacer()
            if let actionTitle = actionTitle {
                Button(actionTitle) { action() }
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color.thriveOrange) // Brand color
            }
        }
        .padding(.horizontal, 20)
    }
    
    func emptyState(icon: String, text: String) -> some View {
        HStack {
            Spacer()
            VStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 40))
                    .foregroundStyle(Color.gray.opacity(0.3))
                Text(text)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.vertical, 30)
        .background(Color.white.opacity(0.5)) // Subtle container
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .padding(.horizontal, 20)
    }
}

// ... (SharedMediaThumbnail) ...
struct SharedMediaThumbnail: View {
    let item: SharedMediaItem
    
    var body: some View {
        ZStack {
            if item.type == .audio {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color.purple.opacity(0.1))
                Image(systemName: "music.note")
                    .font(.largeTitle)
                    .foregroundStyle(.purple)
            } else if let url = URL(string: item.url) {
                CachedAsyncImage(url: url) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Color.gray.opacity(0.1))
                }
            }
        }
        .frame(width: 120, height: 120)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)
    }
}



// MARK: - ViewModel

class ChatInfoViewModel: ObservableObject {
    @Published var chat: ChatModel
    @Published var participants: [Participant] = []
    @Published var sharedMedia: [SharedMediaItem] = []
    @Published var chatImage: UIImage?
    @Published var isMuted: Bool = false
    
    let currentUserId: String
    private let db = Firestore.firestore()
    
    struct Participant: Identifiable {
        let id: String
        let name: String
        let imageUrl: String?
    }
    
    init(chat: ChatModel, currentUserId: String) {
        self.chat = chat
        self.currentUserId = currentUserId
        fetchChatDetails()
    }
    
    var isGroup: Bool { chat.type == "group" }
    
    var isOrganizer: Bool {
        guard isGroup else { return false }
        return chat.creatorId == currentUserId
    }
    
    var displayName: String {
        if isGroup { return chat.groupName ?? "Group" }
        return chat.otherParticipantName(currentUserId: currentUserId)
    }
    
    var displayImageUrl: String? {
        if isGroup { return chat.groupImageURL }
        return participants.first(where: { $0.id != currentUserId })?.imageUrl
    }
    
    func updateGroupName(_ name: String) {
        guard !name.isEmpty else { return }
        Task {
            try? await db.collection("chats").document(chat.id).updateData(["groupName": name])
            await MainActor.run { self.chat.groupName = name }
        }
    }
    
    func updateGroupPhoto(_ data: Data) {
        // Show local preview immediately
        self.chatImage = UIImage(data: data)
        
        // Upload to Firebase Storage and update Firestore
        Task {
            do {
                let storageRepo = StorageRepository()
                let imageUrl = try await storageRepo.uploadImage(data: data, folder: "group_images")
                
                // Update Firestore with new image URL
                try await db.collection("chats").document(chat.id).updateData(["groupImageURL": imageUrl])
                
                await MainActor.run {
                    self.chat.groupImageURL = imageUrl
                    print("✅ Group photo updated successfully")
                }
            } catch {
                print("❌ Failed to update group photo: \(error)")
                // Revert local preview on failure
                await MainActor.run { self.chatImage = nil }
            }
        }
    }
    
    func toggleMute() {
        isMuted.toggle()
    }
    
    func toggleOrganizerMessagingOnly() {
        guard isOrganizer else { return }
        let newValue = !chat.onlyOrganizerMessaging
        Task {
            try? await db.collection("chats").document(chat.id).updateData(["onlyOrganizerMessaging": newValue])
            await MainActor.run { self.chat.onlyOrganizerMessaging = newValue }
        }
    }
    
    private func fetchChatDetails() {
        Task {
            do {
                let doc = try await db.collection("chats").document(chat.id).getDocument()
                if let updatedChat = try? ChatModel.fromFirestore(doc) {
                    await MainActor.run { self.chat = updatedChat }
                }
                
                var loaded: [Participant] = []
                for uid in chat.participantIds {
                    if let userDoc = try? await db.collection("users").document(uid).getDocument(),
                       let data = userDoc.data() {
                        loaded.append(Participant(
                            id: uid,
                            name: data["name"] as? String ?? "User",
                            imageUrl: data["profileImageURL"] as? String
                        ))
                    }
                }
                
                // Fetch Media
                let snapshot = try? await db.collection("chats").document(chat.id)
                    .collection("messages")
                    .order(by: "timestamp", descending: true)
                    .limit(to: 50)
                    .getDocuments()
                
                let mediaItems = snapshot?.documents.compactMap { doc -> SharedMediaItem? in
                    let data = doc.data()
                    let url = (data["mediaUrl"] as? String) ?? (data["mediaURL"] as? String)
                    guard let mediaUrl = url, !mediaUrl.isEmpty else { return nil }
                    var msgType: MessageType = .image
                    if let typeStr = data["type"] as? String, let type = MessageType(rawValue: typeStr) {
                        msgType = type
                    }
                    return SharedMediaItem(id: doc.documentID, url: mediaUrl, type: msgType)
                } ?? []
                
                await MainActor.run {
                    self.participants = loaded
                    self.sharedMedia = mediaItems
                }
            } catch {
                print("Error: \(error)")
            }
        }
    }
}

// Structs for Media views
struct SharedMediaItem: Identifiable, Hashable {
    let id: String
    let url: String
    let type: MessageType
}

struct SharedMediaGalleryView: View {
    @Environment(\.dismiss) var dismiss
    let media: [SharedMediaItem]
    let columns = [GridItem(.adaptive(minimum: 100), spacing: 2)]
    
    var body: some View {
        NavigationView {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 2) {
                    ForEach(media) { item in
                        NavigationLink(destination: MediaDetailView(item: item)) {
                            SharedMediaThumbnail(item: item)
                                .frame(height: 120) // Gallery specific
                        }
                    }
                }
            }
            .navigationTitle("Shared Media")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}

struct MediaDetailView: View {
    @Environment(\.dismiss) var dismiss
    let item: SharedMediaItem
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if item.type == .audio {
                Image(systemName: "music.note").font(.system(size: 80)).foregroundStyle(.white)
            } else if let url = URL(string: item.url) {
                CachedAsyncImage(url: url) { $0.resizable().aspectRatio(contentMode: .fit) } placeholder: { ProgressView() }
            }
        }
        .overlay(alignment: .topTrailing) {
            Button { dismiss() } label: { Image(systemName: "xmark.circle.fill").font(.title).foregroundStyle(.white).padding() }
        }
    }
}
