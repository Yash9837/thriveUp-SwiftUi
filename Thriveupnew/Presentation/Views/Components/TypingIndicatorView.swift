//
//  TypingIndicatorView.swift
//  ThriveUp
//
//  Created on 12/22/25.
//

import SwiftUI

struct TypingIndicatorView: View {
    @State private var animationOffset: CGFloat = 0
    
    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(Color.gray)
                .frame(width: 8, height: 8)
                .offset(y: animationOffset)
                .animation(
                    Animation.easeInOut(duration: 0.6)
                        .repeatForever(autoreverses: true)
                        .delay(0),
                    value: animationOffset
                )
            
            Circle()
                .fill(Color.gray)
                .frame(width: 8, height: 8)
                .offset(y: animationOffset)
                .animation(
                    Animation.easeInOut(duration: 0.6)
                        .repeatForever(autoreverses: true)
                        .delay(0.2),
                    value: animationOffset
                )
            
            Circle()
                .fill(Color.gray)
                .frame(width: 8, height: 8)
                .offset(y: animationOffset)
                .animation(
                    Animation.easeInOut(duration: 0.6)
                        .repeatForever(autoreverses: true)
                        .delay(0.4),
                    value: animationOffset
                )
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color(.systemGray5))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .onAppear {
            animationOffset = -4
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
                    .font(.caption2)
                    .foregroundColor(.secondary)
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
