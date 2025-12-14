//
//  ChatListView.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import SwiftUI

struct ChatListView: View {
    @StateObject private var chatRepository = ChatRepository()
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var searchText = ""
    
    var filteredChats: [ChatModel] {
        if searchText.isEmpty {
            return chatRepository.chats
        }
        return chatRepository.chats.filter { chat in
            let lastMsg = chat.lastMessage ?? ""
            return lastMsg.lowercased().contains(searchText.lowercased())
        }
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                if chatRepository.chats.isEmpty {
                    // Empty State
                    VStack(spacing: 16) {
                        Image(systemName: "bubble.left.and.bubble.right")
                            .font(.system(size: 64))
                            .foregroundColor(.gray)
                        Text("No Conversations Yet")
                            .font(.title2)
                            .fontWeight(.semibold)
                        Text("Start chatting by joining event groups")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                } else {
                    // Chat List
                    List {
                        ForEach(filteredChats) { chat in
                            NavigationLink(destination: chatDetailView(chat: chat)) {
                                ChatRowView(chat: chat, currentUserId: authViewModel.currentUser?.id ?? "")
                            }
                        }
                    }
                    .searchable(text: $searchText, prompt: "Search conversations")
                }
            }
            .navigationTitle("Chats")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button {
                            // Show event chats only
                        } label: {
                            Label("Event Chats", systemImage: "calendar")
                        }
                        
                        Button {
                            // Show group chats only
                        } label: {
                            Label("Group Chats", systemImage: "person.3")
                        }
                        
                        Button {
                            // Show direct messages
                        } label: {
                            Label("Direct Messages", systemImage: "person.2")
                        }
                    } label: {
                        Image(systemName: "line.3.horizontal.decrease.circle")
                    }
                }
            }
            .onAppear {
                loadChats()
            }
        }
    }
    
    private func chatDetailView(chat: ChatModel) -> some View {
        VStack {
            Text("Chat Detail")
                .font(.title)
            Text("Coming in next phase")
                .foregroundColor(.secondary)
        }
        .navigationTitle("Chat")
    }
    
    private func loadChats() {
        guard let userId = authViewModel.currentUser?.id else { return }
        Task {
            do {
                chatRepository.chats = try await chatRepository.fetchUserChats(userId: userId)
            } catch {
                print("Error loading chats: \(error)")
            }
        }
    }
}

// MARK: - Chat Row View

struct ChatRowView: View {
    let chat: ChatModel
    let currentUserId: String
    
    var hasUnreadMessages: Bool {
        chat.unreadCount > 0
    }
    
    var body: some View {
        HStack(spacing: 12) {
            // Avatar
            ZStack {
                Circle()
                    .fill(chatColor.opacity(0.2))
                    .frame(width: 50, height: 50)
                
                Image(systemName: chatIcon)
                    .font(.title3)
                    .foregroundColor(chatColor)
            }
            
            // Content
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(chatTitle)
                        .font(.headline)
                        .lineLimit(1)
                    
                    Spacer()
                    
                    Text(formattedDate)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                HStack {
                    Text((chat.lastMessage ?? "").isEmpty ? "No messages yet" : (chat.lastMessage ?? ""))
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                    
                    Spacer()
                    
                    if hasUnreadMessages {
                        ZStack {
                            Circle()
                                .fill(Color.blue)
                                .frame(width: 20, height: 20)
                            
                            Text("\(chat.unreadCount)")
                                .font(.caption2)
                                .foregroundColor(.white)
                                .fontWeight(.bold)
                        }
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
    
    private var chatTitle: String {
        chat.otherParticipantName(currentUserId: currentUserId)
    }
    
    private var chatIcon: String {
        "person.crop.circle.fill"
    }
    
    private var chatColor: Color {
        .blue
    }
    
    private var formattedDate: String {
        guard let date = chat.lastMessageTime else { return "" }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

#Preview {
    ChatListView()
        .environmentObject(AuthViewModel())
}
