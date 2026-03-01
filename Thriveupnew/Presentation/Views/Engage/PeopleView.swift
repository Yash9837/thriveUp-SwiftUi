import SwiftUI

struct PeopleView: View {
    @EnvironmentObject private var authViewModel: AuthViewModel
    @EnvironmentObject private var appState: AppState

    var body: some View {
        NavigationStack {
            ZStack {
                ChatTheme.Color.backgroundGradient.ignoresSafeArea()

                VStack(spacing: ChatTheme.Space.medium) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("People")
                                .font(ChatTheme.Typography.titleLarge)
                                .foregroundStyle(ChatTheme.Color.textPrimary)
                            Text("Explore, requests, and trusted network")
                                .font(ChatTheme.Typography.caption)
                                .foregroundStyle(ChatTheme.Color.textSecondary)
                        }
                        Spacer()
                    }

                    HStack(spacing: 10) {
                        segmentButton(title: "Explore", tag: 0)
                        segmentButton(title: "Requests", tag: 1)
                        segmentButton(title: "Friends", tag: 2)
                    }

                    Group {
                        switch appState.selectedPeopleSegment {
                        case 1:
                            FriendRequestsView()
                                .environmentObject(authViewModel)
                        case 2:
                            FriendsListView()
                                .environmentObject(authViewModel)
                        default:
                            UserSearchView()
                                .environmentObject(authViewModel)
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: ChatTheme.Radius.largeCard, style: .continuous))
                }
                .padding(.horizontal, ChatTheme.Space.large)
                .padding(.top, ChatTheme.Space.medium)
            }
            .navigationBarHidden(true)
        }
    }

    private func segmentButton(title: String, tag: Int) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.18)) {
                appState.selectedPeopleSegment = tag
            }
        } label: {
            Text(title)
                .font(ChatTheme.Typography.captionStrong)
                .foregroundStyle(appState.selectedPeopleSegment == tag ? .white : ChatTheme.Color.textPrimary)
                .frame(maxWidth: .infinity)
                .frame(height: 38)
                .background(appState.selectedPeopleSegment == tag ? ChatTheme.Color.accent : ChatTheme.Color.elevatedSurface)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
