//
//  NotificationsView.swift
//  ThriveUp
//
//  Created on 12/12/25.
//

import SwiftUI

struct NotificationsView: View {
    @Environment(\.dismiss) var dismiss
    
    // Mock notifications for now
    let notifications = [
        NotificationItem(
            id: "1",
            title: "New Event",
            message: "SwiftUI Workshop 2025 is starting tomorrow!",
            timestamp: Date().addingTimeInterval(-3600),
            type: .event
        ),
        NotificationItem(
            id: "2",
            title: "Event Reminder",
            message: "You have an event in 2 hours",
            timestamp: Date().addingTimeInterval(-7200),
            type: .reminder
        ),
        NotificationItem(
            id: "3",
            title: "New Message",
            message: "You have a new message from Tech Events Inc.",
            timestamp: Date().addingTimeInterval(-86400),
            type: .message
        )
    ]
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemBackground)
                    .ignoresSafeArea()
                
                if notifications.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(notifications) { notification in
                                NotificationRow(notification: notification)
                                Divider()
                                    .padding(.leading, 60)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Notifications")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private var emptyState: some View {
        VStack(spacing: 24) {
            Image(systemName: "bell.slash")
                .font(.system(size: 80))
                .foregroundColor(.secondary)
            
            Text("No Notifications")
                .font(.title2)
                .fontWeight(.bold)
            
            Text("You're all caught up!")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .frame(maxHeight: .infinity)
    }
}

// MARK: - Notification Item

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
        case .general: return "info.circle.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .event: return .brandPrimary
        case .reminder: return .orange
        case .message: return .blue
        case .general: return .gray
        }
    }
}

// MARK: - Notification Row

struct NotificationRow: View {
    let notification: NotificationItem
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Icon
            ZStack {
                Circle()
                    .fill(notification.type.color.opacity(0.1))
                    .frame(width: 40, height: 40)
                
                Image(systemName: notification.type.icon)
                    .font(.system(size: 16))
                    .foregroundColor(notification.type.color)
            }
            
            // Content
            VStack(alignment: .leading, spacing: 4) {
                Text(notification.title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                
                Text(notification.message)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
                
                Text(timeAgo(from: notification.timestamp))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color(.systemBackground))
    }
    
    private func timeAgo(from date: Date) -> String {
        let interval = Date().timeIntervalSince(date)
        
        if interval < 60 {
            return "Just now"
        } else if interval < 3600 {
            let minutes = Int(interval / 60)
            return "\(minutes)m ago"
        } else if interval < 86400 {
            let hours = Int(interval / 3600)
            return "\(hours)h ago"
        } else {
            let days = Int(interval / 86400)
            return "\(days)d ago"
        }
    }
}

#Preview {
    NotificationsView()
}
