//
//  MessageBubbleView.swift
//  ThriveUp
//
//  Created on 12/22/25.
//

import SwiftUI

struct MessageBubbleView: View {
    let message: ChatMessage
    let isCurrentUser: Bool
    let senderAvatarUrl: String? // Added for incoming messages
    let onDelete: () -> Void
    
    @State private var showDeleteAlert = false
    
    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            
            // Incoming: Avatar
            if !isCurrentUser {
                if let avatarUrl = senderAvatarUrl, let url = URL(string: avatarUrl) {
                    AsyncImage(url: url) { image in
                        image.resizable()
                            .aspectRatio(contentMode: .fill)
                    } placeholder: {
                        Circle().fill(Color.gray.opacity(0.3))
                    }
                    .frame(width: 28, height: 28)
                    .clipShape(Circle())
                } else {
                    Image(systemName: "person.circle.fill")
                        .resizable()
                        .frame(width: 28, height: 28)
                        .foregroundStyle(.gray.opacity(0.5))
                }
            } else {
                Spacer(minLength: 60)
            }
            
            VStack(alignment: isCurrentUser ? .trailing : .leading, spacing: 2) {
                // Message bubble
                messageBubble
                    .clipShape(BubbleShape(isCurrentUser: isCurrentUser))
                    .shadow(color: isCurrentUser ? .thriveOrange.opacity(0.3) : .black.opacity(0.05), radius: 2, x: 0, y: 1)
                
                // Timestamp (Optional: show on tap, but for now showing small)
                // Commented out to be cleaner like IG, or can be added back
            }
            
            if !isCurrentUser {
                Spacer(minLength: 60)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 2)
        .contextMenu {
            Button(role: .destructive) {
                showDeleteAlert = true
            } label: {
                Label("Unsend", systemImage: "trash")
            }
            
            Button {
                UIPasteboard.general.string = message.content
            } label: {
                Label("Copy", systemImage: "doc.on.doc")
            }
        }
        .alert("Unsend Message?", isPresented: $showDeleteAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Unsend", role: .destructive) {
                onDelete()
            }
        } message: {
            Text("This will remove the message for everyone.")
        }
    }
    
    @ViewBuilder
    private var messageBubble: some View {
        Group {
            switch message.type {
            case .text:
                textBubble
            case .image:
                imageBubble
            case .video:
                // Placeholder for Video - using image bubble style for now
               imageBubble
            case .file:
                // Placeholder for File
                textBubble
            }
        }
    }
    
    private var textBubble: some View {
        Text(message.content)
            .font(.system(size: 16))
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(bubbleBackground)
            .foregroundColor(isCurrentUser ? .white : .primary)
    }
    
    private var imageBubble: some View {
        // Simple image bubble
        ZStack {
            if let imageUrl = message.mediaUrl {
                AsyncImage(url: URL(string: imageUrl)) { image in
                    image.resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                     Rectangle().fill(Color.gray.opacity(0.2))
                        .overlay(ProgressView())
                }
            } else {
                Rectangle().fill(Color.gray.opacity(0.2))
                    .overlay(Image(systemName: "photo").foregroundStyle(.gray))
            }
        }
        .frame(width: 200, height: 260)
        .background(bubbleBackground)
        .cornerRadius(18)
    }
    
    @ViewBuilder
    private var bubbleBackground: some View {
        if isCurrentUser {
            LinearGradient(colors: [.thriveOrange, .red], startPoint: .topLeading, endPoint: .bottomTrailing)
        } else {
            Color(uiColor: .systemGray6)
        }
    }
}

struct BubbleShape: Shape {
    let isCurrentUser: Bool
    
    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: [.topLeft, .topRight, .bottomLeft, .bottomRight],
            cornerRadii: CGSize(width: 22, height: 22)
        )
        return Path(path.cgPath)
    }
}
