//
//  EventInsightsDetailView.swift
//  ThriveUp
//
//  Cinematic insights view matched to the new aesthetic:
//    • Full-bleed hero image with content sheet that overlaps it
//    • Three unified white stat cards (no solid orange/green/blue panels)
//    • Orange section pills throughout
//    • Attendees list with status pills
//    • Orange-gradient capsule "Scan QR" CTA
//

import SwiftUI
import FirebaseFirestore

struct EventInsightsDetailView: View {
    @Environment(\.dismiss) var dismiss
    @StateObject private var repository = RegistrationRepository()

    let event: EventModel

    @State private var registrations: [RegistrationModel] = []
    @State private var isLoading = true
    @State private var showScanner = false
    @State private var animateEntry = false

    // Fixed hero size — evaluated once, no zoom artifacts
    private let heroHeight: CGFloat = max(360, UIScreen.main.bounds.height * 0.42)
    private let screenWidth: CGFloat = UIScreen.main.bounds.width

    private var totalRegistrations: Int { registrations.count }
    private var confirmedAttendees: Int { registrations.filter { $0.status == "confirmed" }.count }
    private var pendingRegistrations: Int { registrations.filter { $0.status == "pending" }.count }

    var body: some View {
        ZStack(alignment: .top) {
            Color(uiColor: .systemGroupedBackground).ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    heroSection
                    contentSheet.offset(y: -32)
                    Color.clear.frame(height: 110) // room for floating CTA
                }
            }
            .ignoresSafeArea(.container, edges: .top)
            .scrollBounceBehavior(.basedOnSize)

            // Floating close button
            HStack {
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .black))
                        .foregroundStyle(Color.black)
                        .frame(width: 38, height: 38)
                        .background(.ultraThinMaterial, in: Circle())
                        .overlay(Circle().stroke(Color.white.opacity(0.5), lineWidth: 0.5))
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 8)
            .padding(.horizontal, 18)

            // Floating CTA (Scan QR)
            VStack {
                Spacer()
                scanCTA
                    .padding(.horizontal, 20)
                    .padding(.bottom, 18)
                    .opacity(animateEntry ? 1 : 0)
                    .offset(y: animateEntry ? 0 : 60)
            }
        }
        .task { await loadRegistrations() }
        .onAppear {
            withAnimation(.spring(response: 0.65, dampingFraction: 0.78).delay(0.05)) {
                animateEntry = true
            }
        }
        .sheet(isPresented: $showScanner) {
            QRCodeScannerView(event: event)
        }
    }

    // MARK: - Hero

    private var heroSection: some View {
        ZStack(alignment: .bottomLeading) {
            Color(uiColor: .systemGray6)
                .frame(width: screenWidth, height: heroHeight)

            Group {
                if let url = URL(string: event.imageName), url.scheme != nil {
                    AsyncImage(url: url) { image in
                        image.resizable().scaledToFill()
                    } placeholder: {
                        heroPlaceholder
                    }
                } else {
                    Image(event.imageName).resizable().scaledToFill()
                }
            }
            .frame(width: screenWidth, height: heroHeight)
            .clipped()

            LinearGradient(
                colors: [
                    Color.black.opacity(0.78),
                    Color.black.opacity(0.30),
                    Color.clear
                ],
                startPoint: .bottom,
                endPoint: .top
            )
            .frame(width: screenWidth, height: heroHeight * 0.62)
            .frame(maxHeight: .infinity, alignment: .bottom)
            .allowsHitTesting(false)

            VStack(alignment: .leading, spacing: 10) {
                // INSIGHTS pill
                HStack(spacing: 5) {
                    Image(systemName: "chart.bar.fill")
                        .font(.system(size: 9, weight: .black))
                    Text("INSIGHTS")
                        .font(.system(size: 10, weight: .heavy))
                        .tracking(1.2)
                }
                .foregroundStyle(Color.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Capsule().fill(Color.thriveOrange))

                Text(event.title)
                    .font(.system(size: 30, weight: .black))
                    .foregroundStyle(Color.white)
                    .lineLimit(2)
                    .shadow(color: Color.black.opacity(0.45), radius: 6, x: 0, y: 3)
                    .tracking(-0.3)

                HStack(spacing: 6) {
                    Image(systemName: "mappin.and.ellipse")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundStyle(Color.white.opacity(0.92))
                    Text(event.location)
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundStyle(Color.white.opacity(0.95))
                        .lineLimit(1)
                }
                .shadow(color: Color.black.opacity(0.35), radius: 4, x: 0, y: 2)
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 48)
            .opacity(animateEntry ? 1 : 0)
            .offset(y: animateEntry ? 0 : 12)
            .allowsHitTesting(false)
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
            Image(systemName: "calendar")
                .font(.system(size: 76, weight: .black))
                .foregroundStyle(Color.thriveOrange.opacity(0.45))
        }
    }

    // MARK: - Content sheet

    private var contentSheet: some View {
        VStack(spacing: 16) {
            // Stat row
            statsRow

            // Attendees card
            attendeesCard

            Color.clear.frame(height: 8)
        }
        .padding(.horizontal, 16)
        .padding(.top, 22)
        .padding(.bottom, 20)
        .background(
            InsightsTopRoundedShape(radius: 32)
                .fill(Color(uiColor: .systemGroupedBackground))
        )
        .opacity(animateEntry ? 1 : 0)
        .offset(y: animateEntry ? 0 : 18)
    }

    // MARK: - Stats row

    private var statsRow: some View {
        HStack(spacing: 10) {
            statCard(
                value: "\(totalRegistrations)",
                label: "REGISTERED",
                icon: "person.3.fill",
                accent: Color.thriveOrange
            )
            statCard(
                value: "\(confirmedAttendees)",
                label: "CHECKED IN",
                icon: "checkmark.seal.fill",
                accent: Color.green
            )
            statCard(
                value: "\(pendingRegistrations)",
                label: "PENDING",
                icon: "hourglass",
                accent: Color.thriveOrange.opacity(0.7)
            )
        }
    }

    private func statCard(value: String, label: String, icon: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            // Icon circle
            ZStack {
                Circle().fill(accent.opacity(0.12)).frame(width: 32, height: 32)
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .black))
                    .foregroundStyle(accent)
            }

            VStack(alignment: .leading, spacing: 0) {
                Text(value)
                    .font(.system(size: 28, weight: .black))
                    .foregroundStyle(Color.black)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)

                Text(label)
                    .font(.system(size: 9, weight: .heavy))
                    .tracking(0.8)
                    .foregroundStyle(Color.black.opacity(0.55))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.black.opacity(0.05), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 4)
    }

    // MARK: - Attendees card

    private var attendeesCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                sectionHeader(title: "ATTENDEES", icon: "person.2.fill", accent: Color.thriveOrange)
                Spacer()
                if !registrations.isEmpty {
                    Text("\(registrations.count) total")
                        .font(.system(size: 12, weight: .heavy))
                        .foregroundStyle(Color.thriveOrange)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color.thriveOrange.opacity(0.10)))
                }
            }

            if isLoading {
                HStack {
                    Spacer()
                    ProgressView().tint(Color.thriveOrange)
                    Spacer()
                }
                .padding(.vertical, 36)
            } else if registrations.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "person.crop.circle.badge.questionmark")
                        .font(.system(size: 32, weight: .black))
                        .foregroundStyle(Color.thriveOrange.opacity(0.5))
                    Text("No registrations yet")
                        .font(.system(size: 14, weight: .heavy))
                        .foregroundStyle(Color.black.opacity(0.7))
                    Text("They'll show up here as they register.")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Color.black.opacity(0.45))
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 30)
            } else {
                VStack(spacing: 6) {
                    ForEach(registrations.prefix(6)) { registration in
                        InsightRegistrationRow(registration: registration)
                    }

                    if registrations.count > 6 {
                        Text("+\(registrations.count - 6) more")
                            .font(.system(size: 12, weight: .heavy))
                            .foregroundStyle(Color.thriveOrange)
                            .padding(.top, 6)
                    }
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

    // MARK: - Scan CTA

    private var scanCTA: some View {
        Button {
            let g = UIImpactFeedbackGenerator(style: .heavy)
            g.impactOccurred()
            showScanner = true
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "qrcode.viewfinder")
                    .font(.system(size: 16, weight: .black))
                Text("Scan QR Code")
                    .font(.system(size: 17, weight: .bold))
                Spacer(minLength: 0)
                Image(systemName: "arrow.right")
                    .font(.system(size: 14, weight: .black))
            }
            .padding(.horizontal, 20)
            .foregroundStyle(Color.white)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(
                Capsule().fill(
                    LinearGradient(
                        colors: [Color.thriveOrange, Color.thriveOrange.opacity(0.88)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            )
            .shadow(color: Color.thriveOrange.opacity(0.40), radius: 16, x: 0, y: 8)
        }
        .buttonStyle(InsightsPressableStyle())
    }

    // MARK: - Logic

    private func loadRegistrations() async {
        isLoading = true
        do {
            registrations = try await repository.fetchEventRegistrations(eventId: event.id)
            isLoading = false
        } catch {
            print("Error loading registrations: \(error.localizedDescription)")
            isLoading = false
        }
    }
}

// MARK: - Top-rounded background shape

private struct InsightsTopRoundedShape: Shape {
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

// MARK: - Pressable button style

private struct InsightsPressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.easeOut(duration: 0.18), value: configuration.isPressed)
    }
}

// MARK: - Registration row (refreshed)

struct InsightRegistrationRow: View {
    let registration: RegistrationModel

    private var statusColor: Color {
        switch registration.status ?? "pending" {
        case "confirmed": return Color.green
        case "pending": return Color.thriveOrange
        case "cancelled": return Color.red
        default: return Color.black.opacity(0.4)
        }
    }

    private var statusLabel: String {
        (registration.status ?? "pending").uppercased()
    }

    var body: some View {
        HStack(spacing: 12) {
            // Initial avatar
            ZStack {
                Circle().fill(statusColor.opacity(0.15))
                Text(registration.userName.prefix(1).uppercased())
                    .font(.system(size: 14, weight: .black))
                    .foregroundStyle(statusColor)
            }
            .frame(width: 38, height: 38)

            VStack(alignment: .leading, spacing: 2) {
                Text(registration.userName)
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundStyle(Color.black)
                    .lineLimit(1)
                Text(registration.userEmail)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color.black.opacity(0.55))
                    .lineLimit(1)
            }

            Spacer()

            HStack(spacing: 4) {
                Circle().fill(statusColor).frame(width: 5, height: 5)
                Text(statusLabel)
                    .font(.system(size: 9, weight: .heavy))
                    .tracking(0.8)
            }
            .foregroundStyle(statusColor)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Capsule().fill(statusColor.opacity(0.10)))
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    EventInsightsDetailView(
        event: EventModel(
            eventId: "1",
            title: "SwiftUI Workshop",
            category: "Tech and Innovation",
            attendanceCount: 45,
            organizerName: "Tech Events",
            date: "Dec 25, 2025",
            time: "10:00 AM",
            location: "Tech Hub",
            imageName: "event1"
        )
    )
}
