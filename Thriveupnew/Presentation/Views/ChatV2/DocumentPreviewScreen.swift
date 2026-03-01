import SwiftUI
import QuickLook
import UIKit
import WebKit
import CryptoKit

enum DocumentPreviewState: Equatable {
    case idle
    case loading
    case ready
    case error(String)
}

struct DocumentPreviewScreen: View {
    @Environment(\.dismiss) private var dismiss

    let remoteURLString: String
    let fileName: String

    @State private var state: DocumentPreviewState = .idle
    @State private var localURL: URL?
    @State private var showShareSheet = false
    @State private var showOpenInSheet = false

    var body: some View {
        VStack(spacing: 0) {
            header
            content
            actionBar
        }
        .background(ChatTheme.Color.background.ignoresSafeArea())
        .task {
            await ensureLocalFile()
        }
        .sheet(isPresented: $showShareSheet) {
            if let localURL {
                DocumentShareSheet(items: [localURL])
            }
        }
        .sheet(isPresented: $showOpenInSheet) {
            if let localURL {
                DocumentShareSheet(items: [localURL])
            }
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(ChatTheme.Color.accent)
                    .frame(width: 34, height: 34)
                    .background(ChatTheme.Color.surface)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)

            Text(fileName)
                .font(ChatTheme.Typography.rowTitle)
                .foregroundStyle(ChatTheme.Color.textPrimary)
                .lineLimit(1)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.top, 10)
        .padding(.bottom, 8)
    }

    @ViewBuilder
    private var content: some View {
        switch state {
        case .idle, .loading:
            VStack(spacing: 12) {
                ProgressView()
                Text("Loading document...")
                    .font(ChatTheme.Typography.bodyCompact)
                    .foregroundStyle(ChatTheme.Color.textSecondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

        case .error(let message):
            VStack(spacing: 10) {
                Image(systemName: "exclamationmark.triangle")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundStyle(ChatTheme.Color.stateWarning)
                Text("Could not open file")
                    .font(ChatTheme.Typography.captionStrong)
                Text(message)
                    .font(ChatTheme.Typography.caption)
                    .foregroundStyle(ChatTheme.Color.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
                Button("Retry") {
                    Task { await ensureLocalFile(force: true) }
                }
                .buttonStyle(.borderedProminent)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

        case .ready:
            if let localURL {
                if canPreviewWithQuickLook(url: localURL) {
                    QuickLookPreview(url: localURL)
                } else {
                    WebDocumentPreview(url: localURL)
                }
            }
        }
    }

    private var actionBar: some View {
        HStack(spacing: 10) {
            Button {
                Task { await forceDownloadToDocuments() }
            } label: {
                actionPill(icon: "arrow.down.circle", title: "Download")
            }
            .buttonStyle(.plain)
            .disabled(localURL == nil)

            Button {
                showShareSheet = true
            } label: {
                actionPill(icon: "square.and.arrow.up", title: "Share")
            }
            .buttonStyle(.plain)
            .disabled(localURL == nil)

            Button {
                showOpenInSheet = true
            } label: {
                actionPill(icon: "arrow.up.forward.app", title: "Open In")
            }
            .buttonStyle(.plain)
            .disabled(localURL == nil)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }

    private func actionPill(icon: String, title: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
            Text(title)
                .font(ChatTheme.Typography.captionStrong)
        }
        .foregroundStyle(ChatTheme.Color.textPrimary)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(ChatTheme.Color.surface)
        .clipShape(Capsule(style: .continuous))
        .overlay(
            Capsule(style: .continuous)
                .stroke(ChatTheme.Color.separator, lineWidth: 1)
        )
    }

    private func ensureLocalFile(force: Bool = false) async {
        if case .loading = state { return }
        if case .ready = state, !force { return }
        state = .loading
        do {
            let local = try await DocumentDownloadCoordinator.shared.cachedDownload(
                remoteURLString: remoteURLString,
                safeFileName: safeFileName
            )
            localURL = local
            state = .ready
        } catch {
            state = .error(error.localizedDescription)
        }
    }

    private func forceDownloadToDocuments() async {
        guard let localURL else { return }
        do {
            let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
            let destination = docs.appendingPathComponent(safeFileName)
            if FileManager.default.fileExists(atPath: destination.path) {
                try FileManager.default.removeItem(at: destination)
            }
            try FileManager.default.copyItem(at: localURL, to: destination)
            self.localURL = destination
        } catch {
            state = .error("Download failed. Please try again.")
        }
    }

    private var safeFileName: String {
        let trimmed = fileName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            return trimmed
        }
        if let remote = URL(string: remoteURLString)?.lastPathComponent, !remote.isEmpty {
            return remote
        }
        return "Document"
    }

    private func canPreviewWithQuickLook(url: URL) -> Bool {
        let ext = url.pathExtension.lowercased()
        return ["pdf", "doc", "docx", "ppt", "pptx", "xls", "xlsx", "txt", "rtf", "zip"].contains(ext)
    }
}

private actor DocumentDownloadCoordinator {
    static let shared = DocumentDownloadCoordinator()

    private var inFlight: [String: Task<URL, Error>] = [:]

    func cachedDownload(remoteURLString: String, safeFileName: String) async throws -> URL {
        guard let remoteURL = URL(string: remoteURLString) else {
            throw NSError(domain: "DocumentPreview", code: 0, userInfo: [NSLocalizedDescriptionKey: "Invalid document URL"])
        }

        let cacheDir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
            .appendingPathComponent("ChatDocumentCache", isDirectory: true)
        try FileManager.default.createDirectory(at: cacheDir, withIntermediateDirectories: true)

        let cacheKey = digestKey(remoteURLString + "|" + safeFileName)
        let target = cacheDir.appendingPathComponent("\(cacheKey)_\(safeFileName)")
        if FileManager.default.fileExists(atPath: target.path) {
            return target
        }

        if let existingTask = inFlight[cacheKey] {
            return try await existingTask.value
        }

        let task = Task<URL, Error> {
            let (tempURL, _) = try await URLSession.shared.download(from: remoteURL)
            if FileManager.default.fileExists(atPath: target.path) {
                try? FileManager.default.removeItem(at: target)
            }
            try FileManager.default.moveItem(at: tempURL, to: target)
            return target
        }

        inFlight[cacheKey] = task
        defer { inFlight[cacheKey] = nil }
        return try await task.value
    }

    private func digestKey(_ raw: String) -> String {
        let digest = SHA256.hash(data: Data(raw.utf8))
        return digest.compactMap { String(format: "%02x", $0) }.joined()
    }
}

private struct QuickLookPreview: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> QLPreviewController {
        let controller = QLPreviewController()
        controller.dataSource = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: QLPreviewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(url: url)
    }

    final class Coordinator: NSObject, QLPreviewControllerDataSource {
        let url: URL

        init(url: URL) {
            self.url = url
        }

        func numberOfPreviewItems(in controller: QLPreviewController) -> Int {
            1
        }

        func previewController(_ controller: QLPreviewController, previewItemAt index: Int) -> QLPreviewItem {
            url as NSURL
        }
    }
}

private struct WebDocumentPreview: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.scrollView.backgroundColor = .clear
        webView.isOpaque = false
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
    }
}

private struct DocumentShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
