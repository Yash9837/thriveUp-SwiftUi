import SwiftUI
import AVKit
import MapKit
import UIKit
import FirebaseAuth

enum AttachmentPreviewKind: String {
    case image
    case video
    case audio
    case file
    case location
    case link
}

struct AttachmentPreviewContext: Identifiable {
    let id: String
    let kind: AttachmentPreviewKind
    let messageId: String?
    let chatId: String?
    let remoteURL: String?
    let fileName: String?
    let mimeType: String?
    let caption: String?
    let senderName: String?
    let timestamp: Date?
    let latitude: Double?
    let longitude: Double?
    let address: String?
    let mapURL: String?
    let isViewOnce: Bool
    let liveLocationDurationSec: Int?
    let liveLocationExpiresAt: Date?
    let initialIndex: Int?
    let groupItems: [AttachmentPreviewContext]?
    let canShare: Bool
    let canDownload: Bool

    init(
        id: String,
        kind: AttachmentPreviewKind,
        messageId: String? = nil,
        chatId: String? = nil,
        remoteURL: String? = nil,
        fileName: String? = nil,
        mimeType: String? = nil,
        caption: String? = nil,
        senderName: String? = nil,
        timestamp: Date? = nil,
        latitude: Double? = nil,
        longitude: Double? = nil,
        address: String? = nil,
        mapURL: String? = nil,
        isViewOnce: Bool = false,
        liveLocationDurationSec: Int? = nil,
        liveLocationExpiresAt: Date? = nil,
        initialIndex: Int? = nil,
        groupItems: [AttachmentPreviewContext]? = nil,
        canShare: Bool = true,
        canDownload: Bool = true
    ) {
        self.id = id
        self.kind = kind
        self.messageId = messageId
        self.chatId = chatId
        self.remoteURL = remoteURL
        self.fileName = fileName
        self.mimeType = mimeType
        self.caption = caption
        self.senderName = senderName
        self.timestamp = timestamp
        self.latitude = latitude
        self.longitude = longitude
        self.address = address
        self.mapURL = mapURL
        self.isViewOnce = isViewOnce
        self.liveLocationDurationSec = liveLocationDurationSec
        self.liveLocationExpiresAt = liveLocationExpiresAt
        self.initialIndex = initialIndex
        self.groupItems = groupItems
        self.canShare = canShare
        self.canDownload = canDownload
    }

    func withCollection(_ contexts: [AttachmentPreviewContext], at index: Int) -> AttachmentPreviewContext {
        AttachmentPreviewContext(
            id: id,
            kind: kind,
            messageId: messageId,
            chatId: chatId,
            remoteURL: remoteURL,
            fileName: fileName,
            mimeType: mimeType,
            caption: caption,
            senderName: senderName,
            timestamp: timestamp,
            latitude: latitude,
            longitude: longitude,
            address: address,
            mapURL: mapURL,
            isViewOnce: isViewOnce,
            liveLocationDurationSec: liveLocationDurationSec,
            liveLocationExpiresAt: liveLocationExpiresAt,
            initialIndex: index,
            groupItems: contexts,
            canShare: canShare,
            canDownload: canDownload
        )
    }

    init?(message: ChatMessage) {
        if let location = Self.resolveLocation(from: message) {
            self.init(
                id: message.id,
                kind: .location,
                messageId: message.id,
                chatId: message.chatId,
                caption: message.content,
                senderName: message.senderName,
                timestamp: message.timestamp,
                latitude: location.latitude,
                longitude: location.longitude,
                address: location.address,
                mapURL: location.mapURL,
                isViewOnce: message.isViewOnce ?? false,
                liveLocationDurationSec: message.liveLocationDurationSec,
                liveLocationExpiresAt: message.liveLocationExpiresAt,
                canShare: true,
                canDownload: false
            )
            return
        }

        switch message.type {
        case .image:
            self.init(id: message.id, kind: .image, messageId: message.id, chatId: message.chatId, remoteURL: message.mediaUrl, fileName: message.fileName, mimeType: message.mimeType, caption: message.content, senderName: message.senderName, timestamp: message.timestamp, isViewOnce: message.isViewOnce ?? false)
        case .video:
            self.init(id: message.id, kind: .video, messageId: message.id, chatId: message.chatId, remoteURL: message.mediaUrl, fileName: message.fileName, mimeType: message.mimeType, caption: message.content, senderName: message.senderName, timestamp: message.timestamp, isViewOnce: message.isViewOnce ?? false)
        case .audio:
            self.init(id: message.id, kind: .audio, messageId: message.id, chatId: message.chatId, remoteURL: message.mediaUrl, fileName: message.fileName, mimeType: message.mimeType, caption: message.content, senderName: message.senderName, timestamp: message.timestamp, isViewOnce: message.isViewOnce ?? false)
        case .file:
            self.init(id: message.id, kind: .file, messageId: message.id, chatId: message.chatId, remoteURL: message.mediaUrl, fileName: message.fileName, mimeType: message.mimeType, caption: message.content, senderName: message.senderName, timestamp: message.timestamp)
        case .text:
            if let url = Self.extractLink(from: message.content) {
                self.init(
                    id: message.id,
                    kind: .link,
                    messageId: message.id,
                    chatId: message.chatId,
                    remoteURL: url,
                    caption: message.content,
                    senderName: message.senderName,
                    timestamp: message.timestamp,
                    canShare: true,
                    canDownload: false
                )
            } else {
                return nil
            }
        }
    }

    init?(sharedItem: SharedMediaItem) {
        if sharedItem.kind == .location,
           let location = Self.resolveLocation(fromText: sharedItem.caption ?? sharedItem.url) {
            self.init(
                id: sharedItem.id,
                kind: .location,
                remoteURL: nil,
                fileName: nil,
                mimeType: nil,
                caption: sharedItem.caption,
                senderName: sharedItem.senderName,
                timestamp: sharedItem.timestamp,
                latitude: location.latitude,
                longitude: location.longitude,
                address: location.address,
                mapURL: location.mapURL,
                isViewOnce: sharedItem.isViewOnce,
                liveLocationDurationSec: sharedItem.liveLocationDurationSec,
                liveLocationExpiresAt: sharedItem.liveLocationExpiresAt,
                canShare: true,
                canDownload: false
            )
            return
        }

        switch sharedItem.type {
        case .image:
            self.init(id: sharedItem.id, kind: .image, remoteURL: sharedItem.url, caption: sharedItem.caption, senderName: sharedItem.senderName, timestamp: sharedItem.timestamp, isViewOnce: sharedItem.isViewOnce)
        case .video:
            self.init(id: sharedItem.id, kind: .video, remoteURL: sharedItem.url, caption: sharedItem.caption, senderName: sharedItem.senderName, timestamp: sharedItem.timestamp, isViewOnce: sharedItem.isViewOnce)
        case .audio:
            self.init(id: sharedItem.id, kind: .audio, remoteURL: sharedItem.url, caption: sharedItem.caption, senderName: sharedItem.senderName, timestamp: sharedItem.timestamp, isViewOnce: sharedItem.isViewOnce)
        case .file:
            self.init(id: sharedItem.id, kind: .file, remoteURL: sharedItem.url, fileName: sharedItem.fileName, mimeType: sharedItem.mimeType, caption: sharedItem.caption, senderName: sharedItem.senderName, timestamp: sharedItem.timestamp)
        case .text:
            self.init(id: sharedItem.id, kind: .link, remoteURL: sharedItem.url, caption: sharedItem.caption, senderName: sharedItem.senderName, timestamp: sharedItem.timestamp, canDownload: false)
        }
    }

    static func resolveLocation(from message: ChatMessage) -> (latitude: Double, longitude: Double, address: String?, mapURL: String?)? {
        if let lat = message.locationLatitude, let lon = message.locationLongitude {
            return (lat, lon, message.locationAddress, message.locationMapURL)
        }
        if (message.attachmentKind ?? "").lowercased() == "location" {
            return resolveLocation(fromText: message.content)
        }
        return resolveLocation(fromText: message.content)
    }

    static func resolveLocation(fromText text: String) -> (latitude: Double, longitude: Double, address: String?, mapURL: String?)? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.contains("maps.apple.com") || trimmed.contains("Shared location") || trimmed.contains("📍") else {
            return nil
        }
        let lines = trimmed
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        var mapURL: String?
        if let line = lines.first(where: { $0.contains("maps.apple.com") }) {
            mapURL = line
        }

        if let mapURL,
           let components = URLComponents(string: mapURL),
           let queryItems = components.queryItems,
           let ll = queryItems.first(where: { $0.name == "ll" })?.value {
            let values = ll.split(separator: ",").map { String($0).trimmingCharacters(in: .whitespaces) }
            if values.count == 2, let lat = Double(values[0]), let lon = Double(values[1]) {
                let addressLine = lines.first { $0 != mapURL && !$0.contains("Shared location") && !$0.contains("📍") }
                return (lat, lon, addressLine, mapURL)
            }
        }

        if let coordinateLine = lines.first(where: { $0.contains(",") }) {
            let values = coordinateLine.split(separator: ",").map { String($0).trimmingCharacters(in: .whitespaces) }
            if values.count == 2, let lat = Double(values[0]), let lon = Double(values[1]) {
                return (lat, lon, coordinateLine, mapURL)
            }
        }

        return nil
    }

    static func extractLink(from text: String) -> String? {
        let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)
        let nsRange = NSRange(location: 0, length: (text as NSString).length)
        guard let match = detector?.firstMatch(in: text, options: [], range: nsRange),
              let url = match.url else {
            return nil
        }
        let raw = url.absoluteString.trimmingCharacters(in: .whitespacesAndNewlines)
        return raw.isEmpty ? nil : raw
    }
}

struct AttachmentPreviewScreen: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    let context: AttachmentPreviewContext

    @State private var currentIndex: Int = 0
    @State private var showChrome = true
    @State private var showMetadata = false
    @State private var dragOffsetY: CGFloat = 0
    @State private var showShareSheet = false
    @State private var prefetchTask: Task<Void, Never>?
    @StateObject private var chatRepository = ChatRepository()

    init(context: AttachmentPreviewContext) {
        self.context = context
        _currentIndex = State(initialValue: context.initialIndex ?? 0)
    }

    private var collection: [AttachmentPreviewContext] {
        guard let grouped = context.groupItems, !grouped.isEmpty else {
            return [context]
        }
        return grouped
    }

    private var currentContext: AttachmentPreviewContext {
        let safe = min(max(currentIndex, 0), max(collection.count - 1, 0))
        return collection[safe]
    }

    var body: some View {
        Group {
            if currentContext.kind == .file,
                      let url = currentContext.remoteURL,
                      !url.isEmpty {
                DocumentPreviewScreen(
                    remoteURLString: url,
                    fileName: resolvedFileName(for: currentContext)
                )
            } else {
                ZStack {
                    ChatTheme.Color.background.ignoresSafeArea()

                    interactiveBody
                        .offset(y: dragOffsetY)
                        .animation(.interactiveSpring(response: 0.28, dampingFraction: 0.88), value: dragOffsetY)

                    if showChrome {
                        topChrome
                            .transition(.move(edge: .top).combined(with: .opacity))
                    }

                    if showChrome && !showMetadata && shouldShowThumbnailStrip {
                        mediaThumbnailStrip
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }

                    if showMetadata {
                        metadataPanel
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .gesture(dismissDragGesture)
                .onTapGesture {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        showChrome.toggle()
                    }
                }
                .sheet(isPresented: $showShareSheet) {
                    if let url = shareURL(for: currentContext) {
                        AttachmentShareSheet(items: [url])
                    } else if let text = shareText(for: currentContext) {
                        AttachmentShareSheet(items: [text])
                    }
                }
            }
        }
        .onAppear {
            AppState.shared.setTabOverlayHidden(true, source: "attachment_preview")
            prefetchNeighborMedia()
            consumeViewOnceIfNeeded()
        }
        .onDisappear {
            AppState.shared.setTabOverlayHidden(false, source: "attachment_preview")
            prefetchTask?.cancel()
            prefetchTask = nil
        }
        .onChange(of: currentIndex) { _ in
            prefetchNeighborMedia()
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
    }

    private var shouldShowThumbnailStrip: Bool {
        collection.count > 1 && (currentContext.kind == .image || currentContext.kind == .video)
    }

    @ViewBuilder
    private var interactiveBody: some View {
        switch currentContext.kind {
        case .image, .video:
            mediaCarouselViewer
        case .audio:
            AudioInteractiveView(urlString: currentContext.remoteURL)
        case .location:
            locationViewer
        case .link:
            linkViewer
        case .file:
            unavailableState
        }
    }

    private var topChrome: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(ChatTheme.Color.textPrimary)
                        .frame(width: 32, height: 32)
                        .background(ChatTheme.Color.surface.opacity(0.95))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close viewer")

                VStack(alignment: .leading, spacing: 2) {
                    Text(title(for: currentContext))
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(ChatTheme.Color.textPrimary)
                    if let sender = currentContext.senderName, !sender.isEmpty {
                        Text(sender)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(ChatTheme.Color.textSecondary)
                    }
                }

                Spacer()

                if currentContext.canShare {
                    Button {
                        showShareSheet = true
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(ChatTheme.Color.textPrimary)
                            .frame(width: 32, height: 32)
                            .background(ChatTheme.Color.surface.opacity(0.95))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Share attachment")
                }

                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        showMetadata.toggle()
                    }
                } label: {
                    Image(systemName: showMetadata ? "info.circle.fill" : "info.circle")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(ChatTheme.Color.textPrimary)
                        .frame(width: 32, height: 32)
                        .background(ChatTheme.Color.surface.opacity(0.95))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(showMetadata ? "Hide details" : "Show details")
            }
            .padding(.horizontal, 14)
            .padding(.top, 8)
            .padding(.bottom, 8)

            if collection.count > 1 && (currentContext.kind == .image || currentContext.kind == .video) {
                HStack(spacing: 8) {
                    ForEach(collection.indices, id: \.self) { idx in
                        Capsule()
                            .fill(idx == currentIndex ? ChatTheme.Color.accent : ChatTheme.Color.separator)
                            .frame(width: idx == currentIndex ? 18 : 8, height: 4)
                    }
                }
                .padding(.bottom, 8)
            }
        }
        .background(ChatTheme.Color.surface.opacity(0.98))
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(ChatTheme.Color.separator.opacity(0.9))
                .frame(height: 1)
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private var metadataPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let caption = currentContext.caption, !caption.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text(caption)
                    .font(.system(size: 14, weight: .regular))
                    .foregroundStyle(ChatTheme.Color.textPrimary)
                    .lineLimit(4)
            }

            HStack(spacing: 8) {
                if let timestamp = currentContext.timestamp {
                    Label(timestamp.formatted(.dateTime.day().month(.abbreviated).hour().minute()), systemImage: "clock")
                }
                if let mime = currentContext.mimeType, !mime.isEmpty {
                    Label(mime, systemImage: "doc")
                }
            }
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(ChatTheme.Color.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(ChatTheme.Color.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(ChatTheme.Color.separator, lineWidth: 1)
                )
        )
        .padding(.horizontal, 14)
        .padding(.bottom, 20)
        .frame(maxHeight: .infinity, alignment: .bottom)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Attachment details")
    }

    private var mediaThumbnailStrip: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(collection.indices, id: \.self) { idx in
                        Button {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                currentIndex = idx
                            }
                        } label: {
                            ZStack {
                                if let raw = collection[idx].remoteURL, let url = URL(string: raw) {
                                    CachedAsyncImage(url: url) { image in
                                        image
                                            .resizable()
                                            .aspectRatio(contentMode: .fill)
                                    } placeholder: {
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .fill(ChatTheme.Color.elevatedSurface)
                                    }
                                } else {
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(ChatTheme.Color.elevatedSurface)
                                        .overlay(
                                            Image(systemName: collection[idx].kind == .video ? "video.fill" : "photo.fill")
                                                .foregroundStyle(ChatTheme.Color.textSecondary)
                                        )
                                }

                                if collection[idx].kind == .video {
                                    Image(systemName: "play.fill")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(.white)
                                        .padding(5)
                                        .background(Color.black.opacity(0.55))
                                        .clipShape(Circle())
                                }
                            }
                            .frame(width: 54, height: 54)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(idx == currentIndex ? ChatTheme.Color.accent : Color.white.opacity(0.18), lineWidth: idx == currentIndex ? 2 : 1)
                            }
                            .opacity(idx == currentIndex ? 1 : 0.72)
                        }
                        .buttonStyle(.plain)
                        .id(idx)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
            }
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.black.opacity(0.34))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Color.white.opacity(0.14), lineWidth: 1)
                    )
            )
            .padding(.horizontal, 14)
            .padding(.bottom, 18)
            .frame(maxHeight: .infinity, alignment: .bottom)
            .onAppear {
                proxy.scrollTo(currentIndex, anchor: .center)
            }
            .onChange(of: currentIndex) { newValue in
                withAnimation(.easeInOut(duration: 0.18)) {
                    proxy.scrollTo(newValue, anchor: .center)
                }
            }
        }
    }

    private var mediaCarouselViewer: some View {
        TabView(selection: $currentIndex) {
            ForEach(collection.indices, id: \.self) { idx in
                mediaPage(for: collection[idx])
                    .tag(idx)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
    }

    @ViewBuilder
    private func mediaPage(for context: AttachmentPreviewContext) -> some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if context.kind == .video {
                VideoInteractiveView(urlString: context.remoteURL, chromeVisible: $showChrome)
            } else {
                ZoomableRemoteImageView(urlString: context.remoteURL)
            }
        }
    }

    private var locationViewer: some View {
        VStack(spacing: 14) {
            if let coordinate = coordinate(from: currentContext) {
                Map(
                    coordinateRegion: .constant(
                        MKCoordinateRegion(
                            center: coordinate,
                            span: MKCoordinateSpan(latitudeDelta: 0.008, longitudeDelta: 0.008)
                        )
                    ),
                    annotationItems: [MapPoint(coordinate: coordinate)]
                ) { point in
                    MapMarker(coordinate: point.coordinate, tint: .orange)
                }
                .frame(height: 352)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(alignment: .topLeading) {
                    Label("Location", systemImage: "mappin.and.ellipse")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.black.opacity(0.55))
                        .clipShape(Capsule())
                        .padding(12)
                }
                .padding(.horizontal, 14)
            }

            VStack(alignment: .leading, spacing: 12) {
                Text("Shared location")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(ChatTheme.Color.textPrimary)

                if let address = currentContext.address, !address.isEmpty, address != "Shared location" {
                    HStack(spacing: 8) {
                        Image(systemName: "building.2")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(ChatTheme.Color.accent)
                        Text(address)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(ChatTheme.Color.textSecondary)
                            .lineLimit(2)
                    }
                }

                if let lat = currentContext.latitude, let lon = currentContext.longitude {
                    Text("\(lat), \(lon)")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(ChatTheme.Color.textSecondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(ChatTheme.Color.elevatedSurface)
                        .clipShape(Capsule())
                }

                if let expiresAt = currentContext.liveLocationExpiresAt {
                    let isActive = expiresAt > Date()
                    Label(
                        isActive ? "Live location active" : "Live location ended",
                        systemImage: isActive ? "location.fill" : "location.slash"
                    )
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(isActive ? ChatTheme.Color.accent : ChatTheme.Color.textSecondary)
                }

                HStack(spacing: 10) {
                    Button {
                        if let mapURL = resolvedMapURL(for: currentContext), let url = URL(string: mapURL) {
                            openURL(url)
                        }
                    } label: {
                        Label("Open in Maps", systemImage: "map")
                            .font(.system(size: 15, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .frame(height: 46)
                            .foregroundStyle(.white)
                            .background(ChatTheme.Color.accent)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    Button {
                        if let directions = directionsURL(for: currentContext), let url = URL(string: directions) {
                            openURL(url)
                        }
                    } label: {
                        Label("Directions", systemImage: "location.north.line")
                            .font(.system(size: 15, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .frame(height: 46)
                            .foregroundStyle(ChatTheme.Color.accent)
                            .background(ChatTheme.Color.accent.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }

                HStack {
                    Button {
                        if let mapURL = resolvedMapURL(for: currentContext) {
                            UIPasteboard.general.string = mapURL
                        }
                    } label: {
                        Label("Copy link", systemImage: "doc.on.doc")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(ChatTheme.Color.textSecondary)
                            .padding(.horizontal, 12)
                            .frame(height: 38)
                            .background(ChatTheme.Color.elevatedSurface)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    Spacer()
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(ChatTheme.Color.surface)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(ChatTheme.Color.separator, lineWidth: 1)
            }
            .padding(.horizontal, 14)

            Spacer(minLength: 0)
        }
    }

    private var linkViewer: some View {
        VStack(spacing: 14) {
            Image(systemName: "link.circle.fill")
                .font(.system(size: 56))
                .foregroundStyle(ChatTheme.Color.accent)

            Text(hostFromURL(currentContext.remoteURL) ?? "Shared link")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(ChatTheme.Color.textPrimary)

            Text(currentContext.remoteURL ?? "")
                .font(.system(size: 14, weight: .regular))
                .foregroundStyle(ChatTheme.Color.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)

            Button {
                if let remote = currentContext.remoteURL, let url = URL(string: remote) {
                    openURL(url)
                }
            } label: {
                Label("Open Link", systemImage: "safari")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .padding(.horizontal, 20)

            Spacer(minLength: 0)
        }
        .padding(.top, 60)
    }

    private var unavailableState: some View {
        unavailableStateWithMessage("Could not open attachment")
    }

    private func unavailableStateWithMessage(_ message: String) -> some View {
        VStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(ChatTheme.Color.textSecondary)
            Text(message)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(ChatTheme.Color.textPrimary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func consumeViewOnceIfNeeded() {
        guard currentContext.isViewOnce else { return }
        guard let chatId = currentContext.chatId, let messageId = currentContext.messageId else { return }
        guard let currentUserId = Auth.auth().currentUser?.uid else { return }
        Task {
            do {
                try await chatRepository.markViewOnceConsumed(chatId: chatId, messageId: messageId, userId: currentUserId)
            } catch {
                print("[VIEW_ONCE] Failed to mark consumed: \(error.localizedDescription)")
            }
        }
    }

    private var dismissDragGesture: some Gesture {
        DragGesture(minimumDistance: 12)
            .onChanged { value in
                if value.translation.height > 0 {
                    dragOffsetY = value.translation.height
                }
            }
            .onEnded { value in
                if value.translation.height > 120 {
                    dismiss()
                } else {
                    dragOffsetY = 0
                }
            }
    }

    private func title(for context: AttachmentPreviewContext) -> String {
        switch context.kind {
        case .image: return "Photo"
        case .video: return "Video"
        case .audio: return "Audio"
        case .file: return "Document"
        case .location: return "Location"
        case .link: return "Link"
        }
    }

    private func resolvedFileName(for context: AttachmentPreviewContext) -> String {
        let fromMeta = (context.fileName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !fromMeta.isEmpty { return fromMeta }

        if let remote = context.remoteURL,
           let url = URL(string: remote) {
            let last = url.lastPathComponent.trimmingCharacters(in: .whitespacesAndNewlines)
            if !last.isEmpty { return last }
        }

        return "Document"
    }

    private func resolvedMapURL(for context: AttachmentPreviewContext) -> String? {
        if let map = context.mapURL, !map.isEmpty { return map }
        if let lat = context.latitude, let lon = context.longitude {
            return "https://maps.apple.com/?ll=\(lat),\(lon)"
        }
        return nil
    }

    private func directionsURL(for context: AttachmentPreviewContext) -> String? {
        guard let lat = context.latitude, let lon = context.longitude else { return nil }
        return "https://maps.apple.com/?daddr=\(lat),\(lon)&dirflg=d"
    }

    private func coordinate(from context: AttachmentPreviewContext) -> CLLocationCoordinate2D? {
        guard let lat = context.latitude, let lon = context.longitude else { return nil }
        return CLLocationCoordinate2D(latitude: lat, longitude: lon)
    }

    private func hostFromURL(_ raw: String?) -> String? {
        guard let raw, let url = URL(string: raw) else { return nil }
        return url.host
    }

    private func shareURL(for context: AttachmentPreviewContext) -> URL? {
        guard let raw = context.remoteURL else { return nil }
        return URL(string: raw)
    }

    private func shareText(for context: AttachmentPreviewContext) -> String? {
        if context.kind == .location {
            return resolvedMapURL(for: context)
        }
        return context.remoteURL
    }

    private func prefetchNeighborMedia() {
        prefetchTask?.cancel()
        let all = collection
        let index = currentIndex

        prefetchTask = Task.detached(priority: .utility) {
            let candidates = [index - 1, index + 1]
            for idx in candidates where idx >= 0 && idx < all.count {
                let item = all[idx]
                guard item.kind == .image || item.kind == .video else { continue }
                guard let raw = item.remoteURL, let url = URL(string: raw) else { continue }
                var request = URLRequest(url: url)
                request.cachePolicy = .returnCacheDataElseLoad
                _ = try? await URLSession.shared.data(for: request)
            }
        }
    }
}

private struct ZoomableRemoteImageView: View {
    let urlString: String?

    @State private var scale: CGFloat = 1
    @State private var lastScale: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero

    var body: some View {
        GeometryReader { proxy in
            Group {
                if let urlString, let url = URL(string: urlString) {
                    CachedAsyncImage(url: url) { image in
                        image
                            .resizable()
                            .scaledToFit()
                            .frame(width: proxy.size.width, height: proxy.size.height)
                            .scaleEffect(scale)
                            .offset(offset)
                            .gesture(combinedGestures)
                            .simultaneousGesture(panGesture, including: scale > 1.01 ? .all : .none)
                            .onTapGesture(count: 2) {
                                withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                                    if scale > 1.1 {
                                        scale = 1
                                        offset = .zero
                                        lastScale = 1
                                        lastOffset = .zero
                                    } else {
                                        scale = 2
                                        lastScale = 2
                                    }
                                }
                            }
                    } placeholder: {
                        ProgressView()
                    }
                } else {
                    Color.black
                        .overlay {
                            Image(systemName: "photo")
                                .font(.system(size: 28, weight: .semibold))
                                .foregroundStyle(Color.white.opacity(0.7))
                        }
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
    }

    private var combinedGestures: some Gesture {
        MagnificationGesture()
            .onChanged { value in
                let newScale = max(1, min(4, lastScale * value))
                scale = newScale
            }
            .onEnded { _ in
                lastScale = scale
                if scale <= 1.01 {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.9)) {
                        scale = 1
                        lastScale = 1
                        offset = .zero
                        lastOffset = .zero
                    }
                }
            }
    }

    private var panGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                guard scale > 1 else { return }
                offset = CGSize(width: lastOffset.width + value.translation.width, height: lastOffset.height + value.translation.height)
            }
            .onEnded { _ in
                guard scale > 1 else { return }
                lastOffset = offset
            }
    }
}

private struct VideoInteractiveView: View {
    let urlString: String?
    @Binding var chromeVisible: Bool

    @State private var player: AVPlayer?
    @State private var isPlaying = false
    @State private var isMuted = false
    @State private var currentTime: Double = 0
    @State private var duration: Double = 0
    @State private var observerToken: Any?

    var body: some View {
        ZStack {
            if let player {
                VideoPlayer(player: player)
                    .onTapGesture {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            chromeVisible.toggle()
                        }
                    }
            } else {
                ProgressView()
            }

            VStack {
                Spacer()
                if chromeVisible {
                    VStack(spacing: 10) {
                        HStack(spacing: 16) {
                            controlButton(system: "gobackward.10", accessibility: "Rewind 10 seconds") { seek(by: -10) }
                            controlButton(system: isPlaying ? "pause.fill" : "play.fill", accessibility: isPlaying ? "Pause video" : "Play video") { togglePlayback() }
                            controlButton(system: "goforward.10", accessibility: "Forward 10 seconds") { seek(by: 10) }
                            controlButton(system: isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill", accessibility: isMuted ? "Unmute video" : "Mute video") { toggleMute() }
                        }

                        Slider(value: Binding(
                            get: { duration > 0 ? currentTime / duration : 0 },
                            set: { ratio in
                                guard duration > 0 else { return }
                                let target = ratio * duration
                                currentTime = target
                                player?.seek(to: CMTime(seconds: target, preferredTimescale: 600))
                            }
                        ))

                        HStack {
                            Text(timeLabel(currentTime))
                            Spacer()
                            Text(timeLabel(duration))
                        }
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(ChatTheme.Color.textSecondary)
                    }
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(ChatTheme.Color.surface.opacity(0.94))
                    )
                    .padding(.horizontal, 14)
                    .padding(.bottom, 20)
                }
            }
        }
        .onAppear {
            guard let urlString, let url = URL(string: urlString) else { return }
            let player = AVPlayer(url: url)
            self.player = player
            setupObserver(for: player)
            player.play()
            isPlaying = true
        }
        .onDisappear {
            player?.pause()
            if let token = observerToken {
                player?.removeTimeObserver(token)
                observerToken = nil
            }
        }
    }

    private func setupObserver(for player: AVPlayer) {
        observerToken = player.addPeriodicTimeObserver(forInterval: CMTime(seconds: 0.2, preferredTimescale: 600), queue: .main) { time in
            currentTime = time.seconds
            if let itemDuration = player.currentItem?.duration.seconds, itemDuration.isFinite {
                duration = itemDuration
            }
        }
    }

    private func togglePlayback() {
        guard let player else { return }
        if isPlaying {
            player.pause()
        } else {
            player.play()
        }
        isPlaying.toggle()
    }

    private func toggleMute() {
        guard let player else { return }
        isMuted.toggle()
        player.isMuted = isMuted
    }

    private func seek(by delta: Double) {
        guard let player else { return }
        let target = max(0, min(duration > 0 ? duration : .greatestFiniteMagnitude, currentTime + delta))
        player.seek(to: CMTime(seconds: target, preferredTimescale: 600))
        currentTime = target
    }

    private func controlButton(system: String, accessibility: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: system)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(ChatTheme.Color.textPrimary)
                .frame(width: 34, height: 34)
                .background(ChatTheme.Color.elevatedSurface)
                .clipShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibility)
    }

    private func timeLabel(_ seconds: Double) -> String {
        guard seconds.isFinite else { return "00:00" }
        let s = Int(seconds)
        let m = s / 60
        let r = s % 60
        return String(format: "%02d:%02d", m, r)
    }
}

private struct AudioInteractiveView: View {
    let urlString: String?

    @State private var player: AVPlayer?
    @State private var isPlaying = false
    @State private var duration: Double = 0
    @State private var currentTime: Double = 0
    @State private var playbackRate: Float = 1.0
    @State private var observerToken: Any?

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "waveform.circle.fill")
                .font(.system(size: 68))
                .foregroundStyle(ChatTheme.Color.accent)

            Slider(value: Binding(
                get: { duration > 0 ? currentTime / duration : 0 },
                set: { ratio in
                    guard duration > 0 else { return }
                    let target = ratio * duration
                    currentTime = target
                    player?.seek(to: CMTime(seconds: target, preferredTimescale: 600))
                }
            ))

            HStack {
                Text(timeLabel(currentTime))
                Spacer()
                Text(timeLabel(duration))
            }
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(ChatTheme.Color.textSecondary)

            HStack(spacing: 14) {
                Button {
                    togglePlayback()
                } label: {
                    Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(ChatTheme.Color.textPrimary)
                        .frame(width: 42, height: 42)
                        .background(ChatTheme.Color.elevatedSurface)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isPlaying ? "Pause audio" : "Play audio")

                Picker("Rate", selection: $playbackRate) {
                    Text("1x").tag(Float(1.0))
                    Text("1.5x").tag(Float(1.5))
                    Text("2x").tag(Float(2.0))
                }
                .pickerStyle(.segmented)
                .onChange(of: playbackRate) { rate in
                    player?.rate = isPlaying ? rate : 0
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            guard let urlString, let url = URL(string: urlString) else { return }
            let player = AVPlayer(url: url)
            self.player = player
            observerToken = player.addPeriodicTimeObserver(forInterval: CMTime(seconds: 0.2, preferredTimescale: 600), queue: .main) { time in
                currentTime = time.seconds
                if let d = player.currentItem?.duration.seconds, d.isFinite {
                    duration = d
                }
            }
        }
        .onDisappear {
            player?.pause()
            if let observerToken {
                player?.removeTimeObserver(observerToken)
                self.observerToken = nil
            }
        }
    }

    private func togglePlayback() {
        guard let player else { return }
        if isPlaying {
            player.pause()
        } else {
            player.playImmediately(atRate: playbackRate)
        }
        isPlaying.toggle()
    }

    private func timeLabel(_ seconds: Double) -> String {
        guard seconds.isFinite else { return "00:00" }
        let s = Int(seconds)
        let m = s / 60
        let r = s % 60
        return String(format: "%02d:%02d", m, r)
    }
}

private struct MapPoint: Identifiable {
    let id = UUID()
    let coordinate: CLLocationCoordinate2D
}

private struct AttachmentShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

struct SharedMediaDetailView: View {
    let item: SharedMediaItem

    var body: some View {
        Group {
            if let context = AttachmentPreviewContext(sharedItem: item) {
                AttachmentPreviewScreen(context: context)
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "exclamationmark.triangle")
                    Text("Unsupported attachment")
                }
            }
        }
        .onAppear {
            AppState.shared.setTabOverlayHidden(true, source: "shared_media_detail")
        }
        .onDisappear {
            AppState.shared.setTabOverlayHidden(false, source: "shared_media_detail")
        }
    }
}
