//
//  ChatViewModel.swift
//  ThriveUp
//
//  Created on 12/22/25.
//

import SwiftUI
import Combine
import FirebaseFirestore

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
    
    // MARK: - Dependencies
    
    private let chatRepository: ChatRepository
    private let storageRepository: StorageRepository
    private var typingCancellable: AnyCancellable?
    private var messagesCancellable: AnyCancellable?
    private var chatListener: ListenerRegistration?
    
    // MARK: - Chat Properties
    
    let chatId: String
    var currentUserId: String
    let otherUserId: String
    
    var canSendMessage: Bool {
        guard let chat = chat else { return true }
        if chat.onlyOrganizerMessaging {
            return chat.creatorId == currentUserId
        }
        return true
    }
    
    var isOrganizer: Bool {
        guard let chat = chat, chat.type == "group" else { return false }
        return chat.creatorId == currentUserId
    }
    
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
        listenToMessages()
        listenToTypingIndicator()
        listenToChatDetails() // New listener
        markMessagesAsRead()
    }
    
    func stopListening() {
        messagesCancellable?.cancel()
        typingCancellable?.cancel()
        chatListener?.remove() // Remove chat listener
        stopTypingIndicator()
    }
    
    func sendMessage() async {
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
            try await chatRepository.sendMessage(
                chatId: chatId,
                senderId: currentUserId,
                content: messageText,
                type: .text
            )
        } catch {
            errorMessage = "Failed to send message: \(error.localizedDescription)"
            showError = true
            currentMessage = messageText // Restore message on error
        }
    }
    
    func sendImage(data: Data) async {
        isLoading = true
        do {
            let url = try await storageRepository.uploadImage(data: data, folder: "chat_images")
            try await chatRepository.sendMessage(
                chatId: chatId,
                senderId: currentUserId,
                content: "Sent an image",
                type: .image,
                mediaUrl: url
            )
        } catch {
            errorMessage = "Failed to send image: \(error.localizedDescription)"
            showError = true
        }
        isLoading = false
    }
    
    func sendVideo(url: URL) async {
        isLoading = true
        do {
            let videoUrl = try await storageRepository.uploadVideo(url: url, folder: "chat_videos")
            try await chatRepository.sendMessage(
                chatId: chatId,
                senderId: currentUserId,
                content: "Sent a video",
                type: .video,
                mediaUrl: videoUrl
            )
        } catch {
            errorMessage = "Failed to send video: \(error.localizedDescription)"
            showError = true
        }
        isLoading = false
    }
    
    func sendAudio(url: URL) async {
        isLoading = true
        do {
            let audioUrl = try await storageRepository.uploadAudio(url: url, folder: "chat_audio")
            try await chatRepository.sendMessage(
                chatId: chatId,
                senderId: currentUserId,
                content: "Sent an audio message",
                type: .audio,
                mediaUrl: audioUrl
            )
        } catch {
            errorMessage = "Failed to send audio: \(error.localizedDescription)"
            showError = true
        }
        isLoading = false
    }
    
    func updateTypingIndicator() {
        guard !currentUserId.isEmpty, !chatId.isEmpty else { return }
        
        Task {
            do {
                try await chatRepository.updateTypingIndicator(
                    chatId: chatId,
                    userId: currentUserId,
                    isTyping: !currentMessage.isEmpty
                )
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
        Task {
            do {
                for try await newMessages in chatRepository.listenToMessages(chatId: chatId) {
                    self.messages = newMessages
                    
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
        Task {
            do {
                for try await typingUsers in chatRepository.listenToTypingIndicator(chatId: chatId) {
                    // Check if other user is typing (not current user)
                    self.otherUserTyping = typingUsers.contains(where: { $0 != currentUserId })
                }
            } catch {
                print("Failed to listen to typing indicator: \(error)")
            }
        }
    }
    
    private func listenToChatDetails() {
        chatListener = Firestore.firestore().collection("chats").document(chatId)
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self = self else { return }
                if let snapshot = snapshot, snapshot.exists {
                    if let chat = ChatModel.fromFirestore(snapshot) {
                        self.chat = chat
                    }
                } else if let error = error {
                    print("Error listening to chat details: \(error)")
                }
            }
    }
    
    private func markMessagesAsRead() {
        Task {
            do {
                let unreadMessages = messages.filter { !$0.isRead && $0.senderId != currentUserId }
                for message in unreadMessages {
                    try await chatRepository.markMessageAsRead(chatId: chatId, messageId: message.id)
                }
            } catch {
                print("Failed to mark messages as read: \(error)")
            }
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
            } catch {
                print("Failed to stop typing indicator: \(error)")
            }
        }
    }
}
