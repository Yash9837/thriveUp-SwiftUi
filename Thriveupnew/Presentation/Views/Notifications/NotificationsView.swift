//
//  NotificationsView.swift
//  ThriveUp
//
//  Created on 12/12/25.
//

import SwiftUI

struct NotificationsView: View {
    @Environment(\.dismiss) var dismiss
    
    // Mock notifications
    @State private var notifications = [
        NotificationItem(
            id: "1",
            title: "SwiftUI Workshop 2025",
            message: "The workshop is starting tomorrow at 10:00 AM. Don't forget your laptop!",
            timestamp: Date().addingTimeInterval(-120), // 2 mins ago
            type: .event
        ),
        NotificationItem(
            id: "2",
            title: "Event Reminder",
            message: "You have an event 'Tech Mixer' coming up in 2 hours.",
            timestamp: Date().addingTimeInterval(-7200),
            type: .reminder
        ),
        NotificationItem(
            id: "3",
            title: "New Message",
            message: "Sarah from Tech Events Inc. sent you a message: 'Hey, are you still coming?'",
            timestamp: Date().addingTimeInterval(-86400),
            type: .message
        )
    ]
    
    @State private var animateEntry = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Apple-like Background (Subtle Gray for contrast with white cards)
                Color(uiColor: .systemGroupedBackground)
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // MARK: - Quirky Header (Clean Premium)
                    HStack(alignment: .center) {
                        Text("Notifications")
                            .font(.system(size: 32, weight: .black))
                            .foregroundStyle(.primary)
                        
                        Spacer()
                        
                        // Close Button
                        Button {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                dismiss()
                            }
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 36, height: 36)
                                .background(Color.black.opacity(0.85)) // Darker for premium feel
                                .clipShape(Circle())
                        }
                        .buttonStyle(ScaleButtonStyle())
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 24)
                    .padding(.bottom, 20)
                    .background(Color(uiColor: .systemGroupedBackground))
                    .zIndex(1)
                    
                    // MARK: - Notification List
                    if notifications.isEmpty {
                        emptyState
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 16) {
                                ForEach(Array(notifications.enumerated()), id: \.element.id) { index, notification in
                                    iOSNotificationCard(notification: notification)
                                        .offset(y: animateEntry ? 0 : 30)
                                        .opacity(animateEntry ? 1 : 0)
                                        .animation(
                                            .spring(response: 0.4, dampingFraction: 0.8)
                                            .delay(Double(index) * 0.08),
                                            value: animateEntry
                                        )
                                }
                            }
                            .padding(.horizontal, 20)
                            .padding(.top, 10)
                            .padding(.bottom, 40)
                        }
                    }
                }
            }
            .navigationBarHidden(true)
            .onAppear {
                withAnimation {
                    animateEntry = true
                }
            }
        }
    }
    
    // MARK: - Empty State
    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
            
            Image(systemName: "bell.slash")
                .font(.system(size: 60))
                .foregroundStyle(Color.secondary.opacity(0.5))
            
            Text("No Notifications")
                .font(.title3)
                .fontWeight(.semibold)
                .foregroundStyle(.primary)
            
            Text("New notifications will appear here.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            
            Spacer()
            Spacer()
        }
        .frame(maxHeight: .infinity)
        .opacity(animateEntry ? 1 : 0)
        .animation(.easeIn.delay(0.2), value: animateEntry)
    }
}

// MARK: - iOS System Style Notification Card (Branded)
struct iOSNotificationCard: View {
    let notification: NotificationItem
    @State private var isPressed = false
    
    var body: some View {
        Button {
            let generator = UIImpactFeedbackGenerator(style: .light)
            generator.impactOccurred()
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                // 1. Header Row
                HStack(spacing: 8) {
                    // Small App Icon style
                    ZStack {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.thriveOrange)
                            .frame(width: 22, height: 22)
                        
                        Image(systemName: notification.type.icon)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white)
                    }
                    
                    Text(headerText(for: notification.type))
                        .font(.system(size: 10, weight: .heavy))
                        .textCase(.uppercase)
                        .foregroundStyle(Color.thriveOrange)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.thriveOrange.opacity(0.1))
                        .clipShape(Capsule())
                        .overlay(
                            Capsule()
                                .stroke(Color.thriveOrange.opacity(0.2), lineWidth: 1)
                        )
                    
                    Spacer()
                    
                    Text(timeAgo(from: notification.timestamp))
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                
                // 2. Content: Title & Body
                VStack(alignment: .leading, spacing: 4) {
                    Text(notification.title)
                        .font(.system(size: 17, weight: .black)) // MATCHING EVENT DETAIL STYLE
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    
                    Text(notification.message)
                        .font(.system(size: 15))
                        .foregroundStyle(.primary.opacity(0.85))
                        .lineLimit(4)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(16)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .shadow(color: Color.black.opacity(0.06), radius: 10, x: 0, y: 5)
        }
        .buttonStyle(ScaleButtonStyle())
    }
    
    private func headerText(for type: NotificationType) -> String {
        switch type {
        case .event: return "New Event"
        case .reminder: return "Event Reminder"
        case .message: return "Message"
        case .general: return "Notification"
        }
    }
    
    private func timeAgo(from date: Date) -> String {
        let interval = Date().timeIntervalSince(date)
        if interval < 60 { return "now" }
        if interval < 3600 { return "\(Int(interval/60))m ago" }
        if interval < 86400 { return "\(Int(interval/3600))h ago" }
        return "\(Int(interval/86400))d ago"
    }
}



// MARK: - Models
struct NotificationItem: Identifiable {
    let id: String
    let title: String
    let message: String
    let timestamp: Date
    let type: NotificationType
}

enum NotificationType {
    case event
    case reminder
    case message
    case general
    
    var icon: String {
        switch self {
        case .event: return "calendar"
        case .reminder: return "bell.fill"
        case .message: return "message.fill"
        case .general: return "cube.box.fill"
        }
    }
}

#Preview {
    NotificationsView()
}
