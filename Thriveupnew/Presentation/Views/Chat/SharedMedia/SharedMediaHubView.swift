import SwiftUI
import UIKit

private enum SharedMediaTab: String, CaseIterable {
    case media = "Media"
    case links = "Links"
    case docs = "Docs"
}

private enum SharedMediaFilter: String, CaseIterable {
    case recent = "Recent"
    case photos = "Photos"
    case videos = "Videos"
    case audio = "Audio"
    case files = "Files"
    case locations = "Locations"
}

private enum SharedMediaSort: String, CaseIterable {
    case newest = "Newest"
    case oldest = "Oldest"
    case sender = "Sender"
}

struct SharedMediaHubView: View {
    let media: [SharedMediaItem]

    @State private var selectedTab: SharedMediaTab = .media
    @State private var selectedFilter: SharedMediaFilter = .recent
    @State private var selectedSort: SharedMediaSort = .newest
    @State private var searchText = ""
    @State private var quickOpenContext: AttachmentPreviewContext?
    @State private var toastMessage: String?

    private var tabItems: [SharedMediaItem] {
        let base: [SharedMediaItem]
        switch selectedTab {
        case .media:
            base = media.filter { $0.type == .image || $0.type == .video }
        case .links:
            base = media.filter { $0.kind == .link }
        case .docs:
            base = media.filter { $0.type == .file || $0.type == .audio || $0.kind == .location }
        }
        return applySearch(to: applySort(to: applyFilter(to: base)))
    }

    private var adaptiveColumns: [GridItem] {
        [GridItem(.adaptive(minimum: 104, maximum: 160), spacing: 10)]
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                tabPills
                searchStrip
                contentCard
            }
            .padding(.horizontal, 14)
            .padding(.top, 10)
            .padding(.bottom, 20)
        }
        .background(ChatTheme.Color.background.ignoresSafeArea())
        .navigationTitle("Shared Media")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    ForEach(SharedMediaSort.allCases, id: \.self) { sort in
                        Button(sort.rawValue) {
                            selectedSort = sort
                        }
                    }
                } label: {
                    Image(systemName: "arrow.up.arrow.down")
                        .foregroundStyle(ChatTheme.Color.textPrimary)
                }
            }
        }
        .fullScreenCover(item: $quickOpenContext) { context in
            NavigationStack {
                AttachmentPreviewScreen(context: context)
            }
        }
        .overlay(alignment: .bottom) {
            if let toastMessage {
                Text(toastMessage)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.black.opacity(0.75))
                    .clipShape(Capsule())
                    .padding(.bottom, 14)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .onAppear {
            AppState.shared.setTabOverlayHidden(true, source: "shared_media_hub")
        }
        .onDisappear {
            AppState.shared.setTabOverlayHidden(false, source: "shared_media_hub")
        }
    }

    private var tabPills: some View {
        HStack(spacing: 8) {
            ForEach(SharedMediaTab.allCases, id: \.self) { tab in
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        selectedTab = tab
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: iconForTab(tab))
                            .font(.system(size: 11, weight: .semibold))
                        Text(tab.rawValue)
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundStyle(selectedTab == tab ? .white : ChatTheme.Color.textPrimary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .frame(maxWidth: .infinity)
                    .background(selectedTab == tab ? ChatTheme.Color.accent : ChatTheme.Color.surface)
                    .clipShape(Capsule())
                    .overlay(
                        Capsule()
                            .stroke(ChatTheme.Color.separator, lineWidth: selectedTab == tab ? 0 : 1)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var searchStrip: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(ChatTheme.Color.textSecondary)

            TextField("Search attachments, sender, caption", text: $searchText)
                .font(.system(size: 14, weight: .medium))

            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(ChatTheme.Color.textSecondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.15), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.03), radius: 8, y: 3)
    }

    @ViewBuilder
    private var contentCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(selectedTab.rawValue)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(ChatTheme.Color.textPrimary)
                Spacer()
                Text("\(tabItems.count)")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(ChatTheme.Color.textSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(ChatTheme.Color.elevatedSurface)
                    .clipShape(Capsule())
            }

            contentSection
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(Color.white.opacity(0.15), lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(0.04), radius: 12, y: 4)
        )
    }

    @ViewBuilder
    private var contentSection: some View {
        if tabItems.isEmpty {
            emptyState(icon: "tray", title: "No results for this filter")
        } else if selectedTab == .media {
            LazyVGrid(columns: adaptiveColumns, spacing: 10) {
                ForEach(tabItems) { item in
                    if let context = contextFor(item, within: tabItems) {
                        NavigationLink(destination: AttachmentPreviewScreen(context: context)) {
                            ZStack(alignment: .bottomLeading) {
                                SharedMediaThumbnail(item: item)
                                    .frame(height: 126)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                                if item.type == .video {
                                    Label("Video", systemImage: "play.fill")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 4)
                                        .background(Color.black.opacity(0.55))
                                        .clipShape(Capsule())
                                        .padding(6)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            quickMenu(item: item, context: context)
                        }
                    }
                }
            }
        } else {
            LazyVStack(spacing: 8) {
                ForEach(tabItems) { item in
                    if let context = contextFor(item, within: tabItems) {
                        NavigationLink(destination: AttachmentPreviewScreen(context: context)) {
                            SharedMediaRow(item: item)
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            quickMenu(item: item, context: context)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func quickMenu(item: SharedMediaItem, context: AttachmentPreviewContext) -> some View {
        Button {
            quickOpenContext = context
        } label: {
            Label("Open", systemImage: "eye")
        }

        Button {
            UIPasteboard.general.string = context.remoteURL ?? context.mapURL
            showToast("Copied")
        } label: {
            Label("Copy", systemImage: "doc.on.doc")
        }

        if item.type == .image {
            Button {
                Task { await savePhoto(urlString: item.url) }
            } label: {
                Label("Save Photo", systemImage: "square.and.arrow.down")
            }
        }
    }

    private func emptyState(icon: String, title: String) -> some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 30, weight: .regular))
                .foregroundStyle(ChatTheme.Color.textSecondary)
            Text(title)
                .font(ChatTheme.Typography.bodyStrong)
                .foregroundStyle(ChatTheme.Color.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 58)
    }

    private func iconForTab(_ tab: SharedMediaTab) -> String {
        switch tab {
        case .media: return "photo"
        case .links: return "link"
        case .docs: return "doc"
        }
    }

    private func applyFilter(to items: [SharedMediaItem]) -> [SharedMediaItem] {
        switch selectedFilter {
        case .recent:
            return items
        case .photos:
            return items.filter { $0.kind == .image }
        case .videos:
            return items.filter { $0.kind == .video }
        case .audio:
            return items.filter { $0.kind == .audio }
        case .files:
            return items.filter { $0.kind == .file }
        case .locations:
            return items.filter { $0.kind == .location }
        }
    }

    private func applySort(to items: [SharedMediaItem]) -> [SharedMediaItem] {
        switch selectedSort {
        case .newest:
            return items.sorted { ($0.timestamp ?? .distantPast) > ($1.timestamp ?? .distantPast) }
        case .oldest:
            return items.sorted { ($0.timestamp ?? .distantFuture) < ($1.timestamp ?? .distantFuture) }
        case .sender:
            return items.sorted { $0.senderName.localizedCaseInsensitiveCompare($1.senderName) == .orderedAscending }
        }
    }

    private func applySearch(to items: [SharedMediaItem]) -> [SharedMediaItem] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return items }
        return items.filter { item in
            item.senderName.lowercased().contains(query)
            || (item.caption ?? "").lowercased().contains(query)
            || (item.fileName ?? "").lowercased().contains(query)
            || item.url.lowercased().contains(query)
        }
    }

    private func contextFor(_ item: SharedMediaItem, within items: [SharedMediaItem]) -> AttachmentPreviewContext? {
        let itemKind = item.kind
        let contexts = items
            .filter { candidate in
                if itemKind == .image || itemKind == .video {
                    return candidate.kind == itemKind
                }
                return true
            }
            .compactMap { AttachmentPreviewContext(sharedItem: $0) }
        guard let index = contexts.firstIndex(where: { $0.id == item.id }) else { return nil }
        return contexts[index].withCollection(contexts, at: index)
    }

    private func savePhoto(urlString: String) async {
        guard let url = URL(string: urlString) else {
            await MainActor.run { showToast("Invalid photo URL") }
            return
        }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            guard let image = UIImage(data: data) else {
                await MainActor.run { showToast("Unable to load image") }
                return
            }
            UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
            await MainActor.run { showToast("Saved to Photos") }
        } catch {
            await MainActor.run { showToast("Save failed") }
        }
    }

    private func showToast(_ message: String) {
        withAnimation(.easeInOut(duration: 0.2)) {
            toastMessage = message
        }
        Task {
            try? await Task.sleep(nanoseconds: 1_600_000_000)
            await MainActor.run {
                withAnimation(.easeInOut(duration: 0.2)) {
                    toastMessage = nil
                }
            }
        }
    }

}

private struct SharedMediaRow: View {
    let item: SharedMediaItem

    var icon: String {
        if item.kind == .location { return "map" }
        switch item.type {
        case .audio: return "waveform"
        case .file: return "doc"
        case .video: return "play.rectangle"
        case .text: return "link"
        default: return "photo"
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(ChatTheme.Color.accent)
                .frame(width: 36, height: 36)
                .background(ChatTheme.Color.accent.opacity(0.12))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 3) {
                Text(fallbackTitle)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(ChatTheme.Color.textPrimary)
                    .lineLimit(1)

                if let preview = secondaryPreview, !preview.isEmpty {
                    Text(preview)
                        .font(.system(size: 12, weight: .regular))
                        .foregroundStyle(ChatTheme.Color.textSecondary)
                        .lineLimit(1)
                }

                HStack(spacing: 6) {
                    Text(item.senderName)
                    if let timestamp = item.timestamp {
                        Text("•")
                        Text(timestamp.formatted(.dateTime.day().month(.abbreviated).hour().minute()))
                    }
                }
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(ChatTheme.Color.textSecondary)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(ChatTheme.Color.textSecondary)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(Color.white.opacity(0.1), lineWidth: 1)
                )
        )
    }

    private var fallbackTitle: String {
        if item.kind == .location { return "Shared Location" }
        switch item.type {
        case .audio: return "Audio Message"
        case .file: return item.fileName ?? "Document"
        case .video: return "Video"
        case .image: return "Photo"
        case .text: return "Link"
        }
    }

    private var secondaryPreview: String? {
        if item.kind == .location {
            return item.caption
        }
        if item.kind == .link {
            return item.url
        }
        if item.type == .file {
            let mime = (item.mimeType ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            return mime.isEmpty ? "Tap to open document" : mime.uppercased()
        }
        if item.type == .audio {
            return "Tap to play in viewer"
        }
        return item.caption
    }
}
