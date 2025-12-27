//
//  VoiceRecordView.swift
//  ThriveUp
//
//  Created on 12/27/25.
//

import SwiftUI

struct VoiceRecordView: View {
    @ObservedObject var audioRecorder: AudioRecorder
    var onSend: (URL) -> Void
    var onCancel: () -> Void
    
    @State private var waveScales: [CGFloat] = Array(repeating: 0.5, count: 30)
    
    var body: some View {
        VStack(spacing: 24) {
            
            // Timer
            Text(formattedDuration)
                .font(.system(size: 48, weight: .black, design: .monospaced))
                .foregroundStyle(Color.white)
                .shadow(color: .black.opacity(0.2), radius: 10)
                .contentTransition(.numericText())
                .animation(.default, value: audioRecorder.recordingDuration)
            
            // Waveform
            HStack(spacing: 4) {
                ForEach(0..<30) { index in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.thriveOrange)
                        .frame(width: 4, height: 20 + (waveScales[index] * 50))
                }
            }
            .frame(height: 80)
            .padding(.horizontal)
            .onReceive(audioRecorder.$decibels) { decibel in
                updateWaveform(decibel)
            }
            
            // Controls
            HStack(spacing: 40) {
                // Cancel Button
                Button {
                    onCancel()
                } label: {
                    VStack {
                        Image(systemName: "xmark")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(.white)
                        Text("Cancel")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.8))
                    }
                    .frame(width: 70, height: 70)
                    .background(Color.black.opacity(0.3))
                    .clipShape(Circle())
                }
                
                // Send/Stop Button
                Button {
                    audioRecorder.stopRecording()
                    if let url = audioRecorder.recordingURL {
                        onSend(url)
                    }
                } label: {
                    VStack {
                        Image(systemName: "arrow.up")
                            .font(.system(size: 32, weight: .bold))
                            .foregroundStyle(.white)
                    }
                    .frame(width: 90, height: 90)
                    .background(Color.thriveOrange)
                    .clipShape(Circle())
                    .shadow(color: .thriveOrange.opacity(0.5), radius: 20, x: 0, y: 5)
                    .overlay(
                        Circle()
                            .stroke(Color.white.opacity(0.2), lineWidth: 4)
                    )
                }
            }
            .padding(.top, 20)
        }
        .padding(32)
        .background(.ultraThinMaterial)
        .background(Color.black.opacity(0.6))
        .cornerRadius(40)
        .shadow(color: .black.opacity(0.3), radius: 30, x: 0, y: 10)
    }
    
    private var formattedDuration: String {
        let duration = Int(audioRecorder.recordingDuration)
        let minutes = duration / 60
        let seconds = duration % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
    
    private func updateWaveform(_ decibel: Float) {
        // Shift values left
        for i in 0..<29 {
            waveScales[i] = waveScales[i + 1]
        }
        // Add new value at end (randomized slightly based on decibel for visual variety)
        waveScales[29] = CGFloat(decibel) + CGFloat.random(in: -0.1...0.1)
    }
}
