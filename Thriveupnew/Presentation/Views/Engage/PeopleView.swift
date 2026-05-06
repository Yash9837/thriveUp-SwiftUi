import SwiftUI

struct PeopleView: View {
    @EnvironmentObject private var authViewModel: AuthViewModel
    @EnvironmentObject private var appState: AppState

    var body: some View {
        NavigationStack {
            ZStack {
                Color(uiColor: .systemGroupedBackground).ignoresSafeArea()

                VStack(spacing: 16) {
                    // Header
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text("People.")
                                    .font(.system(size: 30, weight: .black))
                                    .foregroundStyle(Color.black)
                                    .tracking(-0.5)

                                Image(systemName: "sparkle")
                                    .font(.system(size: 14, weight: .black))
                                    .foregroundStyle(Color.thriveOrange)
                                    .offset(y: -8)
                            }

                            Text("Find your tribe, message your crew.")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Color.black.opacity(0.55))
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 4)

                    // Segmented control (capsule pills)
                    HStack(spacing: 8) {
                        segmentButton(title: "Explore", icon: "globe", tag: 0)
                        segmentButton(title: "Requests", icon: "person.crop.circle.badge.plus", tag: 1)
                        segmentButton(title: "Friends", icon: "person.2.fill", tag: 2)
                    }
                    .padding(6)
                    .background(
                        Capsule().fill(Color.white)
                    )
                    .overlay(
                        Capsule().stroke(Color.black.opacity(0.06), lineWidth: 1)
                    )
                    .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 3)
                    .padding(.horizontal, 20)

                    // Content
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
                }
                .padding(.top, 8)
            }
            .navigationBarHidden(true)
        }
    }

    private func segmentButton(title: String, icon: String, tag: Int) -> some View {
        let isSelected = appState.selectedPeopleSegment == tag
        return Button {
            let g = UIImpactFeedbackGenerator(style: .light)
            g.impactOccurred()
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                appState.selectedPeopleSegment = tag
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 11, weight: .black))
                Text(title)
                    .font(.system(size: 13, weight: .heavy))
            }
            .foregroundStyle(isSelected ? Color.white : Color.black.opacity(0.7))
            .frame(maxWidth: .infinity)
            .frame(height: 36)
            .background(
                Group {
                    if isSelected {
                        Capsule().fill(
                            LinearGradient(
                                colors: [Color.thriveOrange, Color.thriveOrange.opacity(0.88)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    } else {
                        Capsule().fill(Color.clear)
                    }
                }
            )
            .shadow(color: isSelected ? Color.thriveOrange.opacity(0.30) : Color.clear, radius: 8, x: 0, y: 4)
        }
        .buttonStyle(.plain)
    }
}
