//
//  StoryDetailView.swift
//  ThriveUp
//
//  Created on 12/26/25.
//

import SwiftUI
import Combine

struct StoryDetailView: View {
    let story: Story
    @Environment(\.dismiss) var dismiss
    @State private var progress: CGFloat = 0.0
    @State private var isPaused = false
    @State private var showInfo = true
    @State private var animateIn = false
    
    private let duration: TimeInterval = 8.0
    private let timer = Timer.publish(every: 0.05, on: .main, in: .common).autoconnect()
    
    // ThriveUp gradient
    private var thriveGradient: LinearGradient {
        LinearGradient(colors: [Color.thriveOrange, .pink], startPoint: .leading, endPoint: .trailing)
    }
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // MARK: - Background
                Color.black.ignoresSafeArea()
                
                // MARK: - Story Media
                AsyncImage(url: URL(string: story.mediaUrl)) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: geometry.size.width, height: geometry.size.height)
                            .clipped()
                            .overlay {
                                // Premium vignette
                                LinearGradient(
                                    colors: [.black.opacity(0.4), .clear, .clear, .black.opacity(0.5)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            }
                            .scaleEffect(animateIn ? 1 : 1.1)
                            .animation(.easeOut(duration: 0.5), value: animateIn)
                    case .failure:
                        placeholderView
                    case .empty:
                        ZStack {
                            Color.black
                            ProgressView()
                                .tint(.white)
                                .scaleEffect(1.5)
                        }
                    @unknown default:
                        placeholderView
                    }
                }
                .ignoresSafeArea()
                
                // MARK: - Overlay Content
                VStack(spacing: 0) {
                    // Progress Bar
                    progressBar
                        .padding(.top, 60)
                        .padding(.horizontal, 16)
                    
                    // Header
                    headerView
                        .padding(.top, 12)
                        .padding(.horizontal, 16)
                    
                    Spacer()
                    
                    // Event Tag (if exists)
                    if let eventName = story.eventName, !eventName.isEmpty {
                        eventTagView(eventName)
                            .padding(.bottom, 100)
                            .opacity(showInfo ? 1 : 0)
                            .animation(.easeInOut, value: showInfo)
                    }
                }
                .opacity(animateIn ? 1 : 0)
                
                // MARK: - Tap Zones
                HStack(spacing: 0) {
                    // Left tap - Previous (or just pause)
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture {
                            // Could go to previous story in future
                            let generator = UIImpactFeedbackGenerator(style: .light)
                            generator.impactOccurred()
                        }
                        .onLongPressGesture(minimumDuration: 0.1, pressing: { pressing in
                            withAnimation { isPaused = pressing }
                        }, perform: {})
                    
                    // Right tap - Next (dismiss)
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture {
                            let generator = UIImpactFeedbackGenerator(style: .light)
                            generator.impactOccurred()
                            dismiss()
                        }
                        .onLongPressGesture(minimumDuration: 0.1, pressing: { pressing in
                            withAnimation { isPaused = pressing }
                        }, perform: {})
                }
            }
        }
        .ignoresSafeArea()
        .onReceive(timer) { _ in
            guard !isPaused else { return }
            if progress < 1.0 {
                progress += 0.05 / duration
            } else {
                dismiss()
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.4)) {
                animateIn = true
            }
        }
        .gesture(
            DragGesture(minimumDistance: 100)
                .onEnded { value in
                    if value.translation.height > 100 {
                        dismiss()
                    }
                }
        )
    }
    
    // MARK: - Progress Bar
    private var progressBar: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                // Background track
                Capsule()
                    .fill(Color.white.opacity(0.3))
                    .frame(height: 3)
                
                // Progress fill
                Capsule()
                    .fill(thriveGradient)
                    .frame(width: geo.size.width * min(progress, 1.0), height: 3)
                    .shadow(color: Color.thriveOrange.opacity(0.5), radius: 4, x: 0, y: 0)
            }
        }
        .frame(height: 3)
    }
    
    // MARK: - Header
    private var headerView: some View {
        HStack(spacing: 12) {
            // User Avatar with gradient ring
            ZStack {
                Circle()
                    .stroke(thriveGradient, lineWidth: 2)
                    .frame(width: 44, height: 44)
                
                AsyncImage(url: URL(string: story.userImage ?? "")) { img in
                    img.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    Circle().fill(Color.gray.opacity(0.3))
                }
                .frame(width: 38, height: 38)
                .clipShape(Circle())
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(story.userName)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                
                Text(timeAgo(from: story.createdAt))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.6))
            }
            
            Spacer()
            
            // Pause indicator
            if isPaused {
                Text("PAUSED")
                    .font(.system(size: 10, weight: .heavy))
                    .tracking(1)
                    .foregroundStyle(.white.opacity(0.7))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
            }
            
            // Close button
            Button {
                let generator = UIImpactFeedbackGenerator(style: .light)
                generator.impactOccurred()
                dismiss()
            } label: {
                ZStack {
                    Circle()
                        .fill(.ultraThinMaterial)
                        .frame(width: 36, height: 36)
                    
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                }
            }
        }
    }
    
    // MARK: - Event Tag
    private func eventTagView(_ eventName: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "ticket.fill")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(Color.thriveOrange)
            
            Text(eventName)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
        .clipShape(Capsule())
        .overlay(
            Capsule()
                .stroke(Color.thriveOrange.opacity(0.3), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.3), radius: 10, x: 0, y: 5)
    }
    
    // MARK: - Placeholder
    private var placeholderView: some View {
        ZStack {
            Color.black
            VStack(spacing: 16) {
                Image(systemName: "photo")
                    .font(.system(size: 50))
                    .foregroundStyle(.gray)
                Text("Unable to load")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.gray)
            }
        }
    }
    
    // MARK: - Time Ago Helper
    private func timeAgo(from date: Date) -> String {
        let now = Date()
        let diff = now.timeIntervalSince(date)
        
        if diff < 60 {
            return "Just now"
        } else if diff < 3600 {
            let mins = Int(diff / 60)
            return "\(mins)m ago"
        } else {
            let hours = Int(diff / 3600)
            return "\(hours)h ago"
        }
    }
}
