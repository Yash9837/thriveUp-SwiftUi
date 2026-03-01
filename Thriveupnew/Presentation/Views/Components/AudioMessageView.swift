import SwiftUI
import AVFoundation
import Combine

struct AudioMessageView: View {
    let urlString: String?
    let isCurrentUser: Bool

    @StateObject private var audioPlayer = AudioPlayer()

    var body: some View {
        HStack(spacing: 10) {
            Button {
                audioPlayer.togglePlayback()
            } label: {
                Image(systemName: audioPlayer.isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(isCurrentUser ? .white : .primary)
                    .frame(width: 32, height: 32)
                    .background(isCurrentUser ? Color.white.opacity(0.2) : ChatTheme.Color.surface)
                    .clipShape(Circle())
            }
            .accessibilityLabel(audioPlayer.isPlaying ? "Pause audio message" : "Play audio message")

            VStack(spacing: 6) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(isCurrentUser ? Color.white.opacity(0.35) : Color.gray.opacity(0.28))
                            .frame(height: 4)

                        Capsule()
                            .fill(isCurrentUser ? Color.white : ChatTheme.Color.accent)
                            .frame(width: geo.size.width * CGFloat(audioPlayer.progress), height: 4)
                    }
                }
                .frame(height: 4)

                HStack {
                    Text(audioPlayer.currentTimeFormatted)
                    Spacer()
                    Text(audioPlayer.durationFormatted)
                }
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(isCurrentUser ? .white.opacity(0.85) : .secondary)
            }
            .frame(height: 24)
        }
        .padding(12)
        .frame(width: 220)
        .background(
            isCurrentUser
            ? ChatTheme.Color.outgoingBubble
            : ChatTheme.Color.incomingBubble
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .onAppear {
            if let urlString = urlString, let url = URL(string: urlString) {
                audioPlayer.setupPlayer(url: url)
            }
        }
        .onDisappear {
            audioPlayer.stop()
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Audio message, \(audioPlayer.currentTimeFormatted) elapsed of \(audioPlayer.durationFormatted)")
    }
}

class AudioPlayer: NSObject, ObservableObject {
    private var player: AVPlayer?
    private var timeObserver: Any?

    @Published var isPlaying = false
    @Published var progress: Double = 0.0
    @Published var currentTime: TimeInterval = 0
    @Published var duration: TimeInterval = 0

    var currentTimeFormatted: String {
        formatTime(currentTime)
    }

    var durationFormatted: String {
        formatTime(duration)
    }

    func setupPlayer(url: URL) {
        let playerItem = AVPlayerItem(url: url)
        player = AVPlayer(playerItem: playerItem)

        Task {
            if let duration = try? await playerItem.asset.load(.duration) {
                await MainActor.run {
                    self.duration = CMTimeGetSeconds(duration)
                }
            }
        }

        timeObserver = player?.addPeriodicTimeObserver(forInterval: CMTime(seconds: 0.1, preferredTimescale: 600), queue: .main) { [weak self] time in
            guard let self = self else { return }
            self.currentTime = CMTimeGetSeconds(time)
            if self.duration > 0 {
                self.progress = self.currentTime / self.duration
            }
        }

        NotificationCenter.default.addObserver(self, selector: #selector(playerDidFinishPlaying), name: .AVPlayerItemDidPlayToEndTime, object: playerItem)
    }

    func togglePlayback() {
        if isPlaying {
            player?.pause()
        } else {
            if progress >= 1.0 {
                player?.seek(to: .zero)
            }
            player?.play()
        }
        isPlaying.toggle()
    }

    func stop() {
        player?.pause()
        isPlaying = false
    }

    @objc private func playerDidFinishPlaying() {
        isPlaying = false
        progress = 1.0
        currentTime = duration
    }

    private func formatTime(_ time: TimeInterval) -> String {
        if time.isNaN || time.isInfinite { return "0:00" }
        let minutes = Int(time) / 60
        let seconds = Int(time) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}
