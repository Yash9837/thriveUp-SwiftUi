//
//  TypingIndicatorView.swift
//  ThriveUp
//
//  Created on 12/22/25.
//

import SwiftUI

struct TypingIndicatorView: View {
    @State private var animationOffset: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(ChatTheme.Color.textSecondary.opacity(0.8))
                .frame(width: 8, height: 8)
                .offset(y: animationOffset)
                .animation(
                    Animation.easeInOut(duration: reduceMotion ? ChatTheme.Motion.reduced : 0.6)
                        .repeatForever(autoreverses: true)
                        .delay(0),
                    value: animationOffset
                )
            
            Circle()
                .fill(ChatTheme.Color.textSecondary.opacity(0.8))
                .frame(width: 8, height: 8)
                .offset(y: animationOffset)
                .animation(
                    Animation.easeInOut(duration: reduceMotion ? ChatTheme.Motion.reduced : 0.6)
                        .repeatForever(autoreverses: true)
                        .delay(0.15),
                    value: animationOffset
                )
            
            Circle()
                .fill(ChatTheme.Color.textSecondary.opacity(0.8))
                .frame(width: 8, height: 8)
                .offset(y: animationOffset)
                .animation(
                    Animation.easeInOut(duration: reduceMotion ? ChatTheme.Motion.reduced : 0.6)
                        .repeatForever(autoreverses: true)
                        .delay(0.30),
                    value: animationOffset
                )
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(ChatTheme.Color.incomingBubble)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .onAppear {
            animationOffset = reduceMotion ? 0 : -4
        }
    }
}

struct TypingIndicatorBubble: View {
    let userName: String
    
    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            VStack(alignment: .leading, spacing: 4) {
                TypingIndicatorView()
                
                Text("\(userName) is typing...")
                    .font(ChatTheme.Typography.metadata)
                    .foregroundStyle(.secondary)
            }
            
            Spacer(minLength: 60)
        }
        .padding(.horizontal)
        .padding(.vertical, 4)
    }
}

#Preview {
    VStack(spacing: 20) {
        TypingIndicatorView()
        
        TypingIndicatorBubble(userName: "John")
    }
    .padding()
}
