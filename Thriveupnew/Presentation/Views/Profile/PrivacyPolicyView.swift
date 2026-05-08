//
//  PrivacyPolicyView.swift
//  ThriveUp
//
//  In-app privacy policy. Mirrors the hosted version at
//  PRIVACY_POLICY.md (which should also be hosted at a public URL
//  before App Store submission).
//

import SwiftUI

struct PrivacyPolicyView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                Color(uiColor: .systemGroupedBackground).ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 22) {
                        header

                        section(title: "1. Information we collect", body:
                            "When you create a ThriveUp account we collect your name, email, college email, phone number (optional), profile photo, college / branch / year, interests and tech stack. When you use the app we collect content you generate (chats, posts, stories, registrations) and basic device diagnostics through Firebase to keep the service reliable."
                        )

                        section(title: "2. How we use it", body:
                            "Your data is used to authenticate you, personalize your event feed, deliver chats and notifications, validate registrations at events, and operate our service. We do not sell your data. We do not run advertising on personal data."
                        )

                        section(title: "3. Who we share it with", body:
                            "Other ThriveUp users see only the parts of your profile you make visible (name, college, photo, interests, tech stack). Event organizers receive your registration details only for events you register for. We use trusted third-party services to operate ThriveUp: Google Firebase (auth, database, storage, push), Apple (Sign in with Apple, push), and Brevo (transactional OTP email)."
                        )

                        section(title: "4. Data security", body:
                            "All traffic uses HTTPS / TLS. Authentication tokens are stored in the iOS Keychain. Cloud Firestore Security Rules enforce per-document access checks tied to your authenticated user ID."
                        )

                        section(title: "5. Your choices", body:
                            "You can edit your profile at any time. You can delete your account inside the app from Profile → Delete Account; this permanently removes your profile, friends, registrations, posts and chat content. You can also email us to request deletion."
                        )

                        section(title: "6. Children", body:
                            "ThriveUp is not directed at children under 13. If you believe a child has provided us with personal information, contact us and we will delete it."
                        )

                        section(title: "7. Changes", body:
                            "We may update this policy from time to time. Material changes will be notified in-app or by email."
                        )

                        section(title: "8. Contact", body:
                            "For privacy questions or requests, write to support@thriveup.app."
                        )

                        Text("Last updated: May 2026")
                            .font(.system(size: 11, weight: .heavy))
                            .tracking(0.5)
                            .foregroundStyle(Color.black.opacity(0.45))
                            .padding(.top, 8)

                        Color.clear.frame(height: 24)
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, 8)
                    .padding(.bottom, 16)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .black))
                            .foregroundStyle(Color.black)
                            .frame(width: 36, height: 36)
                            .background(Circle().fill(Color(uiColor: .systemGray6)))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 5) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 9, weight: .black))
                Text("PRIVACY")
                    .font(.system(size: 10, weight: .heavy))
                    .tracking(1.4)
            }
            .foregroundStyle(Color.thriveOrange)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Capsule().fill(Color.thriveOrange.opacity(0.10)))

            VStack(alignment: .leading, spacing: -2) {
                Text("Your data,")
                    .font(.system(size: 26, weight: .heavy))
                    .foregroundStyle(Color.black)
                Text("your control.")
                    .font(.system(size: 26, weight: .heavy))
                    .foregroundStyle(Color.thriveOrange)
            }

            Text("This page explains what ThriveUp collects, why, and how to delete it.")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Color.black.opacity(0.55))
                .padding(.top, 4)
        }
        .padding(.bottom, 4)
    }

    private func section(title: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 14, weight: .heavy))
                .foregroundStyle(Color.thriveOrange)
            Text(body)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Color.black.opacity(0.78))
                .lineSpacing(4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.black.opacity(0.05), lineWidth: 1)
        )
    }
}

#Preview {
    PrivacyPolicyView()
}
