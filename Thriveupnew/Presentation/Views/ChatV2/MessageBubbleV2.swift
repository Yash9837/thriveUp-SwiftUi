import SwiftUI
import AVFoundation
import UIKit
import MapKit

struct MessageBubbleV2: View {
    let message: ChatMessage
    let isCurrentUser: Bool
    let senderAvatarUrl: String?
    let senderDisplayName: String?
    let replySenderName: String?
    let replyPreviewText: String?
    let isHighlighted: Bool
    let bubblePosition: BubblePositionInRun
    let canDeleteForEveryone: Bool
    let imageGalleryContexts: [AttachmentPreviewContext]
    let videoGalleryContexts: [AttachmentPreviewContext]

    let onTapReplyPreview: (() -> Void)?
    let onReply: (() -> Void)?
    let onReact: ((String?) -> Void)?
    let onDeleteForMe: (() -> Void)?
    let onDeleteForEveryone: (() -> Void)?
    let onEdit: (() -> Void)?

    private let reactionsPalette = ["👍", "❤️", "😂", "😮", "🙏", "🔥"]
    @State private var audioPlayer: AVPlayer?
    @State private var isAudioPlaying = false
    @State private var currentAudioURL: String?
    @State private var audioDurationText: String?
    @State private var selectedPreviewContext: AttachmentPreviewContext?
    @GestureState private var swipeTranslation: CGFloat = 0
    @State private var didTriggerSwipeReply = false

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            if isCurrentUser {
                Spacer(minLength: 56)

                bubbleStack
            } else {
                avatar
                bubbleStack
                Spacer(minLength: 28)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, bubblePosition == .middle ? 3 : 4)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(isHighlighted ? ChatTheme.Color.accent.opacity(0.12) : .clear)
                .padding(.horizontal, 6)
        )
        .contextMenu {
            if let onReply {
                Button {
                    onReply()
                } label: {
                    Label("Reply", systemImage: "arrowshape.turn.up.left")
                }
            }

            if let onReact {
                Menu {
                    ForEach(reactionsPalette, id: \.self) { emoji in
                        Button(emoji) {
                            onReact(emoji)
                        }
                    }
                    Button("Remove reaction") {
                        onReact(nil)
                    }
                } label: {
                    Label("React", systemImage: "face.smiling")
                }
            }

            if isCurrentUser, message.type == .text, !message.deletedForEveryone, let onEdit {
                Button {
                    onEdit()
                } label: {
                    Label("Edit", systemImage: "pencil")
                }
            }

            if let onDeleteForMe {
                Button(role: .destructive) {
                    onDeleteForMe()
                } label: {
                    Label("Delete for me", systemImage: "trash")
                }
            }

            if canDeleteForEveryone, let onDeleteForEveryone {
                Button(role: .destructive) {
                    onDeleteForEveryone()
                } label: {
                    Label("Delete for everyone", systemImage: "trash.fill")
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityText)
        .simultaneousGesture(replySwipeGesture)
        .onReceive(NotificationCenter.default.publisher(for: .AVPlayerItemDidPlayToEndTime)) { notification in
            guard let currentItem = audioPlayer?.currentItem else { return }
            guard let endedItem = notification.object as? AVPlayerItem, endedItem == currentItem else { return }
            isAudioPlaying = false
            currentItem.seek(to: .zero, completionHandler: nil)
        }
        .onDisappear {
            audioPlayer?.pause()
            isAudioPlaying = false
        }
        .fullScreenCover(item: $selectedPreviewContext) { context in
            NavigationStack {
                AttachmentPreviewScreen(context: context)
            }
        }
    }

    private var bubbleStack: some View {
        VStack(alignment: isCurrentUser ? .trailing : .leading, spacing: 4) {
            if let senderDisplayName, !senderDisplayName.isEmpty {
                Text(senderDisplayName)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(ChatTheme.Color.accent)
                    .lineLimit(1)
            }

            if message.replyToMessageId != nil {
                replyReference
            }

            messageCard

            if !message.reactions.isEmpty {
                reactionsStrip
            }
        }
        .fixedSize(horizontal: true, vertical: false)
        .offset(x: constrainedSwipeOffset)
        .overlay(alignment: isCurrentUser ? .leading : .trailing) {
            if swipeReplyProgress > 0.2 {
                Image(systemName: "arrowshape.turn.up.left.fill")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(ChatTheme.Color.accent)
                    .frame(width: 24, height: 24)
                    .background(ChatTheme.Color.surface)
                    .clipShape(Circle())
                    .overlay(
                        Circle().stroke(ChatTheme.Color.separator, lineWidth: 1)
                    )
                    .opacity(swipeReplyProgress)
                    .scaleEffect(0.9 + (0.1 * swipeReplyProgress))
                    .offset(x: isCurrentUser ? -10 : 10)
            }
        }
    }

    private var constrainedSwipeOffset: CGFloat {
        if isCurrentUser {
            return max(-36, min(0, swipeTranslation))
        }
        return min(36, max(0, swipeTranslation))
    }

    private var swipeReplyProgress: CGFloat {
        min(1, abs(constrainedSwipeOffset) / 30)
    }

    private var replySwipeGesture: some Gesture {
        DragGesture(minimumDistance: 12, coordinateSpace: .local)
            .updating($swipeTranslation) { value, state, _ in
                guard abs(value.translation.width) > abs(value.translation.height) else {
                    state = 0
                    return
                }
                state = value.translation.width
            }
            .onChanged { value in
                guard !didTriggerSwipeReply else { return }
                guard abs(value.translation.width) > abs(value.translation.height) else { return }
                if shouldTriggerReply(for: value.translation.width) {
                    didTriggerSwipeReply = true
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    onReply?()
                }
            }
            .onEnded { _ in
                didTriggerSwipeReply = false
            }
    }

    private func shouldTriggerReply(for translation: CGFloat) -> Bool {
        let threshold: CGFloat = 52
        if isCurrentUser {
            return translation <= -threshold
        }
        return translation >= threshold
    }

    private var avatar: some View {
        Group {
            if let senderAvatarUrl, let url = URL(string: senderAvatarUrl) {
                CachedAsyncImage(url: url) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    Circle().fill(ChatTheme.Color.surface)
                }
            } else {
                Circle()
                    .fill(ChatTheme.Color.surface)
                    .overlay(
                        Image(systemName: "person.fill")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(ChatTheme.Color.textSecondary)
                    )
            }
        }
        .frame(width: 28, height: 28)
        .clipShape(Circle())
        .opacity(bubblePosition == .middle || bubblePosition == .leading ? 0.0 : 1.0)
    }

    private var replyReference: some View {
        Button {
            onTapReplyPreview?()
        } label: {
            HStack(alignment: .top, spacing: 8) {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(ChatTheme.Color.accent)
                    .frame(width: 3)

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 4) {
                        Image(systemName: "arrowshape.turn.up.left.fill")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(ChatTheme.Color.accent)
                        Text(resolvedReplySenderName)
                            .font(ChatTheme.Typography.metaCompact.weight(.semibold))
                            .foregroundStyle(ChatTheme.Color.accent)
                            .lineLimit(1)
                    }

                    Text(replyPreviewText ?? "Tap to view")
                        .font(ChatTheme.Typography.caption)
                        .foregroundStyle(ChatTheme.Color.textSecondary)
                        .lineLimit(2)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .fixedSize(horizontal: false, vertical: false)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isCurrentUser ? ChatTheme.Color.surface.opacity(0.72) : ChatTheme.Color.elevatedSurface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(ChatTheme.Color.separator.opacity(0.9), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }

    private var resolvedReplySenderName: String {
        let cleaned = (replySenderName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return cleaned.isEmpty ? "Member" : cleaned
    }

    private var messageCard: some View {
        VStack(alignment: isCurrentUser ? .trailing : .leading, spacing: 8) {
            switch message.type {
            case .text:
                if let location = locationContext {
                    locationPreview(location)
                } else if let link = linkContext {
                    Button {
                        selectedPreviewContext = link
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Label("Shared link", systemImage: "link")
                                .font(ChatTheme.Typography.captionStrong)
                                .foregroundStyle(ChatTheme.Color.textPrimary)
                            Text(link.remoteURL ?? message.content)
                                .font(ChatTheme.Typography.metaCompact)
                                .foregroundStyle(ChatTheme.Color.accent)
                                .lineLimit(2)
                        }
                        .frame(maxWidth: maxTextWidth, alignment: .leading)
                    }
                    .buttonStyle(.plain)
                } else {
                    textBody
                }
            case .image:
                mediaPreview(icon: "photo")
            case .video:
                mediaPreview(icon: "video")
            case .file:
                filePreview
            case .audio:
                audioPreview
            }

            if shouldShowReceivingState {
                HStack(spacing: 6) {
                    ProgressView()
                        .scaleEffect(0.72)
                    Text("Receiving attachment…")
                        .font(ChatTheme.Typography.metaCompact)
                        .foregroundStyle(ChatTheme.Color.textSecondary)
                }
            }

            messageMetaFooter
                .padding(.top, 2)
                .padding(.bottom, 1)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .fixedSize(horizontal: false, vertical: true)
        .contentShape(bubbleShape)
        .background(
            bubbleShape
                .fill(bubbleFillStyle)
        )
        .overlay(
            bubbleShape
                .fill(.white.opacity(isCurrentUser ? 0.08 : 0.22))
                .mask(
                    LinearGradient(
                        colors: [.white, .clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
        )
        .overlay(
            bubbleShape
                .stroke(bubbleStrokeColor, lineWidth: isCurrentUser ? 0.6 : 1)
        )
        .clipShape(bubbleShape)
        .shadow(
            color: .black.opacity(isCurrentUser ? 0.08 : 0.06),
            radius: isCurrentUser ? 6 : 4,
            x: 0,
            y: 2
        )
        .contentShape(bubbleShape)
        .onTapGesture {
            guard let context = tapOpenContext else { return }
            selectedPreviewContext = context
        }
    }

    private var messageMetaFooter: some View {
        HStack(spacing: 5) {
            if message.isEdited {
                Text("edited")
                    .font(ChatTheme.Typography.metaCompact)
                    .foregroundStyle(ChatTheme.Color.textSecondary)
            }
            Text(message.formattedTime())
                .font(ChatTheme.Typography.metaCompact)
                .foregroundStyle(ChatTheme.Color.textSecondary)
            if isCurrentUser {
                Image(systemName: deliveryIcon)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(deliveryColor)
            }
        }
    }

    private func mediaPreview(icon: String) -> some View {
        Button {
            if let context = AttachmentPreviewContext(message: message) {
                selectedPreviewContext = galleryWrappedContext(for: context)
            }
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                if let mediaUrl = message.mediaUrl, let url = URL(string: mediaUrl) {
                    CachedAsyncImage(url: url) { image in
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    } placeholder: {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(ChatTheme.Color.elevatedSurface)
                            .overlay(ProgressView())
                    }
                    .frame(width: attachmentMaxWidth)
                    .frame(height: 172)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                } else {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(ChatTheme.Color.elevatedSurface)
                        .frame(width: attachmentMaxWidth)
                        .frame(height: 140)
                        .overlay(
                            Image(systemName: icon)
                                .font(.system(size: 22, weight: .semibold))
                                .foregroundStyle(ChatTheme.Color.textSecondary)
                        )
                }

                if !message.content.isEmpty {
                    Text(message.content)
                        .font(ChatTheme.Typography.caption)
                        .foregroundStyle(ChatTheme.Color.textPrimary)
                }
            }
        }
        .buttonStyle(.plain)
        .fixedSize(horizontal: true, vertical: false)
    }

    private func locationPreview(_ location: AttachmentPreviewContext) -> some View {
        Button {
            selectedPreviewContext = location
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                LocationSnapshotThumbnail(latitude: location.latitude, longitude: location.longitude)
                    .frame(width: attachmentMaxWidth)
                    .frame(height: 120)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                Label("Shared location", systemImage: "mappin.and.ellipse")
                    .font(ChatTheme.Typography.captionStrong)
                    .foregroundStyle(ChatTheme.Color.textPrimary)

                if let address = location.address, !address.isEmpty {
                    Text(address)
                        .font(ChatTheme.Typography.metaCompact)
                        .foregroundStyle(ChatTheme.Color.textSecondary)
                }

                if let expiresAt = location.liveLocationExpiresAt {
                    let isActive = expiresAt > Date()
                    Label(
                        isActive ? "Live location active" : "Live location ended",
                        systemImage: isActive ? "location.fill" : "location.slash"
                    )
                    .font(ChatTheme.Typography.metaCompact)
                    .foregroundStyle(isActive ? ChatTheme.Color.accent : ChatTheme.Color.textSecondary)
                }
            }
            .frame(maxWidth: attachmentMaxWidth, alignment: .leading)
        }
        .buttonStyle(.plain)
        .fixedSize(horizontal: true, vertical: false)
    }

    private var locationContext: AttachmentPreviewContext? {
        guard let context = AttachmentPreviewContext(message: message), context.kind == .location else {
            return nil
        }
        return context
    }

    private var linkContext: AttachmentPreviewContext? {
        guard message.type == .text else { return nil }
        guard let context = AttachmentPreviewContext(message: message), context.kind == .link else {
            return nil
        }
        return context
    }

    private var openDocumentContext: AttachmentPreviewContext? {
        AttachmentPreviewContext(message: message)
    }

    private var filePreview: some View {
        Button {
            selectedPreviewContext = openDocumentContext
        } label: {
            HStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(ChatTheme.Color.elevatedSurface)
                    .frame(width: 36, height: 36)
                    .overlay(
                        Image(systemName: fileIconName)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(ChatTheme.Color.textSecondary)
                    )

                VStack(alignment: .leading, spacing: 2) {
                    Text(resolvedFileName)
                        .font(ChatTheme.Typography.captionStrong)
                        .foregroundStyle(ChatTheme.Color.textPrimary)
                        .lineLimit(2)

                    Text(fileMetadataText)
                        .font(ChatTheme.Typography.metaCompact)
                        .foregroundStyle(ChatTheme.Color.textSecondary)
                        .lineLimit(1)
                }

                if message.mediaUrl != nil {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(ChatTheme.Color.textSecondary)
                }
            }
            .frame(maxWidth: attachmentMaxWidth, alignment: .leading)
        }
        .buttonStyle(.plain)
        .fixedSize(horizontal: true, vertical: false)
    }

    private var audioPreview: some View {
        HStack(spacing: 10) {
            Button {
                toggleAudioPlayback()
            } label: {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(ChatTheme.Color.elevatedSurface)
                    .frame(width: 34, height: 34)
                    .overlay(
                        Image(systemName: isAudioPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(ChatTheme.Color.textSecondary)
                    )
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 2) {
                Text(message.content.isEmpty || message.content == "Sent an audio message" ? "Voice message" : message.content)
                    .font(ChatTheme.Typography.caption)
                    .foregroundStyle(ChatTheme.Color.textPrimary)
                    .lineLimit(2)
                Text(audioStatusText)
                    .font(ChatTheme.Typography.metaCompact)
                    .foregroundStyle(ChatTheme.Color.textSecondary)
            }

            if let openContext = tapOpenContext {
                Button {
                    selectedPreviewContext = openContext
                } label: {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(ChatTheme.Color.textSecondary)
                        .frame(width: 24, height: 24)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Open voice message viewer")
            }
        }
        .frame(maxWidth: attachmentMaxWidth, alignment: .leading)
        .fixedSize(horizontal: true, vertical: false)
        .task(id: message.mediaUrl ?? message.id) {
            await loadAudioDurationIfNeeded()
        }
    }

    private var reactionsStrip: some View {
        HStack(spacing: 5) {
            ForEach(Array(Set(message.reactions.values)).sorted(), id: \.self) { emoji in
                HStack(spacing: 3) {
                    Text(emoji)
                        .font(.system(size: 13))
                }
                .padding(.horizontal, 7)
                .padding(.vertical, 4)
                .background(
                    Capsule(style: .continuous)
                        .fill(ChatTheme.Color.surface.opacity(0.96))
                )
                .overlay(
                    Capsule(style: .continuous)
                        .stroke(ChatTheme.Color.separator.opacity(0.75), lineWidth: 0.8)
                )
            }
        }
    }

    private var bubbleShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
    }

    private var maxBubbleWidth: CGFloat {
        UIScreen.main.bounds.width * 0.80
    }

    private var maxTextWidth: CGFloat {
        maxBubbleWidth - 24
    }

    private var attachmentMaxWidth: CGFloat {
        min(maxTextWidth, UIScreen.main.bounds.width * 0.56)
    }

    @ViewBuilder
    private var textBody: some View {
        let textValue = message.deletedForEveryone ? "This message was deleted" : message.content
        let isShort = textValue.count <= 26 && !textValue.contains("\n")

        if isShort {
            Text(textValue)
                .font(ChatTheme.Typography.bodyCompact)
                .foregroundStyle(message.deletedForEveryone ? ChatTheme.Color.textSecondary : ChatTheme.Color.textPrimary)
                .fixedSize(horizontal: true, vertical: true)
                .textSelection(.enabled)
        } else {
            Text(textValue)
                .font(ChatTheme.Typography.bodyCompact)
                .foregroundStyle(message.deletedForEveryone ? ChatTheme.Color.textSecondary : ChatTheme.Color.textPrimary)
                .lineLimit(nil)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: maxTextWidth, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
        }
    }

    private var tapOpenContext: AttachmentPreviewContext? {
        guard let context = AttachmentPreviewContext(message: message) else { return nil }
        switch context.kind {
        case .image, .video, .file, .location, .link:
            return galleryWrappedContext(for: context)
        case .audio:
            return context.remoteURL == nil ? nil : context
        }
    }

    private var shouldShowReceivingState: Bool {
        guard !isCurrentUser else { return false }
        guard message.type != .text else { return false }
        let age = Date().timeIntervalSince(message.timestamp)
        return age >= 0 && age <= 3.2
    }

    private func galleryWrappedContext(for context: AttachmentPreviewContext) -> AttachmentPreviewContext {
        if context.kind == .image,
           let index = imageGalleryContexts.firstIndex(where: { $0.id == context.id }) {
            return context.withCollection(imageGalleryContexts, at: index)
        }
        if context.kind == .video,
           let index = videoGalleryContexts.firstIndex(where: { $0.id == context.id }) {
            return context.withCollection(videoGalleryContexts, at: index)
        }
        return context
    }

    private var bubbleFillStyle: AnyShapeStyle {
        if isCurrentUser {
            return AnyShapeStyle(
                LinearGradient(
                    colors: [
                        ChatTheme.Color.outgoingBubble,
                        ChatTheme.Color.outgoingBubble
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
        }
        return AnyShapeStyle(ChatTheme.Color.incomingBubble)
    }

    private var bubbleStrokeColor: Color {
        if isCurrentUser {
            return ChatTheme.Color.separator.opacity(0.35)
        }
        return ChatTheme.Color.separator.opacity(0.8)
    }

    private var resolvedFileName: String {
        let meta = (message.fileName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !meta.isEmpty { return meta }
        let fallback = message.content.trimmingCharacters(in: .whitespacesAndNewlines)
        if !fallback.isEmpty { return fallback }
        if let remoteURL = message.mediaUrl, let url = URL(string: remoteURL) {
            let name = url.lastPathComponent.trimmingCharacters(in: .whitespacesAndNewlines)
            if !name.isEmpty { return name }
        }
        return "Document"
    }

    private var fileIconName: String {
        let mime = (message.mimeType ?? "").lowercased()
        if mime.contains("pdf") { return "doc.richtext.fill" }
        if mime.contains("word") || mime.contains("officedocument.wordprocessingml") { return "doc.text.fill" }
        if mime.contains("presentation") { return "rectangle.on.rectangle.fill" }
        if mime.contains("sheet") || mime.contains("excel") { return "tablecells.fill" }
        if mime.contains("zip") || mime.contains("compressed") { return "archivebox.fill" }
        if mime.contains("image") { return "photo.fill" }
        if mime.contains("video") { return "video.fill" }
        if mime.contains("audio") { return "waveform" }
        return "doc.fill"
    }

    private var fileMetadataText: String {
        var parts: [String] = []
        if let mime = message.mimeType, !mime.isEmpty {
            parts.append(mime.replacingOccurrences(of: "application/", with: "").uppercased())
        } else {
            parts.append("File")
        }
        if let bytes = message.fileSizeBytes, bytes > 0 {
            parts.append(ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file))
        }
        return parts.joined(separator: " • ")
    }

    private var deliveryIcon: String {
        if shouldShowSendingClock {
            return "clock"
        }
        switch message.deliveryState {
        case .sent:
            return "checkmark.circle"
        case .delivered:
            return "checkmark.circle.fill"
        case .read:
            return "checkmark.circle.fill"
        }
    }

    private var deliveryColor: Color {
        message.deliveryState == .read ? ChatTheme.Color.readTick : ChatTheme.Color.textSecondary
    }

    private var shouldShowSendingClock: Bool {
        guard message.deliveryState == .sent else { return false }
        return Date().timeIntervalSince(message.timestamp) < 6
    }

    private var accessibilityText: String {
        var text = "\(isCurrentUser ? "You" : message.senderName), "
        if message.deletedForEveryone {
            text += "message deleted"
        } else {
            text += message.content
        }
        text += ", \(message.formattedTime())"
        if !message.reactions.isEmpty {
            text += ", \(message.reactions.count) reactions"
        }
        return text
    }

    private var audioStatusText: String {
        let base = isAudioPlaying ? "Playing" : "Audio"
        guard let audioDurationText, !audioDurationText.isEmpty else { return base }
        return "\(base) • \(audioDurationText)"
    }

    private func toggleAudioPlayback() {
        guard let mediaUrl = message.mediaUrl, let url = URL(string: mediaUrl) else { return }

        if audioPlayer == nil || currentAudioURL != mediaUrl {
            audioPlayer?.pause()
            audioPlayer = AVPlayer(url: url)
            currentAudioURL = mediaUrl
            isAudioPlaying = false
        }

        guard let audioPlayer else { return }
        if isAudioPlaying {
            audioPlayer.pause()
            isAudioPlaying = false
        } else {
            audioPlayer.play()
            isAudioPlaying = true
        }
    }

    private func loadAudioDurationIfNeeded() async {
        guard audioDurationText == nil else { return }
        guard let mediaUrl = message.mediaUrl, let url = URL(string: mediaUrl) else { return }

        let asset = AVURLAsset(url: url)
        do {
            let duration = try await asset.load(.duration)
            let seconds = max(0, Int(round(CMTimeGetSeconds(duration))))
            guard seconds > 0 else { return }
            let minutes = seconds / 60
            let remainder = seconds % 60
            let formatted = String(format: "%d:%02d", minutes, remainder)
            await MainActor.run {
                audioDurationText = formatted
            }
        } catch {
            // keep compact fallback status when duration probing fails
        }
    }
}

private struct LocationSnapshotThumbnail: View {
    let latitude: Double?
    let longitude: Double?

    @State private var snapshotImage: UIImage?

    var body: some View {
        Group {
            if let snapshotImage {
                Image(uiImage: snapshotImage)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(ChatTheme.Color.elevatedSurface)
                    Image(systemName: "map")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(ChatTheme.Color.textSecondary)
                }
            }
        }
        .task(id: "\(latitude ?? 0)-\(longitude ?? 0)") {
            await generateSnapshotIfNeeded()
        }
    }

    private func generateSnapshotIfNeeded() async {
        guard snapshotImage == nil, let latitude, let longitude else { return }
        let options = MKMapSnapshotter.Options()
        options.region = MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: latitude, longitude: longitude),
            span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
        )
        options.size = CGSize(width: 600, height: 280)
        options.scale = UIScreen.main.scale

        let snapshotter = MKMapSnapshotter(options: options)
        snapshotter.start { snapshot, _ in
            guard let snapshot else { return }
            Task { @MainActor in
                snapshotImage = snapshot.image
            }
        }
    }
}
