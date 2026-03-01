//
//  ChatViewModel.swift
//  ThriveUp
//
//  Created on 12/22/25.
//

import SwiftUI
import Combine
import FirebaseFirestore
import FirebaseAuth
import UniformTypeIdentifiers

@MainActor
class ChatViewModel: ObservableObject {
    // MARK: - Published Properties
    
    @Published var messages: [ChatMessage] = []
    @Published var currentMessage: String = ""
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var showError = false
    @Published var isTyping = false
    @Published var otherUserTyping = false
    @Published var chat: ChatModel? // Chat details
    @Published var threadCards: [ThreadCard] = []
    @Published var collabItems: [CollabItem] = []
    @Published var isBlockedDirectChat = false
    @Published var isBlockedByOtherUser = false
    @Published var replyingToMessage: ChatMessage?
    @Published var otherUserLastActive: Date?
    @Published var otherUserIsOnline: Bool = false
    @Published var uploadProgressByClientMessageId: [String: ChatUploadProgressState] = [:]
    
    // MARK: - Dependencies
    
    private let chatRepository: ChatRepository
    private let storageRepository: StorageRepository
    private var typingCancellable: AnyCancellable?
    private var messagesCancellable: AnyCancellable?
    private var chatListener: ListenerRegistration?
    private var messagesTask: Task<Void, Never>?
    private var typingTask: Task<Void, Never>?
    private var receiptTask: Task<Void, Never>?
    private var presenceTask: Task<Void, Never>?
    private var receiptDetailsTask: Task<Void, Never>?
    private var draftListenerTask: Task<Void, Never>?
    private var uploadProgressTask: Task<Void, Never>?
    private var draftDebounceTask: Task<Void, Never>?
    private var realtimeReceiptStateByMessageId: [String: MessageDeliveryState] = [:]
    private var pendingReadAckMessageIds: Set<String> = []
    private let draftDeviceId = UUID().uuidString
    private var isApplyingRemoteDraft = false
    
    // MARK: - Chat Properties
    
    let chatId: String
    var currentUserId: String
    private(set) var otherUserId: String
    
    var canSendMessage: Bool {
        if isBlockedDirectChat {
            return false
        }
        guard let chat = chat else { return true }
        if chat.onlyOrganizerMessaging {
            return hasAdminPermission(in: chat, userId: currentUserId)
        }
        return true
    }
    
    var isGroupAdmin: Bool {
        guard let chat = chat, chat.type == "group" else { return false }
        return hasAdminPermission(in: chat, userId: currentUserId)
    }

    // Backward compatibility for legacy surfaces.
    var isOrganizer: Bool { isGroupAdmin }
    
    // MARK: - Initialization
    
    init(chatId: String, currentUserId: String, otherUserId: String, chatRepository: ChatRepository = ChatRepository(), storageRepository: StorageRepository = StorageRepository()) {
        self.chatId = chatId
        self.currentUserId = currentUserId
        self.otherUserId = otherUserId
        self.chatRepository = chatRepository
        self.storageRepository = storageRepository
    }
    
    // MARK: - Public Methods
    
    func startListening() {
        if let authUid = Auth.auth().currentUser?.uid, !authUid.isEmpty {
            currentUserId = authUid
        }
        guard !currentUserId.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        ensureDirectPresenceTarget()
        listenToMessages()
        listenToTypingIndicator()
        listenToChatDetails() // New listener
        listenToDirectUserPresence()
        listenToRealtimeReceipts()
        listenToRealtimeReceiptDetails()
        startDraftSync()
        listenToUploadProgress()
        markMessagesAsRead()
        Task {
            await loadThreadEnhancements()
            await refreshBlockState()
        }
    }
    
    func stopListening() {
        messagesCancellable?.cancel()
        typingCancellable?.cancel()
        messagesTask?.cancel()
        messagesTask = nil
        typingTask?.cancel()
        typingTask = nil
        chatListener?.remove() // Remove chat listener
        receiptTask?.cancel()
        receiptTask = nil
        presenceTask?.cancel()
        presenceTask = nil
        receiptDetailsTask?.cancel()
        receiptDetailsTask = nil
        draftListenerTask?.cancel()
        draftListenerTask = nil
        uploadProgressTask?.cancel()
        uploadProgressTask = nil
        draftDebounceTask?.cancel()
        draftDebounceTask = nil
        stopTypingIndicator()
    }
    
    func sendMessage() async {
        if let authUid = Auth.auth().currentUser?.uid, !authUid.isEmpty {
            currentUserId = authUid
        }
        guard !currentMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        guard !currentUserId.isEmpty, !chatId.isEmpty else {
            errorMessage = "Cannot send message: User not authenticated"
            showError = true
            return
        }
        
        let messageText = currentMessage
        currentMessage = ""
        stopTypingIndicator()
        
        do {
            if isBlockedDirectChat {
                errorMessage = "You have blocked this contact. Unblock to send messages."
                showError = true
                return
            }
            try await chatRepository.sendMessage(
                chatId: chatId,
                senderId: currentUserId,
                content: messageText,
                type: .text,
                replyToMessageId: replyingToMessage?.id
            )
            replyingToMessage = nil
            try? await chatRepository.clearDraft(chatId: chatId, userId: currentUserId)
        } catch {
            errorMessage = "Failed to send message: \(error.localizedDescription)"
            showError = true
            currentMessage = messageText // Restore message on error
        }
    }
    
    func sendImage(data: Data, caption: String? = nil) async {
        if let authUid = Auth.auth().currentUser?.uid, !authUid.isEmpty {
            currentUserId = authUid
        }
        isLoading = true
        let clientMessageId = UUID().uuidString
        await setAttachmentUploadState(
            clientMessageId: clientMessageId,
            stage: "queued",
            progress: 0.05,
            attachmentKind: "image",
            fileName: nil
        )
        do {
            print("[ATTACHMENT_OPEN] upload audio started")
            if isBlockedDirectChat {
                errorMessage = "You have blocked this contact. Unblock to send media."
                showError = true
                isLoading = false
                await setAttachmentUploadState(
                    clientMessageId: clientMessageId,
                    stage: "failed",
                    progress: 0,
                    attachmentKind: "image",
                    fileName: nil,
                    error: "Chat is blocked"
                )
                return
            }
            await setAttachmentUploadState(
                clientMessageId: clientMessageId,
                stage: "uploading",
                progress: 0.4,
                attachmentKind: "image",
                fileName: nil
            )
            let url = try await storageRepository.uploadImage(data: data, folder: "chat_images")
            let trimmedCaption = (caption ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            await setAttachmentUploadState(
                clientMessageId: clientMessageId,
                stage: "uploading",
                progress: 0.8,
                attachmentKind: "image",
                fileName: nil
            )
            try await chatRepository.sendMessage(
                chatId: chatId,
                senderId: currentUserId,
                content: trimmedCaption,
                type: .image,
                mediaUrl: url
            )
            replyingToMessage = nil
            try? await chatRepository.clearDraft(chatId: chatId, userId: currentUserId)
            await markAttachmentUploadSent(clientMessageId: clientMessageId, attachmentKind: "image", fileName: nil)
        } catch {
            errorMessage = "Failed to send image: \(error.localizedDescription)"
            showError = true
            await setAttachmentUploadState(
                clientMessageId: clientMessageId,
                stage: "failed",
                progress: 0,
                attachmentKind: "image",
                fileName: nil,
                error: error.localizedDescription
            )
        }
        isLoading = false
    }
    
    func sendVideo(url: URL) async {
        if let authUid = Auth.auth().currentUser?.uid, !authUid.isEmpty {
            currentUserId = authUid
        }
        isLoading = true
        let clientMessageId = UUID().uuidString
        await setAttachmentUploadState(
            clientMessageId: clientMessageId,
            stage: "queued",
            progress: 0.05,
            attachmentKind: "video",
            fileName: url.lastPathComponent
        )
        do {
            if isBlockedDirectChat {
                errorMessage = "You have blocked this contact. Unblock to send media."
                showError = true
                isLoading = false
                await setAttachmentUploadState(
                    clientMessageId: clientMessageId,
                    stage: "failed",
                    progress: 0,
                    attachmentKind: "video",
                    fileName: url.lastPathComponent,
                    error: "Chat is blocked"
                )
                return
            }
            await setAttachmentUploadState(
                clientMessageId: clientMessageId,
                stage: "uploading",
                progress: 0.35,
                attachmentKind: "video",
                fileName: url.lastPathComponent
            )
            let videoUrl = try await storageRepository.uploadVideo(url: url, folder: "chat_videos")
            await setAttachmentUploadState(
                clientMessageId: clientMessageId,
                stage: "uploading",
                progress: 0.8,
                attachmentKind: "video",
                fileName: url.lastPathComponent
            )
            try await chatRepository.sendMessage(
                chatId: chatId,
                senderId: currentUserId,
                content: "Sent a video",
                type: .video,
                mediaUrl: videoUrl
            )
            replyingToMessage = nil
            try? await chatRepository.clearDraft(chatId: chatId, userId: currentUserId)
            await markAttachmentUploadSent(clientMessageId: clientMessageId, attachmentKind: "video", fileName: url.lastPathComponent)
        } catch {
            errorMessage = "Failed to send video: \(error.localizedDescription)"
            showError = true
            await setAttachmentUploadState(
                clientMessageId: clientMessageId,
                stage: "failed",
                progress: 0,
                attachmentKind: "video",
                fileName: url.lastPathComponent,
                error: error.localizedDescription
            )
        }
        isLoading = false
    }
    
    func sendAudio(url: URL) async {
        if let authUid = Auth.auth().currentUser?.uid, !authUid.isEmpty {
            currentUserId = authUid
        }
        isLoading = true
        let clientMessageId = UUID().uuidString
        await setAttachmentUploadState(
            clientMessageId: clientMessageId,
            stage: "queued",
            progress: 0.05,
            attachmentKind: "audio",
            fileName: url.lastPathComponent
        )
        do {
            if isBlockedDirectChat {
                errorMessage = "You have blocked this contact. Unblock to send media."
                showError = true
                isLoading = false
                await setAttachmentUploadState(
                    clientMessageId: clientMessageId,
                    stage: "failed",
                    progress: 0,
                    attachmentKind: "audio",
                    fileName: url.lastPathComponent,
                    error: "Chat is blocked"
                )
                return
            }
            await setAttachmentUploadState(
                clientMessageId: clientMessageId,
                stage: "uploading",
                progress: 0.45,
                attachmentKind: "audio",
                fileName: url.lastPathComponent
            )
            let audioUrl = try await storageRepository.uploadAudio(url: url, folder: "chat_audio")
            await setAttachmentUploadState(
                clientMessageId: clientMessageId,
                stage: "uploading",
                progress: 0.8,
                attachmentKind: "audio",
                fileName: url.lastPathComponent
            )
            try await chatRepository.sendMessage(
                chatId: chatId,
                senderId: currentUserId,
                content: "Sent an audio message",
                type: .audio,
                mediaUrl: audioUrl
            )
            replyingToMessage = nil
            try? await chatRepository.clearDraft(chatId: chatId, userId: currentUserId)
            await markAttachmentUploadSent(clientMessageId: clientMessageId, attachmentKind: "audio", fileName: url.lastPathComponent)
        } catch {
            print("[ATTACHMENT_OPEN] upload audio failed: \(error.localizedDescription)")
            errorMessage = "Failed to send audio: \(error.localizedDescription)"
            showError = true
            await setAttachmentUploadState(
                clientMessageId: clientMessageId,
                stage: "failed",
                progress: 0,
                attachmentKind: "audio",
                fileName: url.lastPathComponent,
                error: error.localizedDescription
            )
        }
        isLoading = false
    }

    func sendFile(url: URL) async {
        if let authUid = Auth.auth().currentUser?.uid, !authUid.isEmpty {
            currentUserId = authUid
        }
        isLoading = true
        let clientMessageId = UUID().uuidString
        await setAttachmentUploadState(
            clientMessageId: clientMessageId,
            stage: "queued",
            progress: 0.05,
            attachmentKind: "file",
            fileName: url.lastPathComponent
        )
        do {
            print("[ATTACHMENT_OPEN] upload file started")
            if isBlockedDirectChat {
                errorMessage = "You have blocked this contact. Unblock to send files."
                showError = true
                isLoading = false
                await setAttachmentUploadState(
                    clientMessageId: clientMessageId,
                    stage: "failed",
                    progress: 0,
                    attachmentKind: "file",
                    fileName: url.lastPathComponent,
                    error: "Chat is blocked"
                )
                return
            }

            await setAttachmentUploadState(
                clientMessageId: clientMessageId,
                stage: "uploading",
                progress: 0.45,
                attachmentKind: "file",
                fileName: url.lastPathComponent
            )
            let fileUrl = try await storageRepository.uploadFile(url: url, folder: "chat_files")
            let fileName = url.lastPathComponent.trimmingCharacters(in: .whitespacesAndNewlines)
            let fileSize = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize).map(Int64.init)
            let ext = url.pathExtension
            let mimeType = UTType(filenameExtension: ext)?.preferredMIMEType

            try await chatRepository.sendMessage(
                chatId: chatId,
                senderId: currentUserId,
                content: fileName.isEmpty ? "Document" : fileName,
                type: .file,
                mediaUrl: fileUrl,
                fileName: fileName.isEmpty ? "Document" : fileName,
                fileSizeBytes: fileSize,
                mimeType: mimeType
            )
            replyingToMessage = nil
            try? await chatRepository.clearDraft(chatId: chatId, userId: currentUserId)
            await markAttachmentUploadSent(clientMessageId: clientMessageId, attachmentKind: "file", fileName: url.lastPathComponent)
        } catch {
            print("[ATTACHMENT_OPEN] upload file failed: \(error.localizedDescription)")
            errorMessage = "Failed to send file: \(error.localizedDescription)"
            showError = true
            await setAttachmentUploadState(
                clientMessageId: clientMessageId,
                stage: "failed",
                progress: 0,
                attachmentKind: "file",
                fileName: url.lastPathComponent,
                error: error.localizedDescription
            )
        }
        isLoading = false
    }

    func sendLocation(latitude: Double, longitude: Double, liveDuration: TimeInterval? = nil) async {
        if let authUid = Auth.auth().currentUser?.uid, !authUid.isEmpty {
            currentUserId = authUid
        }
        guard !currentUserId.isEmpty, !chatId.isEmpty else { return }
        let mapsURL = "https://maps.apple.com/?ll=\(latitude),\(longitude)"
        let coordinates = String(format: "%.6f, %.6f", latitude, longitude)
        let isLive = (liveDuration ?? 0) > 0
        let liveSeconds = liveDuration.map { Int($0) }
        let expiresAt = liveDuration.map { Date().addingTimeInterval($0) }
        let fallbackContent: String = {
            if isLive, let liveSeconds {
                return "📍 Shared live location (\(liveSeconds)s)\n\(coordinates)\n\(mapsURL)"
            }
            return "📍 Shared location\n\(coordinates)\n\(mapsURL)"
        }()
        do {
            print("[LOCATION_RENDER] send location requested")
            try await chatRepository.sendMessage(
                chatId: chatId,
                senderId: currentUserId,
                content: fallbackContent,
                type: .text,
                locationLatitude: latitude,
                locationLongitude: longitude,
                locationAddress: coordinates,
                locationMapURL: mapsURL,
                attachmentKind: "location",
                liveLocationDurationSec: liveSeconds,
                liveLocationExpiresAt: expiresAt
            )
            replyingToMessage = nil
            try? await chatRepository.clearDraft(chatId: chatId, userId: currentUserId)
        } catch {
            print("[LOCATION_RENDER] send location failed: \(error.localizedDescription)")
            errorMessage = "Failed to share location: \(error.localizedDescription)"
            showError = true
        }
    }
    
    func updateTypingIndicator() {
        if let authUid = Auth.auth().currentUser?.uid, !authUid.isEmpty {
            currentUserId = authUid
        }
        guard !currentUserId.isEmpty, !chatId.isEmpty else { return }
        
        Task {
            do {
                try await chatRepository.updateTypingIndicator(
                    chatId: chatId,
                    userId: currentUserId,
                    isTyping: !currentMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                )
                scheduleDraftSync()
            } catch {
                print("Failed to update typing indicator: \(error)")
            }
        }
    }
    
    func deleteMessage(_ message: ChatMessage) async {
        do {
            try await chatRepository.deleteMessage(chatId: chatId, messageId: message.id)
        } catch {
            errorMessage = "Failed to delete message: \(error.localizedDescription)"
            showError = true
        }
    }

    func reply(to message: ChatMessage) {
        replyingToMessage = message
        scheduleDraftSync()
    }

    func clearReply() {
        replyingToMessage = nil
        scheduleDraftSync()
    }

    func editMessage(_ message: ChatMessage, newContent: String) async {
        do {
            try await chatRepository.updateMessage(chatId: chatId, messageId: message.id, newContent: newContent)
        } catch {
            errorMessage = "Failed to edit message: \(error.localizedDescription)"
            showError = true
        }
    }

    func react(to message: ChatMessage, emoji: String?) async {
        do {
            try await chatRepository.setMessageReaction(chatId: chatId, messageId: message.id, userId: currentUserId, emoji: emoji)
        } catch {
            errorMessage = "Failed to update reaction: \(error.localizedDescription)"
            showError = true
        }
    }

    func deleteMessageForMe(_ message: ChatMessage) async {
        do {
            try await chatRepository.deleteMessageForCurrentUser(chatId: chatId, messageId: message.id, userId: currentUserId)
        } catch {
            errorMessage = "Failed to delete message: \(error.localizedDescription)"
            showError = true
        }
    }

    func deleteMessageForEveryone(_ message: ChatMessage) async {
        do {
            try await chatRepository.deleteMessageForEveryone(chatId: chatId, messageId: message.id)
        } catch {
            errorMessage = "Failed to delete message for everyone: \(error.localizedDescription)"
            showError = true
        }
    }
    
    func loadMoreMessages() async {
        guard !isLoading, let oldestMessage = messages.first else { return }
        
        isLoading = true
        
        do {
            let olderMessages = try await chatRepository.fetchMessages(
                chatId: chatId,
                limit: 20,
                before: oldestMessage.timestamp
            )
            messages.insert(contentsOf: olderMessages, at: 0)
        } catch {
            errorMessage = "Failed to load more messages: \(error.localizedDescription)"
            showError = true
        }
        
        isLoading = false
    }
    
    // MARK: - Private Methods
    
    private func listenToMessages() {
        messagesTask?.cancel()
        messagesTask = Task {
            do {
                for try await newMessages in chatRepository.listenToMessages(chatId: chatId) {
                    guard !Task.isCancelled else { return }
                    ensureDirectPresenceTarget(fromMessages: newMessages)
                    if isBlockedDirectChat, !otherUserId.isEmpty {
                        self.messages = newMessages.filter { $0.senderId != otherUserId }
                    } else {
                        self.messages = newMessages
                    }
                    applyRealtimeReceiptsToLocalMessages()
                    
                    // Mark new messages as read
                    if !newMessages.isEmpty {
                        markMessagesAsRead()
                    }
                }
            } catch {
                errorMessage = "Failed to listen to messages: \(error.localizedDescription)"
                showError = true
            }
        }
    }
    
    private func listenToTypingIndicator() {
        typingTask?.cancel()
        typingTask = Task {
            do {
                for try await typingUsers in chatRepository.listenToTypingIndicator(chatId: chatId) {
                    guard !Task.isCancelled else { return }
                    // Check if other user is typing (not current user)
                    self.otherUserTyping = typingUsers.contains(where: { $0 != currentUserId })
                }
            } catch {
                print("Failed to listen to typing indicator: \(error)")
            }
        }
    }

    private func listenToRealtimeReceipts() {
        receiptTask?.cancel()
        receiptTask = Task {
            for await states in chatRepository.listenToRealtimeReceipts(chatId: chatId, currentUserId: currentUserId) {
                guard !Task.isCancelled else { return }
                realtimeReceiptStateByMessageId = states
                applyRealtimeReceiptsToLocalMessages()
            }
        }
    }

    private func listenToRealtimeReceiptDetails() {
        receiptDetailsTask?.cancel()
        receiptDetailsTask = Task {
            for await details in chatRepository.listenToRealtimeReceiptDetails(chatId: chatId) {
                guard !Task.isCancelled else { return }
                let merged = messages.map { message -> ChatMessage in
                    guard let detail = details[message.id] else { return message }
                    var copy = message
                    if !detail.deliveredTo.isEmpty {
                        copy.deliveredTo = detail.deliveredTo
                    }
                    if !detail.readBy.isEmpty {
                        copy.readBy = detail.readBy
                    }
                    return copy
                }
                if merged != messages {
                    messages = merged
                }
            }
        }
    }
    
    private func listenToChatDetails() {
        chatListener = chatRepository.db.collection("chats").document(chatId)
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self = self else { return }
                if let snapshot = snapshot, snapshot.exists {
                    if let chat = ChatModel.fromFirestore(snapshot) {
                        self.chat = chat
                        if chat.type == "direct" {
                            let resolvedOtherUserId = chat.participantIds.first(where: { $0 != self.currentUserId }) ?? ""
                            if !resolvedOtherUserId.isEmpty, resolvedOtherUserId != self.otherUserId {
                                self.otherUserId = resolvedOtherUserId
                                self.listenToDirectUserPresence()
                                Task { await self.refreshBlockState() }
                            }
                            self.ensureDirectPresenceTarget()
                        }
                        Task { await self.refreshBlockState() }
                    }
                } else if let error = error {
                    print("Error listening to chat details: \(error)")
                }
            }
    }

    private func listenToDirectUserPresence() {
        guard !otherUserId.isEmpty, otherUserId != currentUserId else { return }
        presenceTask?.cancel()
        presenceTask = Task {
            for await status in chatRepository.listenToUserPresence(userId: otherUserId) {
                guard !Task.isCancelled else { return }
                if self.isBlockedByOtherUser {
                    self.otherUserIsOnline = false
                    self.otherUserLastActive = nil
                } else {
                    self.otherUserIsOnline = status.isOnline
                    self.otherUserLastActive = status.lastSeen
                }
            }
        }
    }
    
    private func markMessagesAsRead() {
        Task {
            do {
                let unreadMessages = messages.filter {
                    !$0.isRead &&
                    $0.senderId != currentUserId &&
                    !pendingReadAckMessageIds.contains($0.id)
                }
                for message in unreadMessages {
                    pendingReadAckMessageIds.insert(message.id)
                    do {
                        try await chatRepository.markMessageDelivered(chatId: chatId, messageId: message.id, userId: currentUserId)
                        try await chatRepository.markMessageRead(chatId: chatId, messageId: message.id, userId: currentUserId)
                    } catch {
                        pendingReadAckMessageIds.remove(message.id)
                        throw error
                    }
                    pendingReadAckMessageIds.remove(message.id)
                }
                try? await chatRepository.markChatAsRead(chatId: chatId, userId: currentUserId)
            } catch {
                print("Failed to mark messages as read: \(error)")
            }
        }
    }

    private func applyRealtimeReceiptsToLocalMessages() {
        guard !messages.isEmpty else { return }
        let mapped = messages.map { message -> ChatMessage in
            guard message.senderId == currentUserId else { return message }
            guard let live = realtimeReceiptStateByMessageId[message.id] else { return message }
            guard deliveryRank(for: live) > deliveryRank(for: message.deliveryState) else { return message }
            var updated = message
            updated.deliveryState = live
            return updated
        }
        if mapped != messages {
            messages = mapped
        }
    }

    private func deliveryRank(for state: MessageDeliveryState) -> Int {
        switch state {
        case .sent:
            return 0
        case .delivered:
            return 1
        case .read:
            return 2
        }
    }
    
    private func stopTypingIndicator() {
        Task {
            do {
                try await chatRepository.updateTypingIndicator(
                    chatId: chatId,
                    userId: currentUserId,
                    isTyping: false
                )
                scheduleDraftSync()
            } catch {
                print("Failed to stop typing indicator: \(error)")
            }
        }
    }

    private func startDraftSync() {
        draftListenerTask?.cancel()
        draftListenerTask = Task {
            for await draft in chatRepository.listenToDraft(chatId: chatId, userId: currentUserId) {
                guard !Task.isCancelled else { return }
                guard let draft else { continue }
                if draft.deviceId == draftDeviceId { continue }
                isApplyingRemoteDraft = true
                currentMessage = draft.text
                if let replyId = draft.replyToMessageId,
                   let reply = messages.first(where: { $0.id == replyId }) {
                    replyingToMessage = reply
                } else if draft.replyToMessageId == nil {
                    replyingToMessage = nil
                }
                isApplyingRemoteDraft = false
            }
        }
    }

    private func scheduleDraftSync() {
        guard !isApplyingRemoteDraft else { return }
        draftDebounceTask?.cancel()
        draftDebounceTask = Task {
            try? await Task.sleep(nanoseconds: 300_000_000)
            guard !Task.isCancelled else { return }
            let nowMs = Date().timeIntervalSince1970 * 1000
            let expiresMs = nowMs + (7 * 24 * 60 * 60 * 1000)
            let state = ChatDraftState(
                text: currentMessage,
                replyToMessageId: replyingToMessage?.id,
                replySenderName: replyingToMessage?.senderName,
                replyPreviewText: replyingToMessage?.content,
                attachmentIntent: nil,
                selectionStart: nil,
                selectionEnd: nil,
                deviceId: draftDeviceId,
                updatedAtMs: nowMs,
                expiresAtMs: expiresMs
            )
            try? await chatRepository.upsertDraft(chatId: chatId, userId: currentUserId, state: state)
        }
    }

    private func listenToUploadProgress() {
        uploadProgressTask?.cancel()
        uploadProgressTask = Task {
            for await states in chatRepository.listenUploadProgress(chatId: chatId, senderId: currentUserId) {
                guard !Task.isCancelled else { return }
                self.uploadProgressByClientMessageId = states
            }
        }
    }

    private func ensureDirectPresenceTarget(fromMessages: [ChatMessage] = []) {
        guard chat?.type == "direct" || !otherUserId.isEmpty else { return }
        var resolved = otherUserId
        if resolved.isEmpty || resolved == currentUserId {
            if let fromChat = chat?.participantIds.first(where: { !$0.isEmpty && $0 != currentUserId }) {
                resolved = fromChat
            } else if let fromMessages = fromMessages.first(where: { !$0.senderId.isEmpty && $0.senderId != currentUserId }) {
                resolved = fromMessages.senderId
            }
        }
        guard !resolved.isEmpty, resolved != currentUserId else { return }
        if resolved != otherUserId {
            otherUserId = resolved
            listenToDirectUserPresence()
            Task { await refreshBlockState() }
            return
        }
        if presenceTask == nil {
            listenToDirectUserPresence()
        }
    }

    private func setAttachmentUploadState(
        clientMessageId: String,
        stage: String,
        progress: Double,
        attachmentKind: String,
        fileName: String?,
        error: String? = nil
    ) async {
        do {
            let state = ChatUploadProgressState(
                id: clientMessageId,
                stage: stage,
                progress: progress,
                attachmentKind: attachmentKind,
                fileName: fileName,
                error: error,
                updatedAtMs: Date().timeIntervalSince1970 * 1000
            )
            try await chatRepository.setUploadProgress(
                chatId: chatId,
                senderId: currentUserId,
                clientMessageId: clientMessageId,
                state: state
            )
        } catch {
            // Avoid surfacing non-critical progress sync failures.
        }
    }

    private func markAttachmentUploadSent(clientMessageId: String, attachmentKind: String, fileName: String?) async {
        await setAttachmentUploadState(
            clientMessageId: clientMessageId,
            stage: "sent",
            progress: 1.0,
            attachmentKind: attachmentKind,
            fileName: fileName
        )
        Task {
            try? await Task.sleep(nanoseconds: 1_300_000_000)
            try? await chatRepository.clearUploadProgress(
                chatId: chatId,
                senderId: currentUserId,
                clientMessageId: clientMessageId
            )
        }
    }
    
    private func loadThreadEnhancements() async {
        do {
            async let cards = chatRepository.fetchThreadCards(chatId: chatId)
            async let collab = chatRepository.fetchCollabItems(chatId: chatId)
            let loadedCards = try await cards
            let loadedCollab = try await collab
            self.threadCards = loadedCards
            self.collabItems = loadedCollab
        } catch {
            print("Failed to load thread enhancements: \(error)")
        }
    }

    func unblockDirectUser() async {
        guard !otherUserId.isEmpty else { return }
        do {
            try await chatRepository.unblockUser(currentUserId: currentUserId, unblockedUserId: otherUserId)
            isBlockedDirectChat = false
        } catch {
            errorMessage = "Failed to unblock user: \(error.localizedDescription)"
            showError = true
        }
    }

    private func refreshBlockState() async {
        guard !otherUserId.isEmpty else {
            isBlockedDirectChat = false
            isBlockedByOtherUser = false
            return
        }
        do {
            async let myBlockedList = chatRepository.fetchBlockedUsers(userId: currentUserId)
            async let otherBlockedList = chatRepository.fetchBlockedUsers(userId: otherUserId)
            let mine = (try? await myBlockedList) ?? []
            let other = (try? await otherBlockedList) ?? []

            isBlockedDirectChat = mine.contains(otherUserId)
            isBlockedByOtherUser = other.contains(currentUserId)

            if isBlockedByOtherUser {
                otherUserIsOnline = false
                otherUserLastActive = nil
            }
        } catch {
            isBlockedDirectChat = false
            isBlockedByOtherUser = false
        }
    }
 
    private func hasAdminPermission(in chat: ChatModel, userId: String) -> Bool {
        guard chat.type == "group", !userId.isEmpty else { return false }
        return chat.isGroupAdmin(userId: userId)
    }
}
