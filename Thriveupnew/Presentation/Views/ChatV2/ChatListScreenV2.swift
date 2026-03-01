import SwiftUI

struct ChatListScreenV2<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(title)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(ChatTokens.Colors.primaryText)
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)

            content()
        }
        .background(ChatTokens.Colors.screenBackground)
    }
}
