import SwiftUI
import PhotosUI
import Photos
import Speech
import AVFoundation
import Combine
import UniformTypeIdentifiers
import CoreLocation
import UIKit

struct AttachmentActionDescriptor: Identifiable, Hashable {
    enum Capability {
        case camera
        case photoLibrary
        case document
        case location
        case voiceRecording
    }

    let id: Capability
    let title: String
    let icon: String
}

struct ComposerV2: View {
    @ObservedObject var viewModel: ChatViewModel
    @Binding var isMediaMenuOpen: Bool
    @Binding var selectedItem: PhotosPickerItem?
    var isInputFocused: FocusState<Bool>.Binding

    @State private var showAttachmentMenu = false
    @State private var showFileImporter = false
    @StateObject private var transcriber = SpeechTranscriber()
    @StateObject private var audioRecorder = AudioMessageRecorder()
    @StateObject private var locationProvider = CurrentLocationProvider()
    @State private var baseDraftBeforeTranscription = ""
    @State private var showEmojiPicker = false
    @State private var showPhotoPicker = false
    @State private var showLocationModePicker = false
    @State private var showPermissionAlert = false
    @State private var permissionAlertTitle = "Permission Needed"
    @State private var permissionAlertMessage = ""

    private let quickEmojis: [String] = ["😀", "😂", "😍", "🙏", "🔥", "👍", "❤️", "🎉", "😎", "🤝", "🙌", "💯"]
    private let actions: [AttachmentActionDescriptor] = [
        .init(id: .camera, title: "Camera", icon: "camera.fill"),
        .init(id: .photoLibrary, title: "Photo Library", icon: "photo.fill"),
        .init(id: .document, title: "Document", icon: "doc.fill"),
        .init(id: .location, title: "Location", icon: "location.fill"),
        .init(id: .voiceRecording, title: "Voice Recording", icon: "mic.fill")
    ]

    var onOpenCamera: () -> Void
    var onSend: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            if !activeUploadStates.isEmpty {
                uploadProgressStrip
            }

            if let replying = viewModel.replyingToMessage {
                HStack(alignment: .center, spacing: 10) {
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(ChatTheme.Color.accent)
                        .frame(width: 3, height: 36)

                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text("Replying to")
                                .font(ChatTheme.Typography.metaCompact)
                                .foregroundStyle(ChatTheme.Color.textSecondary)
                            Text(replySenderName(for: replying))
                                .font(ChatTheme.Typography.captionStrong)
                                .foregroundStyle(ChatTheme.Color.accent)
                                .lineLimit(1)
                        }
                        Text(replyPreviewText(for: replying))
                            .font(ChatTheme.Typography.caption)
                            .foregroundStyle(ChatTheme.Color.textSecondary)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 0)

                    Button {
                        viewModel.clearReply()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(ChatTheme.Color.textSecondary)
                            .frame(width: 22, height: 22)
                            .background(ChatTheme.Color.elevatedSurface)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(ChatTheme.Color.surface)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(ChatTheme.Color.separator, lineWidth: 1)
                )
                .padding(.horizontal, 12)
            }

            if showEmojiPicker {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(quickEmojis, id: \.self) { emoji in
                            Button {
                                viewModel.currentMessage += emoji
                                viewModel.updateTypingIndicator()
                                isInputFocused.wrappedValue = true
                            } label: {
                                Text(emoji)
                                    .font(.system(size: 28))
                                    .frame(width: 40, height: 40)
                                    .background(ChatTheme.Color.elevatedSurface)
                                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 8)
                }
                .background(ChatTheme.Color.surface)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(ChatTheme.Color.separator, lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.10), radius: 8, y: 3)
                .padding(.horizontal, 12)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            HStack(alignment: .bottom, spacing: 8) {
                Button {
                    isInputFocused.wrappedValue = false
                    isMediaMenuOpen = false
                    withAnimation(.easeOut(duration: ChatTheme.Motion.fast)) {
                        showEmojiPicker = false
                    }
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
                        showAttachmentMenu.toggle()
                    }
                } label: {
                    Image(systemName: showAttachmentMenu ? "xmark" : "plus")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(ChatTheme.Color.accent)
                        .frame(width: 34, height: 34)
                        .background(ChatTheme.Color.surface)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)

                HStack(spacing: 8) {
                    TextField("Type a message", text: $viewModel.currentMessage, axis: .vertical)
                        .lineLimit(1...6)
                        .font(ChatTheme.Typography.bodyCompact)
                        .focused(isInputFocused)
                        .onChange(of: viewModel.currentMessage) { _ in
                            viewModel.updateTypingIndicator()
                        }

                    if viewModel.currentMessage.isEmpty {
                        Button {
                            withAnimation(.easeOut(duration: ChatTheme.Motion.fast)) {
                                showAttachmentMenu = false
                                showEmojiPicker.toggle()
                            }
                            if showEmojiPicker {
                                isInputFocused.wrappedValue = false
                            } else {
                                isInputFocused.wrappedValue = true
                            }
                        } label: {
                            Image(systemName: "face.smiling")
                                .font(.system(size: 18, weight: .regular))
                                .foregroundStyle(showEmojiPicker ? ChatTheme.Color.accent : ChatTheme.Color.textSecondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(ChatTheme.Color.surface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(ChatTheme.Color.separator, lineWidth: 1)
                )

                if viewModel.currentMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || transcriber.isRecording {
                    Button {
                        if transcriber.isRecording {
                            transcriber.stop()
                        } else {
                            baseDraftBeforeTranscription = viewModel.currentMessage.trimmingCharacters(in: .whitespacesAndNewlines)
                            showAttachmentMenu = false
                            transcriber.start()
                        }
                    } label: {
                        Image(systemName: transcriber.isRecording ? "stop.circle.fill" : "mic.fill")
                            .font(.system(size: 20, weight: .regular))
                            .foregroundStyle(transcriber.isRecording ? .red : ChatTheme.Color.accent)
                            .frame(width: 34, height: 34)
                    }
                    .buttonStyle(.plain)
                } else {
                    Button {
                        transcriber.stop()
                        onSend()
                    } label: {
                        Image(systemName: "paperplane.fill")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                            .background(ChatTheme.Color.accent)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .transition(.scale.combined(with: .opacity))
                }
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 8)
            .animation(.easeOut(duration: ChatTheme.Motion.sendButtonSwap), value: viewModel.currentMessage.isEmpty)
        }
        .padding(.top, 2)
        .overlay(alignment: .bottomLeading) {
            if showAttachmentMenu {
                ZStack(alignment: .bottomLeading) {
                    Color.clear
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .allowsHitTesting(false)

                    attachmentMenuCard
                        .padding(.leading, 12)
                        .padding(.bottom, 56)
                        .allowsHitTesting(true)
                }
                .transition(.opacity)
            }
        }
        .onChange(of: selectedItem) { item in
            if item != nil {
                withAnimation(.easeOut(duration: ChatTheme.Motion.fast)) {
                    showAttachmentMenu = false
                    showEmojiPicker = false
                }
            }
        }
        .onChange(of: isInputFocused.wrappedValue) { focused in
            if focused && showEmojiPicker {
                withAnimation(.easeOut(duration: ChatTheme.Motion.fast)) {
                    showEmojiPicker = false
                }
            }
        }
        .fileImporter(
            isPresented: $showFileImporter,
            allowedContentTypes: [.item],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                guard let url = urls.first else { return }
                let accessed = url.startAccessingSecurityScopedResource()
                Task {
                    await viewModel.sendFile(url: url)
                    if accessed {
                        url.stopAccessingSecurityScopedResource()
                    }
                }
            case .failure:
                return
            }
        }
        .photosPicker(
            isPresented: $showPhotoPicker,
            selection: $selectedItem,
            matching: .images
        )
        .alert(permissionAlertTitle, isPresented: $showPermissionAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Open Settings") {
                guard let settingsURL = URL(string: UIApplication.openSettingsURLString) else { return }
                UIApplication.shared.open(settingsURL)
            }
        } message: {
            Text(permissionAlertMessage)
        }
        .confirmationDialog("Share Location", isPresented: $showLocationModePicker, titleVisibility: .visible) {
            Button("Current Location") {
                shareLocation(duration: nil)
            }
            Button("Live (15 minutes)") {
                shareLocation(duration: 15 * 60)
            }
            Button("Live (1 hour)") {
                shareLocation(duration: 60 * 60)
            }
            Button("Live (8 hours)") {
                shareLocation(duration: 8 * 60 * 60)
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Choose static or live location sharing")
        }
        .onChange(of: transcriber.transcript) { text in
            guard !text.isEmpty else { return }
            if baseDraftBeforeTranscription.isEmpty {
                viewModel.currentMessage = text
            } else {
                viewModel.currentMessage = "\(baseDraftBeforeTranscription) \(text)"
            }
            viewModel.updateTypingIndicator()
        }
        .onDisappear {
            transcriber.stop()
            _ = audioRecorder.stop(discard: true)
            showAttachmentMenu = false
            showEmojiPicker = false
        }
    }

    private var activeUploadStates: [ChatUploadProgressState] {
        viewModel.uploadProgressByClientMessageId.values
            .sorted { $0.updatedAtMs > $1.updatedAtMs }
    }

    private var uploadProgressStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(activeUploadStates) { state in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Image(systemName: uploadIcon(for: state.attachmentKind))
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(ChatTheme.Color.accent)
                            Text(uploadLabel(for: state))
                                .font(ChatTheme.Typography.metaCompact.weight(.semibold))
                                .foregroundStyle(state.stage == "failed" ? .red : ChatTheme.Color.textPrimary)
                                .lineLimit(1)
                        }
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(ChatTheme.Color.separator.opacity(0.35))
                                Capsule()
                                    .fill(state.stage == "failed" ? Color.red : ChatTheme.Color.accent)
                                    .frame(width: max(6, geo.size.width * max(0.03, min(state.progress, 1))))
                            }
                        }
                        .frame(width: 124, height: 4)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(ChatTheme.Color.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(ChatTheme.Color.separator, lineWidth: 1)
                    )
                }
            }
            .padding(.horizontal, 12)
        }
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    private func uploadIcon(for kind: String) -> String {
        switch kind.lowercased() {
        case "image": return "photo.fill"
        case "video": return "video.fill"
        case "audio": return "waveform"
        case "file": return "doc.fill"
        default: return "paperclip"
        }
    }

    private func uploadLabel(for state: ChatUploadProgressState) -> String {
        switch state.stage {
        case "queued":
            return "Queued"
        case "uploading":
            return "Sending..."
        case "sent":
            return "Sent"
        case "failed":
            return "Failed"
        default:
            return "Sending..."
        }
    }

    private var attachmentMenuCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                requestCameraAndOpen()
            } label: {
                attachActionRow(icon: actions[0].icon, title: actions[0].title)
            }
            .buttonStyle(.plain)

            Button {
                requestPhotoLibraryAndOpen()
            } label: {
                attachActionRow(icon: actions[1].icon, title: actions[1].title)
            }
            .buttonStyle(.plain)

            Button {
                showFileImporter = true
                withAnimation(.easeOut(duration: ChatTheme.Motion.fast)) {
                    showAttachmentMenu = false
                }
            } label: {
                attachActionRow(icon: actions[2].icon, title: actions[2].title)
            }
            .buttonStyle(.plain)

            Button {
                withAnimation(.easeOut(duration: ChatTheme.Motion.fast)) {
                    showAttachmentMenu = false
                }
                showLocationModePicker = true
            } label: {
                attachActionRow(icon: actions[3].icon, title: actions[3].title)
            }
            .buttonStyle(.plain)

            Button {
                if audioRecorder.isRecording {
                    if let recordedURL = audioRecorder.stop() {
                        Task { await viewModel.sendAudio(url: recordedURL) }
                    }
                    withAnimation(.easeOut(duration: ChatTheme.Motion.fast)) {
                        showAttachmentMenu = false
                    }
                } else {
                    audioRecorder.start()
                }
            } label: {
                attachActionRow(
                    icon: audioRecorder.isRecording ? "stop.fill" : "mic.fill",
                    title: audioRecorder.isRecording ? "Stop & Send Voice" : "Voice Recording"
                )
            }
            .buttonStyle(.plain)
        }
        .padding(10)
        .fixedSize(horizontal: true, vertical: false)
        .background(ChatTheme.Color.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(ChatTheme.Color.separator, lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.12), radius: 12, y: 6)
    }

    private func replySenderName(for message: ChatMessage) -> String {
        if message.senderId == viewModel.currentUserId {
            return "You"
        }

        if let chat = viewModel.chat {
            if let index = chat.participantIds.firstIndex(of: message.senderId),
               index < chat.participantNames.count {
                let mapped = chat.participantNames[index].trimmingCharacters(in: .whitespacesAndNewlines)
                if !mapped.isEmpty {
                    return mapped
                }
            }

            if chat.type == "direct" {
                let directName = chat.otherParticipantName(currentUserId: viewModel.currentUserId)
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                if !directName.isEmpty && directName.lowercased() != "unknown" {
                    return directName
                }
            }
        }

        let cleaned = message.senderName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleaned.isEmpty {
            return cleaned
        }
        return "Member"
    }

    private func replyPreviewText(for message: ChatMessage) -> String {
        let cleaned = message.content.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleaned.isEmpty {
            return cleaned
        }
        return "Message"
    }

    private func attachActionRow(icon: String, title: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(ChatTheme.Color.accent)
                .frame(width: 22, height: 22)
                .background(ChatTheme.Color.accent.opacity(0.14))
                .clipShape(Circle())

            Text(title)
                .font(ChatTheme.Typography.captionStrong)
                .foregroundStyle(ChatTheme.Color.textPrimary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(ChatTheme.Color.elevatedSurface)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .fixedSize(horizontal: true, vertical: false)
    }

    private func requestCameraAndOpen() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            withAnimation(.easeOut(duration: ChatTheme.Motion.fast)) {
                showAttachmentMenu = false
            }
            onOpenCamera()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    if granted {
                        withAnimation(.easeOut(duration: ChatTheme.Motion.fast)) {
                            showAttachmentMenu = false
                        }
                        onOpenCamera()
                    } else {
                        presentPermissionAlert(
                            title: "Camera Access Needed",
                            message: "Allow camera access in Settings to capture photos."
                        )
                    }
                }
            }
        case .denied, .restricted:
            presentPermissionAlert(
                title: "Camera Access Needed",
                message: "Allow camera access in Settings to capture photos."
            )
        @unknown default:
            presentPermissionAlert(
                title: "Camera Unavailable",
                message: "Camera access is not available right now."
            )
        }
    }

    private func requestPhotoLibraryAndOpen() {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        switch status {
        case .authorized, .limited:
            withAnimation(.easeOut(duration: ChatTheme.Motion.fast)) {
                showAttachmentMenu = false
            }
            showPhotoPicker = true
        case .notDetermined:
            PHPhotoLibrary.requestAuthorization(for: .readWrite) { newStatus in
                DispatchQueue.main.async {
                    if newStatus == .authorized || newStatus == .limited {
                        withAnimation(.easeOut(duration: ChatTheme.Motion.fast)) {
                            showAttachmentMenu = false
                        }
                        showPhotoPicker = true
                    } else {
                        presentPermissionAlert(
                            title: "Photo Library Access Needed",
                            message: "Allow photo library access in Settings to pick media."
                        )
                    }
                }
            }
        case .denied, .restricted:
            presentPermissionAlert(
                title: "Photo Library Access Needed",
                message: "Allow photo library access in Settings to pick media."
            )
        @unknown default:
            presentPermissionAlert(
                title: "Photo Library Unavailable",
                message: "Photo library access is not available right now."
            )
        }
    }

    private func presentPermissionAlert(title: String, message: String) {
        permissionAlertTitle = title
        permissionAlertMessage = message
        showPermissionAlert = true
    }

    private func shareLocation(duration: TimeInterval?) {
        Task {
            if let coordinate = await locationProvider.requestCurrentLocation() {
                await viewModel.sendLocation(
                    latitude: coordinate.latitude,
                    longitude: coordinate.longitude,
                    liveDuration: duration
                )
            } else {
                presentPermissionAlert(
                    title: "Location Access Needed",
                    message: "Allow location access in Settings to share your current location."
                )
            }
        }
    }
}

private final class CurrentLocationProvider: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var continuation: CheckedContinuation<CLLocationCoordinate2D?, Never>?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    func requestCurrentLocation() async -> CLLocationCoordinate2D? {
        if let existing = manager.location?.coordinate {
            return existing
        }

        let status = manager.authorizationStatus
        if status == .notDetermined {
            manager.requestWhenInUseAuthorization()
        } else if status == .denied || status == .restricted {
            return nil
        }

        return await withCheckedContinuation { continuation in
            self.continuation = continuation
            manager.requestLocation()
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        continuation?.resume(returning: locations.last?.coordinate)
        continuation = nil
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        continuation?.resume(returning: nil)
        continuation = nil
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        if status == .denied || status == .restricted {
            continuation?.resume(returning: nil)
            continuation = nil
        }
    }
}

private final class AudioMessageRecorder: ObservableObject {
    @Published var isRecording = false
    private var recorder: AVAudioRecorder?
    private var outputURL: URL?

    func start() {
        AVAudioSession.sharedInstance().requestRecordPermission { [weak self] granted in
            guard let self, granted else { return }
            DispatchQueue.main.async {
                self.beginRecording()
            }
        }
    }

    func stop(discard: Bool = false) -> URL? {
        recorder?.stop()
        recorder = nil
        isRecording = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        defer { outputURL = nil }
        if discard { return nil }
        return outputURL
    }

    private func beginRecording() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
            try session.setActive(true, options: .notifyOthersOnDeactivation)

            let file = FileManager.default.temporaryDirectory
                .appendingPathComponent("voice-\(UUID().uuidString).m4a")

            let settings: [String: Any] = [
                AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                AVSampleRateKey: 12_000,
                AVNumberOfChannelsKey: 1,
                AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
            ]

            let recorder = try AVAudioRecorder(url: file, settings: settings)
            recorder.record()
            self.recorder = recorder
            self.outputURL = file
            self.isRecording = true
        } catch {
            _ = stop(discard: true)
        }
    }
}

private final class SpeechTranscriber: ObservableObject {
    @Published var transcript: String = ""
    @Published var isRecording = false

    private let audioEngine = AVAudioEngine()
    private let speechRecognizer = SFSpeechRecognizer(locale: Locale.current)
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?

    func start() {
        requestPermissions { [weak self] granted in
            guard let self, granted else { return }
            self.beginRecognition()
        }
    }

    func stop() {
        if audioEngine.isRunning {
            audioEngine.stop()
            audioEngine.inputNode.removeTap(onBus: 0)
        }
        recognitionRequest?.endAudio()
        recognitionTask?.cancel()
        recognitionTask = nil
        recognitionRequest = nil
        isRecording = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func requestPermissions(_ completion: @escaping (Bool) -> Void) {
        SFSpeechRecognizer.requestAuthorization { speechStatus in
            AVAudioSession.sharedInstance().requestRecordPermission { micGranted in
                DispatchQueue.main.async {
                    completion(speechStatus == .authorized && micGranted)
                }
            }
        }
    }

    private func beginRecognition() {
        stop()

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker, .duckOthers])
            try session.setActive(true, options: .notifyOthersOnDeactivation)

            let request = SFSpeechAudioBufferRecognitionRequest()
            request.shouldReportPartialResults = true
            recognitionRequest = request

            let inputNode = audioEngine.inputNode
            let format = inputNode.outputFormat(forBus: 0)
            inputNode.removeTap(onBus: 0)
            inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
                self?.recognitionRequest?.append(buffer)
            }

            audioEngine.prepare()
            try audioEngine.start()
            isRecording = true
            transcript = ""

            recognitionTask = speechRecognizer?.recognitionTask(with: request) { [weak self] result, error in
                guard let self else { return }
                if let result {
                    DispatchQueue.main.async {
                        self.transcript = result.bestTranscription.formattedString
                    }
                    if result.isFinal {
                        DispatchQueue.main.async { self.stop() }
                    }
                }
                if error != nil {
                    DispatchQueue.main.async { self.stop() }
                }
            }
        } catch {
            stop()
        }
    }
}
