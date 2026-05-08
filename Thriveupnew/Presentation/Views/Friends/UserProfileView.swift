//
//  UserProfileView.swift
//  ThriveUp
//
//  Cinematic profile page:
//    • Full-bleed hero image with floating chrome buttons
//    • White content sheet that overlaps the hero
//    • Friend status / Connect / Message action row
//    • Orange-pill section headers + capsule chips
//    • Social link cards (LinkedIn, GitHub)
//

import SwiftUI

struct UserProfileView: View {
    let user: UserModel
    @EnvironmentObject var authViewModel: AuthViewModel
    @EnvironmentObject var friendsViewModel: FriendsViewModel
    @Environment(\.dismiss) var dismiss

    @State private var friendshipStatus: FriendshipStatus?
    @State private var isProcessing = false
    @State private var animateEntry = false
    @State private var flashColor: Color = .clear

    // Moderation state (App Store guidelines 1.2 + 5.1.1)
    @State private var showReportSheet = false
    @State private var showBlockConfirmation = false
    @State private var isBlocking = false
    @State private var moderationMessage: String?
    @State private var showModerationToast = false

    // Fixed hero height — evaluated once at view creation so the image
    // never re-measures or "zooms" during scroll bounce, sheet detent
    // changes, or other layout passes.
    private let heroHeight: CGFloat = max(360, UIScreen.main.bounds.height * 0.50)
    private let screenWidth: CGFloat = UIScreen.main.bounds.width

    var body: some View {
        ZStack(alignment: .top) {
            Color(uiColor: .systemGroupedBackground).ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    // 1. Hero image (fixed height, won't stretch)
                    heroSection

                    // 2. Content sheet (overlaps hero)
                    contentSheet
                        .offset(y: -32)
                }
            }
            .ignoresSafeArea(.container, edges: .top)
            .scrollBounceBehavior(.basedOnSize)

            // 3. Floating chrome (close + share)
            floatingChrome
                .padding(.top, 8)
                .padding(.horizontal, 18)
        }
        .navigationBarHidden(true)
        .task {
            await loadFriendshipStatus()
            withAnimation(.spring(response: 0.65, dampingFraction: 0.78).delay(0.05)) {
                animateEntry = true
            }
        }
        .sheet(isPresented: $showReportSheet) {
            ReportContentSheet(
                targetType: "user",
                targetId: user.id,
                targetOwnerId: nil,
                targetDisplayName: user.name
            ) { _ in }
            .environmentObject(authViewModel)
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .alert("Block \(user.name)?", isPresented: $showBlockConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Block", role: .destructive) {
                performBlock()
            }
        } message: {
            Text("They won't be able to message you or see your profile. You can unblock them later from settings.")
        }
        .overlay(alignment: .top) {
            if showModerationToast, let msg = moderationMessage {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 12, weight: .black))
                    Text(msg)
                        .font(.system(size: 13, weight: .heavy))
                }
                .foregroundStyle(Color.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Capsule().fill(Color.black.opacity(0.85)))
                .padding(.top, 60)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
    }

    private func performBlock() {
        guard let currentId = authViewModel.currentUser?.id, !isBlocking else { return }
        isBlocking = true
        let repo = FriendsRepository()
        Task {
            do {
                try await repo.blockUser(currentUserId: currentId, userId: user.id)
                await MainActor.run {
                    isBlocking = false
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    moderationMessage = "User blocked"
                    withAnimation { showModerationToast = true }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        withAnimation { showModerationToast = false }
                        dismiss()
                    }
                }
            } catch {
                await MainActor.run { isBlocking = false }
                print("Block failed: \(error)")
            }
        }
    }

    // MARK: - Hero

    private var heroSection: some View {
        ZStack(alignment: .bottomLeading) {
            // Solid backing so any transparency reads as gray, not white
            Color(uiColor: .systemGray6)
                .frame(width: screenWidth, height: heroHeight)

            // Image — explicit width × height + scaledToFill + clipped
            // ensures it never stretches with scroll bounce.
            Group {
                if let urlString = user.profileImageURL, let url = URL(string: urlString) {
                    AsyncImage(url: url) { image in
                        image
                            .resizable()
                            .scaledToFill()
                    } placeholder: {
                        heroPlaceholder
                    }
                } else {
                    heroPlaceholder
                }
            }
            .frame(width: screenWidth, height: heroHeight)
            .clipped()

            // Soft bottom-only gradient
            LinearGradient(
                colors: [
                    Color.black.opacity(0.72),
                    Color.black.opacity(0.30),
                    Color.clear
                ],
                startPoint: .bottom,
                endPoint: .top
            )
            .frame(width: screenWidth, height: heroHeight * 0.55)
            .frame(maxHeight: .infinity, alignment: .bottom)
            .allowsHitTesting(false)

            // Name overlay (bottom-left)
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 5) {
                    Image(systemName: "building.columns.fill")
                        .font(.system(size: 9, weight: .black))
                    Text(collegeLabel)
                        .font(.system(size: 10, weight: .heavy))
                        .tracking(1)
                        .lineLimit(1)
                }
                .foregroundStyle(Color.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Capsule().fill(Color.thriveOrange))

                Text(user.name)
                    .font(.system(size: 38, weight: .black))
                    .foregroundStyle(Color.white)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .shadow(color: Color.black.opacity(0.45), radius: 6, x: 0, y: 3)
                    .tracking(-0.5)

                if !secondaryInfo.isEmpty {
                    HStack(spacing: 5) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 11, weight: .black))
                        Text(secondaryInfo)
                            .font(.system(size: 12, weight: .heavy))
                            .lineLimit(1)
                    }
                    .foregroundStyle(Color.white.opacity(0.92))
                    .shadow(color: Color.black.opacity(0.35), radius: 4, x: 0, y: 2)
                }
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 48) // room for the overlapping content sheet curve
            .opacity(animateEntry ? 1 : 0)
            .offset(y: animateEntry ? 0 : 12)
        }
        .frame(width: screenWidth, height: heroHeight)
        .clipped()
    }

    private var heroPlaceholder: some View {
        ZStack {
            LinearGradient(
                colors: [Color.thriveOrange.opacity(0.30), Color.thriveOrange.opacity(0.08)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Image(systemName: "person.fill")
                .font(.system(size: 120, weight: .black))
                .foregroundStyle(Color.thriveOrange.opacity(0.45))
        }
    }

    // MARK: - Floating chrome

    private var floatingChrome: some View {
        HStack {
            // Close (left)
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .black))
                    .foregroundStyle(Color.black)
                    .frame(width: 38, height: 38)
                    .background(.ultraThinMaterial, in: Circle())
                    .overlay(Circle().stroke(Color.white.opacity(0.5), lineWidth: 0.5))
            }
            .buttonStyle(ScaleButtonStyle())

            Spacer()

            // More menu (Share / Report / Block)
            Menu {
                ShareLink(item: shareText) {
                    Label("Share", systemImage: "square.and.arrow.up")
                }
                Divider()
                Button {
                    let g = UIImpactFeedbackGenerator(style: .light)
                    g.impactOccurred()
                    showReportSheet = true
                } label: {
                    Label("Report \(user.name.split(separator: " ").first.map(String.init) ?? "user")", systemImage: "exclamationmark.bubble")
                }
                Button(role: .destructive) {
                    let g = UIImpactFeedbackGenerator(style: .medium)
                    g.impactOccurred()
                    showBlockConfirmation = true
                } label: {
                    Label("Block", systemImage: "hand.raised")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 14, weight: .black))
                    .foregroundStyle(Color.black)
                    .frame(width: 38, height: 38)
                    .background(.ultraThinMaterial, in: Circle())
                    .overlay(Circle().stroke(Color.white.opacity(0.5), lineWidth: 0.5))
            }
        }
    }

    // MARK: - Content sheet

    private var contentSheet: some View {
        VStack(spacing: 16) {
            // Action card (friend status + Connect / Message)
            actionCard

            // About
            if let bio = displayedBio, !bio.isEmpty {
                aboutCard(bio: bio)
            }

            // Interests
            if !user.interests.isEmpty {
                chipSectionCard(
                    title: "INTERESTS",
                    icon: "sparkles",
                    accent: Color.thriveOrange,
                    items: user.interests
                )
            }

            // Tech Stack
            if !user.techStack.isEmpty {
                chipSectionCard(
                    title: "TECH STACK",
                    icon: "chevron.left.forwardslash.chevron.right",
                    accent: Color.black,
                    items: user.techStack
                )
            }

            // Links
            if hasAnyLink {
                linksCard
            }

            Color.clear.frame(height: 24)
        }
        .padding(.horizontal, 16)
        .padding(.top, 22)
        .padding(.bottom, 20)
        .background(
            ProfileTopRoundedShape(radius: 32)
                .fill(Color(uiColor: .systemGroupedBackground))
        )
        .opacity(animateEntry ? 1 : 0)
        .offset(y: animateEntry ? 0 : 18)
    }

    // MARK: - Action card

    private var actionCard: some View {
        HStack(spacing: 12) {
            // Status label (left)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    Image(systemName: statusIcon)
                        .font(.system(size: 9, weight: .black))
                    Text(statusKicker.uppercased())
                        .font(.system(size: 10, weight: .heavy))
                        .tracking(1.2)
                }
                .foregroundStyle(statusAccent)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Capsule().fill(statusAccent.opacity(0.10)))

                Text(statusTitle)
                    .font(.system(size: 18, weight: .black))
                    .foregroundStyle(Color.black)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            // Primary action button
            primaryActionButton
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(flashColor == .clear ? Color.black.opacity(0.05) : flashColor.opacity(0.5),
                        lineWidth: flashColor == .clear ? 1 : 2)
        )
        .shadow(color: Color.black.opacity(0.06), radius: 10, x: 0, y: 5)
    }

    @ViewBuilder
    private var primaryActionButton: some View {
        switch friendshipStatus {
        case .accepted:
            HStack(spacing: 6) {
                Image(systemName: "checkmark")
                    .font(.system(size: 12, weight: .black))
                Text("FRIENDS")
                    .font(.system(size: 12, weight: .black))
                    .tracking(1)
            }
            .foregroundStyle(Color.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            .background(
                Capsule().fill(
                    LinearGradient(
                        colors: [Color.green, Color.green.opacity(0.85)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            )
            .shadow(color: Color.green.opacity(0.35), radius: 8, x: 0, y: 4)

        case .pending:
            HStack(spacing: 6) {
                Image(systemName: "clock.fill")
                    .font(.system(size: 11, weight: .black))
                Text("PENDING")
                    .font(.system(size: 12, weight: .black))
                    .tracking(1)
            }
            .foregroundStyle(Color.thriveOrange)
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            .background(Capsule().fill(Color.thriveOrange.opacity(0.12)))
            .overlay(Capsule().stroke(Color.thriveOrange.opacity(0.30), lineWidth: 1))

        default:
            Button {
                triggerFlash(Color.thriveOrange)
                sendRequest()
            } label: {
                ZStack {
                    if isProcessing {
                        ProgressView().tint(Color.white)
                    } else {
                        HStack(spacing: 6) {
                            Image(systemName: "plus")
                                .font(.system(size: 12, weight: .black))
                            Text("CONNECT")
                                .font(.system(size: 12, weight: .black))
                                .tracking(1)
                        }
                    }
                }
                .foregroundStyle(Color.white)
                .padding(.horizontal, 18)
                .padding(.vertical, 11)
                .background(
                    Capsule().fill(
                        LinearGradient(
                            colors: [Color.thriveOrange, Color.thriveOrange.opacity(0.88)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                )
                .shadow(color: Color.thriveOrange.opacity(0.40), radius: 10, x: 0, y: 5)
            }
            .buttonStyle(ScaleButtonStyle())
            .disabled(isProcessing)
        }
    }

    // MARK: - About

    private func aboutCard(bio: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader(title: "ABOUT", icon: "text.alignleft", accent: Color.thriveOrange)

            Text(bio)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Color.black.opacity(0.75))
                .lineSpacing(4)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.black.opacity(0.05), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 4)
    }

    // MARK: - Chip section card

    private func chipSectionCard(title: String, icon: String, accent: Color, items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                sectionHeader(title: title, icon: icon, accent: accent)
                Spacer()
                Text("\(items.count)")
                    .font(.system(size: 12, weight: .heavy))
                    .foregroundStyle(accent)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(accent.opacity(0.10)))
            }

            ProfileFlowLayout(spacing: 8) {
                ForEach(items, id: \.self) { item in
                    Text(item)
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundStyle(accent)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(accent.opacity(0.08)))
                        .overlay(Capsule().stroke(accent.opacity(0.18), lineWidth: 1))
                }
            }
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.black.opacity(0.05), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 4)
    }

    // MARK: - Links card

    private var linksCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionHeader(title: "FIND ME", icon: "link", accent: Color.thriveOrange)

            VStack(spacing: 10) {
                if let linkedin = user.linkedinUrl, !linkedin.isEmpty,
                   let url = URL(string: normalizedURL(linkedin)) {
                    linkRow(url: url, title: "LinkedIn", subtitle: cleanedHandle(linkedin), icon: "link")
                }

                if let github = user.githubUrl, !github.isEmpty,
                   let url = URL(string: normalizedURL(github)) {
                    linkRow(url: url, title: "GitHub", subtitle: cleanedHandle(github), icon: "chevron.left.forwardslash.chevron.right")
                }
            }
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.black.opacity(0.05), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 4)
    }

    private func linkRow(url: URL, title: String, subtitle: String, icon: String) -> some View {
        Link(destination: url) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color.thriveOrange.opacity(0.12))
                        .frame(width: 40, height: 40)
                    Image(systemName: icon)
                        .font(.system(size: 15, weight: .heavy))
                        .foregroundStyle(Color.thriveOrange)
                }

                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.system(size: 14, weight: .heavy))
                        .foregroundStyle(Color.black)
                    Text(subtitle)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.black.opacity(0.55))
                        .lineLimit(1)
                        .truncationMode(.middle)
                }

                Spacer()

                Image(systemName: "arrow.up.right")
                    .font(.system(size: 12, weight: .black))
                    .foregroundStyle(Color.black.opacity(0.45))
            }
            .padding(12)
            .background(Color(uiColor: .systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Section header

    private func sectionHeader(title: String, icon: String, accent: Color) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 9, weight: .black))
            Text(title)
                .font(.system(size: 11, weight: .heavy))
                .tracking(1.4)
        }
        .foregroundStyle(accent)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Capsule().fill(accent.opacity(0.10)))
    }

    // MARK: - Computed

    private var collegeLabel: String {
        let raw = (user.collegeId ?? user.college ?? "").trimmingCharacters(in: .whitespaces)
        return raw.isEmpty ? "STUDENT" : raw.uppercased()
    }

    private var displayedBio: String? {
        if let d = user.description, !d.isEmpty { return d }
        if let b = user.bio, !b.isEmpty { return b }
        return nil
    }

    private var hasAnyLink: Bool {
        (user.linkedinUrl?.isEmpty == false) || (user.githubUrl?.isEmpty == false)
    }

    private var secondaryInfo: String {
        if let college = user.college, !college.isEmpty, college.lowercased() != collegeLabel.lowercased() {
            return college
        }
        return ""
    }

    private var statusAccent: Color {
        switch friendshipStatus {
        case .accepted: return Color.green
        case .pending: return Color.thriveOrange
        default: return Color.thriveOrange
        }
    }

    private var statusIcon: String {
        switch friendshipStatus {
        case .accepted: return "checkmark.seal.fill"
        case .pending: return "clock.fill"
        default: return "person.crop.circle.badge.plus"
        }
    }

    private var statusKicker: String {
        switch friendshipStatus {
        case .accepted: return "Friends"
        case .pending: return "Pending"
        default: return "Action"
        }
    }

    private var statusTitle: String {
        switch friendshipStatus {
        case .accepted: return "You're connected"
        case .pending: return "Request sent"
        default: return "Want to connect?"
        }
    }

    private var shareText: String {
        "Check out \(user.name) on ThriveUp"
    }

    private func normalizedURL(_ raw: String) -> String {
        if raw.hasPrefix("http://") || raw.hasPrefix("https://") { return raw }
        return "https://\(raw)"
    }

    private func cleanedHandle(_ raw: String) -> String {
        var trimmed = raw
        for prefix in ["https://", "http://", "www."] {
            if trimmed.hasPrefix(prefix) { trimmed = String(trimmed.dropFirst(prefix.count)) }
        }
        return trimmed
    }

    // MARK: - Actions

    private func loadFriendshipStatus() async {
        guard let currentUserId = authViewModel.currentUser?.id else { return }
        friendshipStatus = await friendsViewModel.getFriendshipStatus(currentUserId: currentUserId, otherUserId: user.id)
    }

    private func sendRequest() {
        guard let currentUser = authViewModel.currentUser else { return }
        isProcessing = true
        Task {
            await friendsViewModel.sendFriendRequest(from: currentUser, to: user)
            await loadFriendshipStatus()
            await MainActor.run { isProcessing = false }
        }
    }

    private func triggerFlash(_ color: Color) {
        withAnimation(.easeIn(duration: 0.1)) { flashColor = color }
        withAnimation(.easeOut(duration: 0.45).delay(0.2)) { flashColor = .clear }
    }
}

// MARK: - Top-rounded background shape

private struct ProfileTopRoundedShape: Shape {
    var radius: CGFloat = 32

    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: [.topLeft, .topRight],
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}

// MARK: - Flow layout for chips (local copy)

private struct ProfileFlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = computeRows(proposal: proposal, subviews: subviews)
        let height = rows.last?.maxY ?? 0
        return CGSize(width: proposal.width ?? 0, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = computeRows(proposal: proposal, subviews: subviews)
        for row in rows {
            for element in row.elements {
                element.subview.place(at: CGPoint(x: bounds.minX + element.x, y: bounds.minY + element.y), proposal: .unspecified)
            }
        }
    }

    struct Row { var elements: [Element]; var maxY: CGFloat }
    struct Element { var subview: LayoutSubview; var x: CGFloat; var y: CGFloat }

    func computeRows(proposal: ProposedViewSize, subviews: Subviews) -> [Row] {
        var rows: [Row] = []
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var currentRowHeight: CGFloat = 0
        var currentElements: [Element] = []

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)

            if currentX + size.width > (proposal.width ?? 0) {
                rows.append(Row(elements: currentElements, maxY: currentY + currentRowHeight))
                currentX = 0
                currentY += currentRowHeight + spacing
                currentRowHeight = 0
                currentElements = []
            }

            currentElements.append(Element(subview: subview, x: currentX, y: currentY))
            currentX += size.width + spacing
            currentRowHeight = max(currentRowHeight, size.height)
        }

        if !currentElements.isEmpty {
            rows.append(Row(elements: currentElements, maxY: currentY + currentRowHeight))
        }

        return rows
    }
}
