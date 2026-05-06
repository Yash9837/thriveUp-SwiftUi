//
//  RegistrationDetailView.swift
//  ThriveUp
//
//  Cinematic registrant detail matched to the new aesthetic:
//    • Full-bleed profile hero with orange overlay
//    • Content sheet that overlaps hero
//    • Unified white cards with orange section pills
//    • Clean detail rows with orange-tinted icons
//

import SwiftUI

struct RegistrationDetailView: View {
    let registration: RegistrationModel
    let eventName: String
    let userImage: String?
    @Binding var isPresented: Bool

    @State private var animateEntry = false

    // Fixed hero size — evaluated once
    private let heroHeight: CGFloat = max(320, UIScreen.main.bounds.height * 0.40)
    private let screenWidth: CGFloat = UIScreen.main.bounds.width

    var body: some View {
        ZStack(alignment: .top) {
            Color(uiColor: .systemGroupedBackground).ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    heroSection
                    contentSheet.offset(y: -32)
                    Color.clear.frame(height: 24)
                }
            }
            .ignoresSafeArea(.container, edges: .top)
            .scrollBounceBehavior(.basedOnSize)

            // Floating close button
            HStack {
                Spacer()
                Button { isPresented = false } label: {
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
        }
        .onAppear {
            withAnimation(.spring(response: 0.65, dampingFraction: 0.78).delay(0.05)) {
                animateEntry = true
            }
        }
    }

    // MARK: - Hero

    private var heroSection: some View {
        ZStack(alignment: .bottomLeading) {
            Color(uiColor: .systemGray6)
                .frame(width: screenWidth, height: heroHeight)

            // Image
            Group {
                if let imageUrl = userImage, !imageUrl.isEmpty,
                   let url = URL(string: imageUrl) {
                    AsyncImage(url: url) { image in
                        image.resizable().scaledToFill()
                    } placeholder: {
                        heroPlaceholder
                    }
                } else {
                    heroPlaceholder
                }
            }
            .frame(width: screenWidth, height: heroHeight)
            .clipped()

            // Bottom gradient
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

            // Name + event
            VStack(alignment: .leading, spacing: 10) {
                // CANDIDATE pill
                HStack(spacing: 5) {
                    Image(systemName: "person.crop.circle.badge.checkmark")
                        .font(.system(size: 9, weight: .black))
                    Text("CANDIDATE")
                        .font(.system(size: 10, weight: .heavy))
                        .tracking(1.2)
                }
                .foregroundStyle(Color.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Capsule().fill(Color.thriveOrange))

                // Name
                Text(registration.userName)
                    .font(.system(size: 32, weight: .black))
                    .foregroundStyle(Color.white)
                    .lineLimit(2)
                    .shadow(color: Color.black.opacity(0.45), radius: 6, x: 0, y: 3)
                    .tracking(-0.3)

                // Event name
                HStack(spacing: 6) {
                    Image(systemName: "calendar.badge.clock")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundStyle(Color.white.opacity(0.92))
                    Text(eventName)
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
            Image(systemName: "person.fill")
                .font(.system(size: 96, weight: .black))
                .foregroundStyle(Color.thriveOrange.opacity(0.45))
        }
    }

    // MARK: - Content sheet

    private var contentSheet: some View {
        VStack(spacing: 16) {
            // Status badge row
            statusBadge

            // Academic info card
            infoCard(
                title: "ACADEMIC",
                icon: "graduationcap.fill",
                rows: [
                    DetailItem(icon: "graduationcap", label: "Course", value: registration.course),
                    DetailItem(icon: "books.vertical", label: "Department", value: registration.department),
                    DetailItem(icon: "calendar", label: "Year", value: registration.yearOfStudy),
                    DetailItem(icon: "rectangle.split.3x1", label: "Section", value: registration.section),
                    DetailItem(icon: "barcode", label: "Reg no", value: registration.registrationNo)
                ]
            )

            // Contact + ticket card
            infoCard(
                title: "CONTACT & TICKET",
                icon: "ticket.fill",
                rows: [
                    DetailItem(icon: "ticket", label: "Ticket #", value: registration.ticketNumber ?? "N/A"),
                    DetailItem(icon: "envelope", label: "Email", value: registration.userEmail),
                    DetailItem(icon: "phone", label: "Phone", value: registration.contactNumber),
                    DetailItem(icon: "person.text.rectangle", label: "Advisor", value: registration.facultyAdvisor),
                    DetailItem(icon: "clock", label: "Registered", value: registration.registeredAt.formatted(date: .abbreviated, time: .shortened))
                ]
            )

            Color.clear.frame(height: 8)
        }
        .padding(.horizontal, 16)
        .padding(.top, 22)
        .padding(.bottom, 20)
        .background(
            CandidateTopRoundedShape(radius: 32)
                .fill(Color(uiColor: .systemGroupedBackground))
        )
        .opacity(animateEntry ? 1 : 0)
        .offset(y: animateEntry ? 0 : 18)
    }

    // MARK: - Status badge

    @ViewBuilder
    private var statusBadge: some View {
        let status = registration.status ?? "pending"
        let color: Color = {
            switch status.lowercased() {
            case "confirmed": return Color.green
            case "pending": return Color.thriveOrange
            case "cancelled": return Color.red
            default: return Color.black.opacity(0.5)
            }
        }()
        let icon: String = {
            switch status.lowercased() {
            case "confirmed": return "checkmark.seal.fill"
            case "pending": return "hourglass"
            case "cancelled": return "xmark.seal.fill"
            default: return "circle.fill"
            }
        }()

        HStack(spacing: 12) {
            ZStack {
                Circle().fill(color.opacity(0.15)).frame(width: 40, height: 40)
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .black))
                    .foregroundStyle(color)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("STATUS")
                    .font(.system(size: 10, weight: .heavy))
                    .tracking(1.2)
                    .foregroundStyle(Color.black.opacity(0.5))
                Text(status.capitalized)
                    .font(.system(size: 16, weight: .black))
                    .foregroundStyle(color)
            }

            Spacer()
        }
        .padding(14)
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

    // MARK: - Info card

    private func infoCard(title: String, icon: String, rows: [DetailItem]) -> some View {
        let validRows = rows.filter { $0.value != nil && !($0.value ?? "").isEmpty }

        return VStack(alignment: .leading, spacing: 14) {
            sectionHeader(title: title, icon: icon, accent: Color.thriveOrange)

            VStack(spacing: 0) {
                ForEach(Array(validRows.enumerated()), id: \.offset) { index, item in
                    detailRow(item: item)
                    if index < validRows.count - 1 {
                        Divider().padding(.leading, 46)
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

    private func detailRow(item: DetailItem) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(Color.thriveOrange.opacity(0.10)).frame(width: 32, height: 32)
                Image(systemName: item.icon)
                    .font(.system(size: 13, weight: .black))
                    .foregroundStyle(Color.thriveOrange)
            }

            Text(item.label)
                .font(.system(size: 12, weight: .heavy))
                .tracking(0.5)
                .foregroundStyle(Color.black.opacity(0.55))
                .frame(width: 88, alignment: .leading)

            Text(item.value ?? "")
                .font(.system(size: 14, weight: .heavy))
                .foregroundStyle(Color.black)
                .frame(maxWidth: .infinity, alignment: .leading)
                .lineLimit(2)
                .truncationMode(.middle)
        }
        .padding(.vertical, 11)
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
}

// MARK: - Detail item

private struct DetailItem {
    let icon: String
    let label: String
    let value: String?
}

// MARK: - Top-rounded background shape

private struct CandidateTopRoundedShape: Shape {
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

#Preview {
    RegistrationDetailView(
        registration: RegistrationModel(
            eventId: "1",
            uid: "1",
            name: "Yash Ganorkar",
            course: "B.Tech",
            department: "Computer Science",
            section: "B",
            yearOfStudy: "3rd Year",
            status: "confirmed",
            ticketNumber: "TKT-1234ABCD"
        ),
        eventName: "Design Workshop 2024",
        userImage: nil,
        isPresented: .constant(true)
    )
}
