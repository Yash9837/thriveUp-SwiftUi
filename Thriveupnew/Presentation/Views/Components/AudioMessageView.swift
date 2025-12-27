//
//  AudioMessageView.swift
//  ThriveUp
//
//  Created on 12/27/25.
//

import SwiftUI
import AVFoundation
import Combine

struct AudioMessageView: View {
    let urlString: String?
    let isCurrentUser: Bool
    
    @StateObject private var audioPlayer = AudioPlayer()
    
    var body: some View {
        HStack(spacing: 12) {
            Button {
                audioPlayer.togglePlayback()
            } label: {
                ZStack {
                    Circle()
                        .fill(isCurrentUser ? Color.white.opacity(0.2) : Color.blue.opacity(0.1))
                        .frame(width: 36, height: 36)
                    
                    Image(systemName: audioPlayer.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(isCurrentUser ? .white : .primary)
                }
            }
            
            VStack(spacing: 6) {
                // Waveform / Progress Line
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(isCurrentUser ? Color.white.opacity(0.3) : Color.gray.opacity(0.3))
                            .frame(height: 4)
                        
                        Capsule()
                            .fill(isCurrentUser ? Color.white : Color.blue)
                            .frame(width: geo.size.width * CGFloat(audioPlayer.progress), height: 4)
                    }
                }
                .frame(height: 4)
                
                HStack {
                    Text(audioPlayer.currentTimeFormatted)
                    Spacer()
                    Text(audioPlayer.durationFormatted)
                }
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(isCurrentUser ? .white.opacity(0.8) : .secondary)
            }
            .frame(height: 24)
        }
        .padding(12)
        .frame(width: 220)
        .background(isCurrentUser ? Color.green : Color(uiColor: .systemGray5))
        .cornerRadius(18)
        .onAppear {
            if let urlString = urlString, let url = URL(string: urlString) {
                audioPlayer.setupPlayer(url: url)
            }
        }
        .onDisappear {
            audioPlayer.stop()
        }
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
        
        // Get duration
        Task {
            if let duration = try? await playerItem.asset.load(.duration) {
                await MainActor.run {
                    self.duration = CMTimeGetSeconds(duration)
                }
            }
        }
        
        // Observe progress
        timeObserver = player?.addPeriodicTimeObserver(forInterval: CMTime(seconds: 0.1, preferredTimescale: 600), queue: .main) { [weak self] time in
            guard let self = self else { return }
            self.currentTime = CMTimeGetSeconds(time)
            if self.duration > 0 {
                self.progress = self.currentTime / self.duration
            }
        }
        
        // Observe end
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
