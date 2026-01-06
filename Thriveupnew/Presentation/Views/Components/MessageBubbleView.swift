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
    let canDelete: Bool // New permission flag
    let onDelete: () -> Void
    
    @State private var showDeleteAlert = false
    
    init(message: ChatMessage, isCurrentUser: Bool, senderAvatarUrl: String?, canDelete: Bool = false, onDelete: @escaping () -> Void) {
        self.message = message
        self.isCurrentUser = isCurrentUser
        self.senderAvatarUrl = senderAvatarUrl
        self.canDelete = canDelete // Default handled in call if needed, but struct member init requires it or custom init
        self.onDelete = onDelete
    }
    
    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            
            // Incoming: Avatar
            if !isCurrentUser {
                if let avatarUrl = senderAvatarUrl, let url = URL(string: avatarUrl) {
                    CachedAsyncImage(url: url) { image in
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
            if isCurrentUser || canDelete {
                Button(role: .destructive) {
                    showDeleteAlert = true
                } label: {
                    Label(isCurrentUser ? "Unsend" : "Delete", systemImage: "trash")
                }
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
                videoBubble
            case .file:
                fileBubble
            case .audio:
                audioBubble
            }
        }
    }
    

    
    private var imageBubble: some View {
        ZStack {
            if let imageUrl = message.mediaUrl {
                CachedAsyncImage(url: URL(string: imageUrl)) { image in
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
        .frame(width: 220, height: 280)
        .background(bubbleBackground)
        .cornerRadius(18)
    }
    
    private var videoBubble: some View {
        ZStack {
            // Background Thumbnail (using mediaUrl if available)
            if let videoUrl = message.mediaUrl {
                // In a real app, we'd generate a thumbnail. For now, using a placeholder gradient
               Rectangle()
                    .fill(LinearGradient(colors: [.black, .gray], startPoint: .topLeading, endPoint: .bottomTrailing))
            } else {
                Rectangle().fill(Color.black.opacity(0.8))
            }
            
            // Play Button Overlay
            Circle()
                .fill(.ultraThinMaterial)
                .frame(width: 50, height: 50)
                .overlay(
                    Image(systemName: "play.fill")
                        .font(.title2)
                        .foregroundStyle(.white)
                        .offset(x: 2)
                )
        }
        .frame(width: 220, height: 280)
        .background(bubbleBackground)
        .cornerRadius(18)
        .overlay(
            VStack {
                Spacer()
                HStack {
                    Image(systemName: "video.fill")
                        .font(.caption)
                    Text("Video")
                        .font(.caption)
                    Spacer()
                }
                .padding(8)
                .foregroundStyle(.white)
                .background(Color.black.opacity(0.4))
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }
    
    private var fileBubble: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(isCurrentUser ? Color.white.opacity(0.2) : Color.blue.opacity(0.1))
                    .frame(width: 40, height: 40)
                
                Image(systemName: "doc.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(isCurrentUser ? .white : .blue)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(message.content.isEmpty ? "Attachment" : message.content)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(isCurrentUser ? .white : .primary)
                    .lineLimit(1)
                
                Text(message.mediaUrl?.components(separatedBy: ".").last?.uppercased() ?? "FILE")
                    .font(.caption)
                    .foregroundStyle(isCurrentUser ? .white.opacity(0.8) : .secondary)
            }
        }
        .padding(12)
        .frame(width: 200)
        .background(bubbleBackground)
        .cornerRadius(18)
    }
    
    private var audioBubble: some View {
        AudioMessageView(
            urlString: message.mediaUrl,
            isCurrentUser: isCurrentUser
        )
        .shadow(color: isCurrentUser ? .thriveOrange.opacity(0.3) : .clear, radius: 4)
    }
    
    @ViewBuilder
    private var bubbleBackground: some View {
        if isCurrentUser {
            Color.green // Standard iMessage Green
        } else {
            Color(uiColor: .systemGray5) // Standard Gray for received
        }
    }
    
    // Private view for text bubble to simplify body
    private var textBubble: some View {
        Text(message.content)
            .font(.system(size: 17)) // Standard iOS size
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(bubbleBackground)
            .foregroundColor(isCurrentUser ? .white : .primary)
            // Apply tail shape directly here if using clipShape, or use background
    }
}

// MARK: - iMessage Bubble Shape
// MARK: - iMessage Bubble Shape
struct BubbleShape: Shape {
    let isCurrentUser: Bool
    
    func path(in rect: CGRect) -> Path {
        return isCurrentUser ? getRightBubblePath(in: rect) : getLeftBubblePath(in: rect)
    }
    
    private func getLeftBubblePath(in rect: CGRect) -> Path {
        let width = rect.width
        let height = rect.height
        let path = Path { p in
            p.move(to: CGPoint(x: 25, y: height))
            p.addLine(to: CGPoint(x: width - 20, y: height))
            p.addCurve(to: CGPoint(x: width, y: height - 20),
                       control1: CGPoint(x: width - 8, y: height),
                       control2: CGPoint(x: width, y: height - 8))
            p.addLine(to: CGPoint(x: width, y: 20))
            p.addCurve(to: CGPoint(x: width - 20, y: 0),
                       control1: CGPoint(x: width, y: 8),
                       control2: CGPoint(x: width - 8, y: 0))
            p.addLine(to: CGPoint(x: 21, y: 0))
            p.addCurve(to: CGPoint(x: 4, y: 20),
                       control1: CGPoint(x: 12, y: 0),
                       control2: CGPoint(x: 4, y: 8))
            p.addLine(to: CGPoint(x: 4, y: height - 11))
            p.addCurve(to: CGPoint(x: 0, y: height),
                       control1: CGPoint(x: 4, y: height - 1),
                       control2: CGPoint(x: 0, y: height))
            p.addLine(to: CGPoint(x: -0.05, y: height - 0.01))
            p.addCurve(to: CGPoint(x: 11.0, y: height - 4.0),
                       control1: CGPoint(x: 4.0, y: height + 0.5),
                       control2: CGPoint(x: 8, y: height - 1))
            p.addCurve(to: CGPoint(x: 25, y: height),
                       control1: CGPoint(x: 16, y: height),
                       control2: CGPoint(x: 20, y: height))
            
        }
        return path
    }
    
    private func getRightBubblePath(in rect: CGRect) -> Path {
        let width = rect.width
        let height = rect.height
        let path = Path { p in
            p.move(to: CGPoint(x: 25, y: height))
            p.addLine(to: CGPoint(x:  20, y: height))
            p.addCurve(to: CGPoint(x: 0, y: height - 20),
                       control1: CGPoint(x: 8, y: height),
                       control2: CGPoint(x: 0, y: height - 8))
            p.addLine(to: CGPoint(x: 0, y: 20))
            p.addCurve(to: CGPoint(x: 20, y: 0),
                       control1: CGPoint(x: 0, y: 8),
                       control2: CGPoint(x: 8, y: 0))
            p.addLine(to: CGPoint(x: width - 21, y: 0))
            p.addCurve(to: CGPoint(x: width - 4, y: 20),
                       control1: CGPoint(x: width - 12, y: 0),
                       control2: CGPoint(x: width - 4, y: 8))
            p.addLine(to: CGPoint(x: width - 4, y: height - 11))
            p.addCurve(to: CGPoint(x: width, y: height),
                       control1: CGPoint(x: width - 4, y: height - 1),
                       control2: CGPoint(x: width, y: height))
            p.addLine(to: CGPoint(x: width + 0.05, y: height - 0.01))
            p.addCurve(to: CGPoint(x: width - 11, y: height - 4),
                       control1: CGPoint(x: width - 4, y: height + 0.5),
                       control2: CGPoint(x: width - 8, y: height - 1))
            p.addCurve(to: CGPoint(x: width - 25, y: height),
                       control1: CGPoint(x: width - 16, y: height),
                       control2: CGPoint(x: width - 20, y: height))
            
        }
        return path
    }
}
