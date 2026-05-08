//
//  ReportContentSheet.swift
//  ThriveUp
//
//  Reusable report sheet for App Store guideline 1.2 compliance.
//  Used from user profiles, chat detail screens and story viewers.
//

import SwiftUI
import FirebaseFirestore

struct ReportContentSheet: View {
    let targetType: String        // "user", "message", "story", "post"
    let targetId: String
    let targetOwnerId: String?    // nil if reporting a user (targetId is the user)
    let targetDisplayName: String

    let onCompletion: (Bool) -> Void   // true on success

    @EnvironmentObject var authViewModel: AuthViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var selectedReason: String?
    @State private var details: String = ""
    @State private var isSubmitting = false
    @State private var showThanks = false
    @State private var errorMessage: String?
    @State private var showError = false

    @FocusState private var isDetailsFocused: Bool

    private let reasons: [(title: String, icon: String)] = [
        ("Spam or scam", "exclamationmark.bubble.fill"),
        ("Harassment or bullying", "person.crop.circle.badge.xmark"),
        ("Hate speech or symbols", "hand.raised.fill"),
        ("Sexually explicit content", "exclamationmark.shield.fill"),
        ("Violence or threats", "exclamationmark.triangle.fill"),
        ("Misinformation", "questionmark.bubble.fill"),
        ("Impersonation or fake account", "person.fill.questionmark"),
        ("Something else", "ellipsis.circle.fill")
    ]

    var body: some View {
        ZStack {
            Color(uiColor: .systemGroupedBackground).ignoresSafeArea()

            VStack(spacing: 0) {
                header
                    .padding(.horizontal, 22)
                    .padding(.top, 8)
                    .padding(.bottom, 12)
                    .background(Color(uiColor: .systemGroupedBackground))

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 14) {
                        // Reasons
                        sectionHeader("WHY ARE YOU REPORTING?", icon: "questionmark.circle.fill")

                        VStack(spacing: 8) {
                            ForEach(Array(reasons.enumerated()), id: \.offset) { _, item in
                                reasonRow(title: item.title, icon: item.icon)
                            }
                        }

                        // Details
                        if selectedReason != nil {
                            sectionHeader("DETAILS (OPTIONAL)", icon: "text.bubble.fill")
                                .padding(.top, 6)

                            ZStack(alignment: .topLeading) {
                                if details.isEmpty {
                                    Text("Anything else we should know?")
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundStyle(Color.black.opacity(0.35))
                                        .padding(.top, 12)
                                        .padding(.leading, 14)
                                }
                                TextEditor(text: $details)
                                    .font(.system(size: 13, weight: .medium))
                                    .focused($isDetailsFocused)
                                    .frame(minHeight: 100)
                                    .scrollContentBackground(.hidden)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .tint(Color.thriveOrange)
                            }
                            .background(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .fill(Color.white)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .stroke(isDetailsFocused ? Color.thriveOrange.opacity(0.6) : Color.black.opacity(0.10),
                                            lineWidth: isDetailsFocused ? 1.5 : 1)
                            )
                        }

                        Color.clear.frame(height: 12)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
                }

                submitBar
                    .padding(.horizontal, 22)
                    .padding(.top, 12)
                    .padding(.bottom, 18)
                    .background(
                        LinearGradient(
                            colors: [Color(uiColor: .systemGroupedBackground).opacity(0), Color(uiColor: .systemGroupedBackground)],
                            startPoint: .top, endPoint: .bottom
                        )
                    )
            }

            // Thank-you overlay
            if showThanks {
                thankYouOverlay
            }
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .alert("Couldn't submit report", isPresented: $showError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(errorMessage ?? "Please try again.")
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: -2) {
                HStack(spacing: 4) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 8, weight: .black))
                    Text("REPORT")
                        .font(.system(size: 9, weight: .heavy))
                        .tracking(1.4)
                }
                .foregroundStyle(Color.red)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Capsule().fill(Color.red.opacity(0.10)))
                .padding(.bottom, 6)

                HStack(spacing: 5) {
                    Text("Tell us")
                        .font(.system(size: 24, weight: .heavy))
                        .foregroundStyle(Color.black)
                    Text("what's wrong.")
                        .font(.system(size: 24, weight: .heavy))
                        .foregroundStyle(Color.thriveOrange)
                }

                Text("Reporting \(targetDisplayName) — your report stays anonymous to them.")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.black.opacity(0.55))
                    .padding(.top, 2)
            }

            Spacer()

            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .black))
                    .foregroundStyle(Color.black)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(Color.white))
                    .overlay(Circle().stroke(Color.black.opacity(0.06), lineWidth: 1))
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Reason row

    private func reasonRow(title: String, icon: String) -> some View {
        let isSelected = selectedReason == title
        return Button {
            let g = UIImpactFeedbackGenerator(style: .light)
            g.impactOccurred()
            withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                selectedReason = title
            }
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(isSelected ? Color.thriveOrange.opacity(0.15) : Color.black.opacity(0.04))
                        .frame(width: 32, height: 32)
                    Image(systemName: icon)
                        .font(.system(size: 13, weight: .black))
                        .foregroundStyle(isSelected ? Color.thriveOrange : Color.black.opacity(0.55))
                }

                Text(title)
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundStyle(Color.black)
                    .lineLimit(1)

                Spacer()

                Image(systemName: isSelected ? "circle.inset.filled" : "circle")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(isSelected ? Color.thriveOrange : Color.black.opacity(0.20))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.white)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(isSelected ? Color.thriveOrange.opacity(0.4) : Color.black.opacity(0.05),
                            lineWidth: isSelected ? 1.5 : 1)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Section header

    private func sectionHeader(_ title: String, icon: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 9, weight: .black))
            Text(title)
                .font(.system(size: 11, weight: .heavy))
                .tracking(1.4)
        }
        .foregroundStyle(Color.thriveOrange)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Capsule().fill(Color.thriveOrange.opacity(0.10)))
    }

    // MARK: - Submit

    private var submitBar: some View {
        let canSubmit = selectedReason != nil && !isSubmitting
        return Button {
            submit()
        } label: {
            ZStack {
                if isSubmitting {
                    ProgressView().progressViewStyle(.circular).tint(Color.white)
                } else {
                    HStack(spacing: 8) {
                        Image(systemName: "paperplane.fill")
                            .font(.system(size: 13, weight: .black))
                        Text("Submit report")
                            .font(.system(size: 16, weight: .bold))
                        Spacer(minLength: 0)
                        Image(systemName: "checkmark")
                            .font(.system(size: 13, weight: .black))
                    }
                    .padding(.horizontal, 18)
                }
            }
            .foregroundStyle(Color.white)
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(
                Capsule().fill(
                    LinearGradient(
                        colors: canSubmit
                            ? [Color.thriveOrange, Color.thriveOrange.opacity(0.88)]
                            : [Color.thriveOrange.opacity(0.45), Color.thriveOrange.opacity(0.35)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            )
            .shadow(color: Color.thriveOrange.opacity(canSubmit ? 0.40 : 0.10), radius: 14, x: 0, y: 6)
        }
        .buttonStyle(ReportPressableStyle())
        .disabled(!canSubmit)
    }

    private var thankYouOverlay: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
            VStack(spacing: 14) {
                ZStack {
                    Circle().fill(Color.thriveOrange.opacity(0.15)).frame(width: 64, height: 64)
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 30, weight: .black))
                        .foregroundStyle(Color.thriveOrange)
                }
                VStack(spacing: -2) {
                    Text("Got it.")
                        .font(.system(size: 22, weight: .heavy))
                        .foregroundStyle(Color.black)
                    Text("Thank you.")
                        .font(.system(size: 22, weight: .heavy))
                        .foregroundStyle(Color.thriveOrange)
                }
                Text("Our team will review this report.")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.black.opacity(0.55))
                    .multilineTextAlignment(.center)
            }
            .padding(28)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Color.white)
            )
            .padding(28)
        }
        .transition(.opacity.combined(with: .scale(scale: 0.95)))
    }

    // MARK: - Logic

    private func submit() {
        guard let reason = selectedReason,
              let reporterId = authViewModel.currentUser?.id else {
            return
        }
        isSubmitting = true
        let repo = FriendsRepository()
        Task {
            do {
                try await repo.reportContent(
                    reporterId: reporterId,
                    targetType: targetType,
                    targetId: targetId,
                    targetOwnerId: targetOwnerId,
                    reason: reason,
                    details: details.isEmpty ? nil : details
                )
                await MainActor.run {
                    isSubmitting = false
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) {
                        showThanks = true
                    }
                    // Auto-dismiss after 1.5s
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        onCompletion(true)
                        dismiss()
                    }
                }
            } catch {
                await MainActor.run {
                    isSubmitting = false
                    errorMessage = error.localizedDescription
                    showError = true
                }
            }
        }
    }
}

private struct ReportPressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.easeOut(duration: 0.18), value: configuration.isPressed)
    }
}
