import SwiftUI
import UIKit

struct MessageBubbleView: View {
    let message: ChatMessage
    let isCurrentUser: Bool
    let senderAvatarUrl: String?
    let senderDisplayName: String?
    let senderRole: String?
    let isHighlighted: Bool
    let canDelete: Bool
    let onDelete: () -> Void
    let replySenderName: String?
    let replyPreviewText: String?
    let onTapReplyPreview: (() -> Void)?
    let onReply: (() -> Void)?
    let onReact: ((String?) -> Void)?
    let onDeleteForMe: (() -> Void)?
    let onDeleteForEveryone: (() -> Void)?
    let onEdit: (() -> Void)?
    let bubblePosition: BubblePositionInRun
    let canDeleteForEveryone: Bool

    @State private var dragOffsetX: CGFloat = 0
    @State private var didFireReplyHaptic = false
    @State private var didFireLongPressHaptic = false
    @State private var appearScale: CGFloat = 0.85
    @State private var appearOpacity: Double = 0.0

    init(
        message: ChatMessage,
        isCurrentUser: Bool,
        senderAvatarUrl: String?,
        senderDisplayName: String? = nil,
        senderRole: String? = nil,
        isHighlighted: Bool = false,
        canDelete: Bool = false,
        onDelete: @escaping () -> Void,
        replySenderName: String? = nil,
        replyPreviewText: String? = nil,
        onTapReplyPreview: (() -> Void)? = nil,
        onReply: (() -> Void)? = nil,
        onReact: ((String?) -> Void)? = nil,
        onDeleteForMe: (() -> Void)? = nil,
        onDeleteForEveryone: (() -> Void)? = nil,
        onEdit: (() -> Void)? = nil,
        bubblePosition: BubblePositionInRun = .single,
        canDeleteForEveryone: Bool = false
    ) {
        self.message = message
        self.isCurrentUser = isCurrentUser
        self.senderAvatarUrl = senderAvatarUrl
        self.senderDisplayName = senderDisplayName
        self.senderRole = senderRole
        self.isHighlighted = isHighlighted
        self.canDelete = canDelete
        self.onDelete = onDelete
        self.replySenderName = replySenderName
        self.replyPreviewText = replyPreviewText
        self.onTapReplyPreview = onTapReplyPreview
        self.onReply = onReply
        self.onReact = onReact
        self.onDeleteForMe = onDeleteForMe
        self.onDeleteForEveryone = onDeleteForEveryone
        self.onEdit = onEdit
        self.bubblePosition = bubblePosition
        self.canDeleteForEveryone = canDeleteForEveryone
    }

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            if !isCurrentUser {
                avatarView
            } else {
                Spacer(minLength: 44)
            }

            VStack(alignment: isCurrentUser ? .trailing : .leading, spacing: ChatTheme.Space.small) {
                if !isCurrentUser, let senderDisplayName, !senderDisplayName.isEmpty {
                    HStack(alignment: .center, spacing: 6) {
                        Text(senderDisplayName)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(ChatTheme.Color.accent)

                        if let role = senderRole {
                            Text(role)
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(ChatTheme.Color.accent)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(ChatTheme.Color.accent.opacity(0.12))
                                .clipShape(Capsule())
                        }
                    }
                    .padding(.leading, 2)
                }
                
                if message.replyToMessageId != nil {
                    replyPreview
                }
                
                bubbleContent
                    .layoutPriority(1)
                    .frame(maxWidth: maxBubbleWidth, alignment: isCurrentUser ? .trailing : .leading)
                    // Added fixedSize on horizontal axis ONLY to the wrapping views to force hugging
                    .fixedSize(horizontal: true, vertical: false)
                    .offset(x: dragOffsetX)

                if !message.reactions.isEmpty {
                    HStack(spacing: 4) {
                        ForEach(Array(Set(message.reactions.values)).sorted(), id: \.self) { emoji in
                            Text(emoji)
                                .font(.system(size: 14))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 4)
                                .background(ChatTheme.Color.elevatedSurface)
                                .clipShape(Capsule())
                                .shadow(color: .black.opacity(0.08), radius: 2, y: 1)
                        }
                    }
                    .offset(y: -8) // Overlaps the bubble exactly like iOS
                    .zIndex(1)
                }
            }

            if !isCurrentUser {
                Spacer(minLength: 44)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 3)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(isHighlighted ? ChatTheme.Color.accent.opacity(0.16) : .clear)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(isHighlighted ? ChatTheme.Color.accent.opacity(0.42) : .clear, lineWidth: 1)
                )
                .padding(.horizontal, 6)
        )
        .scaleEffect(isHighlighted ? 1.01 : 1.0)
        .animation(.easeInOut(duration: 0.18), value: isHighlighted)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
        .scaleEffect(appearScale, anchor: isCurrentUser ? .bottomTrailing : .bottomLeading)
        .opacity(appearOpacity)
        .onAppear {
            if isCurrentUser {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.65)) {
                    appearScale = 1.0
                    appearOpacity = 1.0
                }
            } else {
                withAnimation(.spring(response: 0.30, dampingFraction: 0.80)) {
                    appearScale = 1.0
                    appearOpacity = 1.0
                }
            }
        }
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.25)
                .onChanged { _ in
                    guard !didFireLongPressHaptic else { return }
                    UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
                    didFireLongPressHaptic = true
                }
                .onEnded { _ in
                    didFireLongPressHaptic = false
                }
        )
        .gesture(
            DragGesture(minimumDistance: 12)
                .onChanged { value in
                    guard onReply != nil else { return }
                    if abs(value.translation.height) > 30 { return }
                    let raw = max(0, value.translation.width)
                    let damped = raw < 60 ? raw : (60 + (raw - 60) * 0.4)
                    dragOffsetX = damped
                    if raw >= 80, !didFireReplyHaptic {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        didFireReplyHaptic = true
                    } else if raw < 80 {
                        didFireReplyHaptic = false
                    }
                }
                .onEnded { value in
                    guard onReply != nil else {
                        dragOffsetX = 0
                        didFireReplyHaptic = false
                        return
                    }
                    let shouldReply = value.translation.width >= 80 && abs(value.translation.height) < 30
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                        dragOffsetX = 0
                    }
                    didFireReplyHaptic = false
                    if shouldReply {
                        onReply?()
                    }
                }
        )
        .contextMenu {
            ForEach(messageActionItems) { item in
                if item.kind == .react {
                    Menu {
                        ForEach(reactionOptions, id: \.self) { emoji in
                            Button(emoji) {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                onReact?(emoji)
                            }
                        }
                        Button("Remove reaction") {
                            onReact?(nil)
                        }
                    } label: {
                        Label(item.title, systemImage: item.systemImage)
                    }
                } else {
                    Button(role: item.role) {
                        performAction(item.kind)
                    } label: {
                        Label(item.title, systemImage: item.systemImage)
                    }
                }
            }
        }
    }

    private var avatarView: some View {
        Group {
            if let avatarUrl = senderAvatarUrl, let url = URL(string: avatarUrl) {
                CachedAsyncImage(url: url) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    Circle().fill(ChatTheme.Color.surface)
                }
            } else {
                Circle().fill(ChatTheme.Color.surface)
                    .overlay(
                        Image(systemName: "person.fill")
                            .foregroundStyle(.secondary)
                    )
            }
        }
        .frame(width: 30, height: 30)
        .clipShape(Circle())
    }

    @ViewBuilder
    private var bubbleContent: some View {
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

    private var textBubble: some View {
        HStack(alignment: .bottom, spacing: 4) {
            Text(message.content)
                .font(.system(size: 16, weight: .regular))
                .foregroundStyle(isCurrentUser ? .white : .primary)
                .lineLimit(nil)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .layoutPriority(1)
            
            // Embedded Timestamp & Ticks Overlay
            HStack(spacing: 4) {
                if message.isEdited {
                    Text("edited")
                        .font(.system(size: 11, weight: .regular))
                        .foregroundStyle(isCurrentUser ? .white.opacity(0.7) : .secondary)
                }
                Text(message.formattedTime())
                    .font(.system(size: 11, weight: .regular))
                    .foregroundStyle(isCurrentUser ? .white.opacity(0.7) : .secondary)
                if isCurrentUser {
                    Image(systemName: deliveryIconName)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(deliveryIconColor)
                }
            }
            .padding(.bottom, -2) // Align to text bottom edge exactly
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(bubbleBackground)
        .clipShape(ChatBubbleShape(isCurrentUser: isCurrentUser, showsTail: bubblePosition.showsTail))
    }

    private var replyPreview: some View {
        Button {
            onTapReplyPreview?()
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(replySenderName ?? "Unknown sender")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(ChatTheme.Color.accent)
                Text(replyPreviewText ?? "Original message unavailable")
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: 230, alignment: .leading)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(
                        isCurrentUser
                        ? ChatTheme.Color.outgoingBubble.opacity(0.2)
                        : ChatTheme.Color.surface
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(ChatTheme.Color.separator.opacity(0.8), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }

    private var imageBubble: some View {
        ZStack(alignment: .bottomTrailing) {
            if let imageUrl = message.mediaUrl {
                CachedAsyncImage(url: URL(string: imageUrl)) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    Rectangle().fill(ChatTheme.Color.surface)
                        .overlay(ProgressView())
                }
            } else {
                Rectangle().fill(ChatTheme.Color.surface)
                    .overlay(Image(systemName: "photo").foregroundStyle(.secondary))
            }
            
            // Embedded Timestamp & Ticks Overlay
            HStack(spacing: 4) {
                Text(message.formattedTime())
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white)
                if isCurrentUser {
                    Image(systemName: deliveryIconName)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(deliveryIconColor)
                }
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
            .background(Color.black.opacity(0.4))
            .clipShape(Capsule())
            .padding(6)
        }
        .frame(width: 220, height: 260)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .padding(2)
        .background(bubbleBackground)
        .clipShape(ChatBubbleShape(isCurrentUser: isCurrentUser, showsTail: bubblePosition.showsTail))
    }

    private var videoBubble: some View {
        ZStack(alignment: .bottomTrailing) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.black.opacity(0.75))

                Image(systemName: "play.circle.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(.white)
            }
            
            // Embedded Timestamp & Ticks Overlay
            HStack(spacing: 4) {
                Text(message.formattedTime())
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white)
                if isCurrentUser {
                    Image(systemName: deliveryIconName)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(deliveryIconColor)
                }
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
            .background(Color.black.opacity(0.4))
            .clipShape(Capsule())
            .padding(6)
        }
        .frame(width: 220, height: 260)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .padding(2)
        .background(bubbleBackground)
        .clipShape(ChatBubbleShape(isCurrentUser: isCurrentUser, showsTail: bubblePosition.showsTail))
    }

    private var fileBubble: some View {
        VStack(alignment: .trailing, spacing: 2) {
            HStack(spacing: 10) {
                Image(systemName: "doc")
                    .font(.system(size: 18, weight: .semibold))
                    .frame(width: 34, height: 34)
                    .background(isCurrentUser ? Color.white.opacity(0.18) : ChatTheme.Color.surface)
                    .clipShape(Circle())
                    .foregroundStyle(isCurrentUser ? .white : .primary)

                VStack(alignment: .leading, spacing: 2) {
                    Text(message.content.isEmpty ? "Attachment" : message.content)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(isCurrentUser ? .white : .primary)
                        .lineLimit(1)

                    Text(message.mediaUrl?.components(separatedBy: ".").last?.uppercased() ?? "FILE")
                        .font(.system(size: 11, weight: .regular))
                        .foregroundStyle(isCurrentUser ? .white.opacity(0.8) : .secondary)
                }

                Spacer(minLength: 0)
            }
            
            // Embedded Timestamp & Ticks
            HStack(spacing: 4) {
                Text(message.formattedTime())
                    .font(.system(size: 11, weight: .regular))
                    .foregroundStyle(isCurrentUser ? .white.opacity(0.7) : .secondary)
                if isCurrentUser {
                    Image(systemName: deliveryIconName)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(deliveryIconColor)
                }
            }
        }
        .frame(width: 220)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(bubbleBackground)
        .clipShape(ChatBubbleShape(isCurrentUser: isCurrentUser, showsTail: bubblePosition.showsTail))
    }

    private var audioBubble: some View {
        AudioMessageView(
            urlString: message.mediaUrl,
            isCurrentUser: isCurrentUser
        )
    }

    @ViewBuilder
    private var bubbleBackground: some View {
        if isCurrentUser {
            ChatTheme.Color.outgoingBubble
        } else {
            ChatTheme.Color.incomingBubble
        }
    }

    private var accessibilityLabel: String {
        let senderText = isCurrentUser ? "You" : "Contact"
        let typeText: String
        switch message.type {
        case .text: typeText = "text message"
        case .image: typeText = "image message"
        case .video: typeText = "video message"
        case .file: typeText = "file message"
        case .audio: typeText = "audio message"
        }

        if message.type == .text {
            return "\(senderText), \(typeText), \(message.content), \(message.formattedTime())"
        }
        return "\(senderText), \(typeText), \(message.formattedTime())"
    }

    private var deliveryIconName: String {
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

    private var deliveryIconColor: Color {
        message.deliveryState == .read ? ChatTheme.Color.readTick : ChatTheme.Color.textSecondary
    }

    private var shouldShowSendingClock: Bool {
        guard message.deliveryState == .sent else { return false }
        return Date().timeIntervalSince(message.timestamp) < 6
    }

    private var reactionOptions: [String] {
        ["👍", "❤️", "😂", "😮", "😢", "🙏", "🎉"]
    }

    private var maxBubbleWidth: CGFloat {
        UIScreen.main.bounds.width * 0.80
    }

    private var messageActionItems: [ChatActionItem] {
        var actions: [ChatActionItem] = []
        if onReply != nil {
            actions.append(ChatActionItem(kind: .reply))
        }
        if onReact != nil {
            actions.append(ChatActionItem(kind: .react))
        }
        if message.type == .text && !message.content.isEmpty && !message.deletedForEveryone {
            actions.append(ChatActionItem(kind: .copy))
        }
        if onEdit != nil && isCurrentUser && message.type == .text && !message.deletedForEveryone {
            actions.append(ChatActionItem(kind: .edit))
        }
        if onDeleteForMe != nil {
            actions.append(ChatActionItem(kind: .deleteForMe))
        }
        if canDeleteForEveryone && onDeleteForEveryone != nil {
            actions.append(ChatActionItem(kind: .deleteForEveryone))
        } else if canDelete {
            actions.append(ChatActionItem(kind: .deleteChat, title: "Delete"))
        }
        return actions
    }

    private func performAction(_ action: ChatActionKind) {
        switch action {
        case .reply:
            onReply?()
        case .copy:
            UIPasteboard.general.string = message.content
        case .edit:
            onEdit?()
        case .deleteForMe:
            onDeleteForMe?()
        case .deleteForEveryone:
            onDeleteForEveryone?()
        case .deleteChat:
            onDelete()
        default:
            break
        }
    }
}

private struct ChatBubbleShape: Shape {
    let isCurrentUser: Bool
    let showsTail: Bool

    func path(in rect: CGRect) -> Path {
        let width = rect.width
        let height = rect.height
        let radius: CGFloat = 16
        // Tail metrics
        let tailWidth: CGFloat = 6
        let tailHeight: CGFloat = 16

        var path = Path()

        if isCurrentUser {
            path.move(to: CGPoint(x: radius, y: 0))
            path.addLine(to: CGPoint(x: width - radius - (showsTail ? tailWidth : 0), y: 0))
            path.addArc(
                center: CGPoint(x: width - radius - (showsTail ? tailWidth : 0), y: radius),
                radius: radius,
                startAngle: Angle(degrees: -90),
                endAngle: Angle(degrees: 0),
                clockwise: false
            )
            
            if showsTail {
                path.addLine(to: CGPoint(x: width - tailWidth, y: height - tailHeight))
                
                // The tail itself (bottom right)
                path.addQuadCurve(
                    to: CGPoint(x: width, y: height - 1),
                    control: CGPoint(x: width - 2, y: height - 6)
                )
                path.addQuadCurve(
                    to: CGPoint(x: width - tailWidth - 4, y: height),
                    control: CGPoint(x: width - 4, y: height)
                )
            } else {
                path.addLine(to: CGPoint(x: width, y: height - radius))
                path.addArc(
                    center: CGPoint(x: width - radius, y: height - radius),
                    radius: radius,
                    startAngle: Angle(degrees: 0),
                    endAngle: Angle(degrees: 90),
                    clockwise: false
                )
            }

            path.addLine(to: CGPoint(x: radius, y: height))
            path.addArc(
                center: CGPoint(x: radius, y: height - radius),
                radius: radius,
                startAngle: Angle(degrees: 90),
                endAngle: Angle(degrees: 180),
                clockwise: false
            )
            path.addLine(to: CGPoint(x: 0, y: radius))
            path.addArc(
                center: CGPoint(x: radius, y: radius),
                radius: radius,
                startAngle: Angle(degrees: 180),
                endAngle: Angle(degrees: 270),
                clockwise: false
            )
        } else {
            path.move(to: CGPoint(x: width - radius, y: 0))
            path.addLine(to: CGPoint(x: radius + (showsTail ? tailWidth : 0), y: 0))
            path.addArc(
                center: CGPoint(x: radius + (showsTail ? tailWidth : 0), y: radius),
                radius: radius,
                startAngle: Angle(degrees: -90),
                endAngle: Angle(degrees: 180),
                clockwise: true
            )
            
            if showsTail {
                path.addLine(to: CGPoint(x: tailWidth, y: height - tailHeight))
                
                // The tail itself (bottom left)
                path.addQuadCurve(
                    to: CGPoint(x: 0, y: height - 1),
                    control: CGPoint(x: 2, y: height - 6)
                )
                path.addQuadCurve(
                    to: CGPoint(x: tailWidth + 4, y: height),
                    control: CGPoint(x: 4, y: height)
                )
            } else {
                path.addLine(to: CGPoint(x: 0, y: height - radius))
                path.addArc(
                    center: CGPoint(x: radius, y: height - radius),
                    radius: radius,
                    startAngle: Angle(degrees: 180),
                    endAngle: Angle(degrees: 90),
                    clockwise: true
                )
            }

            path.addLine(to: CGPoint(x: width - radius, y: height))
            path.addArc(
                center: CGPoint(x: width - radius, y: height - radius),
                radius: radius,
                startAngle: Angle(degrees: 90),
                endAngle: Angle(degrees: 0),
                clockwise: true
            )
            path.addLine(to: CGPoint(x: width, y: radius))
            path.addArc(
                center: CGPoint(x: width - radius, y: radius),
                radius: radius,
                startAngle: Angle(degrees: 0),
                endAngle: Angle(degrees: -90),
                clockwise: true
            )
        }
        
        path.closeSubpath()
        return path
    }
}
