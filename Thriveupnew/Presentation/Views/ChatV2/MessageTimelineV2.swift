import SwiftUI

struct MessageTimelineV2: View {
    @ObservedObject var viewModel: ChatViewModel
    let currentUserId: String
    let displayAvatarUrl: String?
    let displayName: String

    @Binding var pendingScrollMessageId: String?
    @Binding var highlightedMessageId: String?
    @Binding var showJumpToBottom: Bool
    @State private var scrollViewportHeight: CGFloat = 0
    @State private var isNearBottom = true

    var onEdit: (ChatMessage) -> Void

    var body: some View {
        ScrollViewReader { proxy in
            ZStack {
                GeometryReader { viewport in
                    ScrollView {
                        LazyVStack(spacing: 6) {
                            ForEach(Array(viewModel.messages.enumerated()), id: \.element.id) { index, message in
                                if shouldShowDateHeader(at: index) {
                                    dateHeader(for: message.timestamp)
                                }

                                MessageBubbleV2(
                                    message: message,
                                    isCurrentUser: message.senderId == currentUserId,
                                    senderAvatarUrl: message.senderImageURL ?? displayAvatarUrl,
                                    senderDisplayName: senderLabel(for: message),
                                    replySenderName: resolvedReplySenderName(for: message, referenced: referencedMessage(for: message)),
                                    replyPreviewText: replyPreviewText(for: message, referenced: referencedMessage(for: message)),
                                    isHighlighted: highlightedMessageId == message.id,
                                    bubblePosition: bubblePosition(at: index),
                                    canDeleteForEveryone: message.senderId == currentUserId || viewModel.isGroupAdmin,
                                    imageGalleryContexts: imageGalleryContexts,
                                    videoGalleryContexts: videoGalleryContexts,
                                    onTapReplyPreview: {
                                        guard let replyId = message.replyToMessageId else { return }
                                        pendingScrollMessageId = replyId
                                    },
                                    onReply: { viewModel.reply(to: message) },
                                    onReact: { emoji in Task { await viewModel.react(to: message, emoji: emoji) } },
                                    onDeleteForMe: { Task { await viewModel.deleteMessageForMe(message) } },
                                    onDeleteForEveryone: { Task { await viewModel.deleteMessageForEveryone(message) } },
                                    onEdit: { onEdit(message) }
                                )
                                .id(message.id)
                            }

                            if viewModel.otherUserTyping {
                                typingRow
                            }

                            Color.clear
                                .frame(height: 2)
                                .background(
                                    GeometryReader { geo in
                                        Color.clear.preference(
                                            key: BottomAnchorMinYPreferenceKey.self,
                                            value: geo.frame(in: .named("messageTimelineScroll")).minY
                                        )
                                    }
                                )
                                .id("bottom-anchor")
                        }
                        .padding(.top, 10)
                        .padding(.bottom, 0)
                    }
                    .coordinateSpace(name: "messageTimelineScroll")
                    .scrollDismissesKeyboard(.interactively)
                    .onAppear {
                        scrollViewportHeight = viewport.size.height
                        showJumpToBottom = false
                        proxy.scrollTo("bottom-anchor", anchor: .bottom)
                    }
                    .onChange(of: viewport.size.height) { newHeight in
                        scrollViewportHeight = newHeight
                    }
                    .onPreferenceChange(BottomAnchorMinYPreferenceKey.self) { minY in
                        // Bottom-anchor minY sits near the viewport height when fully scrolled down.
                        // Use a tolerant threshold to avoid sticky false positives for the jump button.
                        let isAtBottom = minY <= (scrollViewportHeight + 20)
                        isNearBottom = isAtBottom
                        if isAtBottom {
                            showJumpToBottom = false
                        } else if viewModel.messages.count > 8 {
                            showJumpToBottom = true
                        }
                    }
                    .onChange(of: viewModel.messages.count) { _ in
                        guard let lastMessage = viewModel.messages.last else { return }
                        let shouldAutoScroll = isNearBottom || lastMessage.senderId == currentUserId
                        guard shouldAutoScroll else {
                            if viewModel.messages.count > 8 {
                                showJumpToBottom = true
                            }
                            return
                        }
                        withAnimation(.easeOut(duration: 0.15)) {
                            proxy.scrollTo("bottom-anchor", anchor: .bottom)
                        }
                        showJumpToBottom = false
                    }
                    .onChange(of: pendingScrollMessageId) { messageId in
                        guard let messageId else { return }
                        withAnimation(.easeOut(duration: 0.22)) {
                            proxy.scrollTo(messageId, anchor: .center)
                        }
                        highlightedMessageId = messageId
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                            withAnimation(.easeOut(duration: 0.2)) {
                                highlightedMessageId = nil
                            }
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                            pendingScrollMessageId = nil
                        }
                    }
                }

                if showJumpToBottom && !viewModel.messages.isEmpty {
                    VStack {
                        Spacer()
                        HStack {
                            Spacer()
                            Button {
                                withAnimation(.easeOut(duration: 0.2)) {
                                    proxy.scrollTo("bottom-anchor", anchor: .bottom)
                                    showJumpToBottom = false
                                }
                            } label: {
                                Image(systemName: "chevron.down")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 38, height: 38)
                                    .background(ChatTheme.Color.fabBackground)
                                    .clipShape(Circle())
                                    .shadow(color: .black.opacity(0.12), radius: 10, y: 4)
                            }
                            .padding(.trailing, 16)
                            .padding(.bottom, 8)
                        }
                    }
                    .transition(.opacity)
                }
            }
        }
    }

    private func senderLabel(for message: ChatMessage) -> String? {
        guard viewModel.chat?.type == "group", message.senderId != currentUserId else { return nil }
        return message.senderName
    }

    private func referencedMessage(for message: ChatMessage) -> ChatMessage? {
        guard let replyId = message.replyToMessageId else { return nil }
        return viewModel.messages.first(where: { $0.id == replyId })
    }

    private func replyPreviewText(for source: ChatMessage, referenced: ChatMessage?) -> String {
        if let referenced {
            if referenced.deletedForEveryone { return "This message was deleted" }
            switch referenced.type {
            case .text:
                return referenced.content.isEmpty ? "Message" : referenced.content
            case .image:
                return "Photo"
            case .video:
                return "Video"
            case .file:
                return "Document"
            case .audio:
                return "Audio message"
            }
        }

        if let snap = source.replyToContent, !snap.isEmpty {
            return snap
        }

        return "Original message unavailable"
    }

    private func resolvedReplySenderName(for source: ChatMessage, referenced: ChatMessage?) -> String {
        if let referenced {
            if let resolved = resolveName(for: referenced.senderId, preferred: referenced.senderName) {
                return resolved
            }
        }

        let stored = (source.replyToSenderName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !stored.isEmpty,
           stored.caseInsensitiveCompare("unknown") != .orderedSame,
           stored.caseInsensitiveCompare("unknown sender") != .orderedSame {
            return stored
        }

        if viewModel.chat?.type == "direct" {
            return source.senderId == currentUserId ? displayName : "You"
        }

        if let replyId = source.replyToMessageId,
           let referenced = viewModel.messages.first(where: { $0.id == replyId }),
           let resolved = resolveName(for: referenced.senderId, preferred: referenced.senderName) {
            return resolved
        }

        return "Member"
    }

    private func resolveName(for senderId: String, preferred: String? = nil) -> String? {
        guard !senderId.isEmpty else { return nil }
        if senderId == currentUserId {
            return "You"
        }
        let preferredName = (preferred ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !preferredName.isEmpty {
            return preferredName
        }
        if let chat = viewModel.chat,
           let index = chat.participantIds.firstIndex(of: senderId),
           index < chat.participantNames.count {
            let fromChat = chat.participantNames[index].trimmingCharacters(in: .whitespacesAndNewlines)
            if !fromChat.isEmpty {
                return fromChat
            }
        }
        if let match = viewModel.messages.first(where: {
            $0.senderId == senderId &&
            !$0.senderName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }) {
            return match.senderName.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if viewModel.chat?.type == "direct" {
            return displayName
        }
        return nil
    }

    private func previewForReferenced(_ message: ChatMessage) -> String {
        switch message.type {
        case .text:
            return message.content.isEmpty ? "Message" : message.content
        case .image:
            return "Photo"
        case .video:
            return "Video"
        case .file:
            return "Document"
        case .audio:
            return "Audio message"
        }
    }

    private var imageGalleryContexts: [AttachmentPreviewContext] {
        viewModel.messages.compactMap { message in
            guard message.type == .image else { return nil }
            return AttachmentPreviewContext(message: message)
        }
    }

    private var videoGalleryContexts: [AttachmentPreviewContext] {
        viewModel.messages.compactMap { message in
            guard message.type == .video else { return nil }
            return AttachmentPreviewContext(message: message)
        }
    }

    private func bubblePosition(at index: Int) -> BubblePositionInRun {
        guard viewModel.messages.indices.contains(index) else { return .single }
        let current = viewModel.messages[index]
        let hasPreviousInRun = index > 0 && isSameRun(viewModel.messages[index - 1], current)
        let hasNextInRun = index < viewModel.messages.count - 1 && isSameRun(current, viewModel.messages[index + 1])

        switch (hasPreviousInRun, hasNextInRun) {
        case (false, false):
            return .single
        case (false, true):
            return .leading
        case (true, true):
            return .middle
        case (true, false):
            return .trailing
        }
    }

    private func isSameRun(_ lhs: ChatMessage, _ rhs: ChatMessage) -> Bool {
        guard lhs.senderId == rhs.senderId else { return false }
        return abs(lhs.timestamp.timeIntervalSince(rhs.timestamp)) < 300
    }

    private func shouldShowDateHeader(at index: Int) -> Bool {
        guard viewModel.messages.indices.contains(index) else { return false }
        if index == 0 { return true }
        return !Calendar.current.isDate(
            viewModel.messages[index].timestamp,
            inSameDayAs: viewModel.messages[index - 1].timestamp
        )
    }

    private func dateHeader(for date: Date) -> some View {
        Text(date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))
            .font(ChatTheme.Typography.metaCompact)
            .foregroundStyle(ChatTheme.Color.textSecondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                Capsule(style: .continuous)
                    .fill(ChatTheme.Color.dateChipBackground)
                    .overlay(
                        Capsule(style: .continuous)
                            .stroke(ChatTheme.Color.separator, lineWidth: 1)
                    )
            )
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .accessibilityLabel(date.formatted(date: .complete, time: .omitted))
    }

    private var typingRow: some View {
        HStack(alignment: .bottom, spacing: 8) {
            Circle()
                .fill(ChatTheme.Color.surface)
                .frame(width: 28, height: 28)
                .overlay(
                    Image(systemName: "person.fill")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(ChatTheme.Color.textSecondary)
                )

            HStack(spacing: 4) {
                Circle().frame(width: 6, height: 6)
                Circle().frame(width: 6, height: 6)
                Circle().frame(width: 6, height: 6)
            }
            .foregroundStyle(ChatTheme.Color.textSecondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(ChatTheme.Color.surface)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

            Spacer(minLength: 32)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 4)
        .accessibilityLabel("\(displayName) is typing")
    }
}

private struct BottomAnchorMinYPreferenceKey: PreferenceKey {
    static var defaultValue: CGFloat = .infinity
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}
