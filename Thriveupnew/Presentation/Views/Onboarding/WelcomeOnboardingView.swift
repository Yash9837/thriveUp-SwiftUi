//
//  WelcomeOnboardingView.swift
//  ThriveUp
//
//  Three-page onboarding carousel matching the new auth aesthetic:
//    • Custom hand-drawn SwiftUI illustrations (no asset required)
//    • Two-line punchy heading with orange highlight word
//    • Capsule pill page indicators
//    • Orange-gradient capsule "Continue" / "Get Started" CTA
//

import SwiftUI

struct WelcomeOnboardingView: View {

    @AppStorage("hasSeenWelcomeScreens") private var hasSeenWelcomeScreens = false
    @State private var currentPage = 0

    // MARK: - Pages

    fileprivate struct Page: Identifiable {
        let id = UUID()
        let kind: PageKind
        let lineOne: String          // black
        let highlight: String        // orange (replaces last word of lineTwo)
        let lineTwoPrefix: String    // black, before highlight
        let subtitle: String
    }

    fileprivate enum PageKind {
        case discover, connect, thrive
    }

    private let pages: [Page] = [
        Page(
            kind: .discover,
            lineOne: "Find your",
            highlight: "scene.",
            lineTwoPrefix: "",
            subtitle: "Hackathons, gigs, fests — your campus calendar, all in one place."
        ),
        Page(
            kind: .connect,
            lineOne: "Meet your",
            highlight: "people.",
            lineTwoPrefix: "",
            subtitle: "Chat, vibe, and team up with the crowd that gets you."
        ),
        Page(
            kind: .thrive,
            lineOne: "Time to",
            highlight: "thrive.",
            lineTwoPrefix: "",
            subtitle: "Make memories. Build skills. Grow with your community."
        )
    ]

    var body: some View {
        ZStack {
            // Soft warm wash backdrop
            Color.white.ignoresSafeArea()

            RadialGradient(
                colors: [Color.thriveOrange.opacity(0.10), Color.clear],
                center: .top,
                startRadius: 30,
                endRadius: 500
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                // Skip button
                HStack {
                    Spacer()
                    Button { completeOnboarding() } label: {
                        Text("Skip")
                            .font(.system(size: 14, weight: .heavy))
                            .tracking(0.5)
                            .foregroundStyle(Color.black.opacity(0.5))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(
                                Capsule().fill(Color(uiColor: .systemGray6))
                            )
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 12)
                .padding(.horizontal, 24)

                // Page carousel
                TabView(selection: $currentPage) {
                    ForEach(0..<pages.count, id: \.self) { index in
                        OnboardingPageView(page: pages[index])
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .frame(maxHeight: .infinity)
                .id("onboarding-tabview") // avoid view identity churn

                // Bottom controls: indicators + CTA
                VStack(spacing: 22) {
                    // Pill page indicators
                    HStack(spacing: 8) {
                        ForEach(0..<pages.count, id: \.self) { index in
                            Capsule()
                                .fill(currentPage == index ? Color.thriveOrange : Color.black.opacity(0.12))
                                .frame(width: currentPage == index ? 28 : 8, height: 8)
                                .animation(.spring(response: 0.4, dampingFraction: 0.75), value: currentPage)
                        }
                    }

                    // Orange capsule CTA
                    Button {
                        let g = UIImpactFeedbackGenerator(style: .medium)
                        g.impactOccurred()
                        if currentPage < pages.count - 1 {
                            withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                                currentPage += 1
                            }
                        } else {
                            completeOnboarding()
                        }
                    } label: {
                        HStack(spacing: 10) {
                            Text(currentPage == pages.count - 1 ? "Get Started" : "Continue")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundStyle(Color.white)

                            Image(systemName: currentPage == pages.count - 1 ? "sparkles" : "arrow.right")
                                .font(.system(size: 15, weight: .black))
                                .foregroundStyle(Color.white)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(
                            Capsule().fill(
                                LinearGradient(
                                    colors: [Color.thriveOrange, Color.thriveOrange.opacity(0.88)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        )
                        .shadow(color: Color.thriveOrange.opacity(0.32), radius: 14, x: 0, y: 8)
                    }
                    .buttonStyle(WelcomePressableStyle())
                    .padding(.horizontal, 24)
                }
                .padding(.bottom, 32)
            }
        }
        .transition(.opacity)
    }

    private func completeOnboarding() {
        let g = UINotificationFeedbackGenerator()
        g.notificationOccurred(.success)
        withAnimation(.spring(response: 0.6, dampingFraction: 0.85)) {
            hasSeenWelcomeScreens = true
        }
    }
}

// MARK: - Single Page

private struct OnboardingPageView: View {
    let page: WelcomeOnboardingView.Page
    @State private var animateIn = false

    var body: some View {
        VStack(spacing: 0) {

            // Illustration (top)
            illustration
                .frame(maxWidth: .infinity)
                .frame(height: 320)
                .padding(.top, 16)
                .padding(.horizontal, 16)
                .opacity(animateIn ? 1 : 0)
                .scaleEffect(animateIn ? 1 : 0.92)

            Spacer(minLength: 24)

            // Heading (two-line)
            VStack(spacing: -2) {
                Text(page.lineOne)
                    .font(.system(size: 32, weight: .heavy))
                    .foregroundStyle(Color.black)

                HStack(spacing: 6) {
                    if !page.lineTwoPrefix.isEmpty {
                        Text(page.lineTwoPrefix)
                            .foregroundStyle(Color.black)
                    }
                    Text(page.highlight)
                        .foregroundStyle(Color.thriveOrange)
                }
                .font(.system(size: 32, weight: .heavy))
            }
            .multilineTextAlignment(.center)
            .opacity(animateIn ? 1 : 0)
            .offset(y: animateIn ? 0 : 12)

            // Subtitle
            Text(page.subtitle)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Color.black.opacity(0.55))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
                .padding(.top, 14)
                .lineSpacing(4)
                .opacity(animateIn ? 1 : 0)
                .offset(y: animateIn ? 0 : 12)

            Spacer(minLength: 12)
        }
        .onAppear {
            withAnimation(.spring(response: 0.7, dampingFraction: 0.8).delay(0.1)) {
                animateIn = true
            }
        }
    }

    @ViewBuilder
    private var illustration: some View {
        switch page.kind {
        case .discover: DiscoverIllustration()
        case .connect: ConnectIllustration()
        case .thrive: ThriveIllustration()
        }
    }
}

// MARK: - Doodle Illustration #1 — DISCOVER (events / tickets)

private struct DiscoverIllustration: View {
    @State private var bob = false

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            ZStack {
                // Spotlight glow
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.thriveOrange.opacity(0.35), Color.clear],
                            center: .center, startRadius: 10, endRadius: w * 0.45
                        )
                    )
                    .frame(width: w * 0.85, height: w * 0.85)
                    .position(x: w / 2, y: h * 0.5)

                // Background ticket card (faded, behind)
                ticketShape(label: "FRI", title: "GIG", accent: .thriveOrange)
                    .rotationEffect(.degrees(-14))
                    .offset(x: -38, y: 14)
                    .opacity(0.55)
                    .position(x: w * 0.5, y: h * 0.5)
                    .offset(y: bob ? 4 : -4)

                // Foreground ticket card
                ticketShape(label: "TONIGHT", title: "FEST", accent: .thriveOrange)
                    .rotationEffect(.degrees(6))
                    .offset(x: 24, y: -10)
                    .position(x: w * 0.5, y: h * 0.5)
                    .offset(y: bob ? -4 : 4)
                    .shadow(color: Color.black.opacity(0.18), radius: 16, x: 0, y: 12)

                // Floating doodles
                floating("calendar", color: Color.black, size: 24)
                    .position(x: w * 0.13, y: h * 0.20)
                    .offset(y: bob ? -6 : 6)
                    .rotationEffect(.degrees(-12))

                floating("sparkles", color: Color.thriveOrange, size: 28)
                    .position(x: w * 0.85, y: h * 0.18)
                    .offset(y: bob ? 6 : -6)

                floating("music.note", color: Color.black, size: 20)
                    .position(x: w * 0.10, y: h * 0.75)
                    .offset(y: bob ? 5 : -5)
                    .rotationEffect(.degrees(-14))

                floating("party.popper.fill", color: Color.thriveOrange, size: 26)
                    .position(x: w * 0.86, y: h * 0.78)
                    .offset(y: bob ? -5 : 5)
                    .rotationEffect(.degrees(20))

                // Confetti
                confetti(in: CGSize(width: w, height: h))
            }
            .onAppear {
                withAnimation(.easeInOut(duration: 2.8).repeatForever(autoreverses: true)) { bob = true }
            }
        }
    }

    private func ticketShape(label: String, title: String, accent: Color) -> some View {
        ZStack {
            DoodleTicketShape(notchRadius: 8)
                .fill(Color.white)
                .overlay(
                    DoodleTicketShape(notchRadius: 8)
                        .stroke(Color.black.opacity(0.08), lineWidth: 1)
                )

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 4) {
                    Image(systemName: "ticket.fill").font(.system(size: 9, weight: .black))
                    Text(label).font(.system(size: 9, weight: .black)).tracking(1.2)
                }
                .foregroundStyle(Color.white)
                .padding(.horizontal, 8).padding(.vertical, 4)
                .background(accent).clipShape(Capsule())

                Text(title)
                    .font(.system(size: 22, weight: .black))
                    .foregroundStyle(Color.black)
                    .tracking(0.5)

                HStack(spacing: 4) {
                    Image(systemName: "sparkle").font(.system(size: 8, weight: .black)).foregroundStyle(accent)
                    Text("LIVE").font(.system(size: 8, weight: .heavy)).tracking(1).foregroundStyle(Color.black.opacity(0.6))
                }
            }
            .padding(14)
            .frame(width: 170, height: 110, alignment: .leading)
        }
        .frame(width: 170, height: 110)
    }

    private func floating(_ symbol: String, color: Color, size: CGFloat) -> some View {
        Image(systemName: symbol)
            .font(.system(size: size, weight: .black))
            .foregroundStyle(color)
            .shadow(color: color.opacity(0.25), radius: 4, x: 0, y: 2)
    }

    private func confetti(in size: CGSize) -> some View {
        let dots: [(CGFloat, CGFloat, Color, CGFloat)] = [
            (0.05, 0.15, Color.thriveOrange, 5),
            (0.30, 0.10, Color.black, 3),
            (0.62, 0.10, Color.thriveOrange.opacity(0.6), 4),
            (0.94, 0.40, Color.thriveOrange, 5),
            (0.05, 0.40, Color.black, 3),
            (0.95, 0.65, Color.thriveOrange, 4),
            (0.50, 0.92, Color.thriveOrange.opacity(0.7), 4),
            (0.20, 0.92, Color.black.opacity(0.5), 3),
            (0.80, 0.92, Color.thriveOrange, 4)
        ]
        return ZStack {
            ForEach(0..<dots.count, id: \.self) { i in
                Circle()
                    .fill(dots[i].2)
                    .frame(width: dots[i].3, height: dots[i].3)
                    .position(x: size.width * dots[i].0, y: size.height * dots[i].1)
                    .offset(y: bob ? -2 : 2)
            }
        }
    }
}

// MARK: - Doodle Illustration #2 — CONNECT (people / chat)

private struct ConnectIllustration: View {
    @State private var bob = false

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            ZStack {
                // Spotlight glow
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.thriveOrange.opacity(0.30), Color.clear],
                            center: .center, startRadius: 10, endRadius: w * 0.42
                        )
                    )
                    .frame(width: w * 0.8, height: w * 0.8)
                    .position(x: w / 2, y: h * 0.55)

                // Speech bubble (orange, pointing left)
                bubble(text: "Hey 👋", textColor: Color.white, fill: Color.thriveOrange, tail: .bottomLeft)
                    .rotationEffect(.degrees(-6))
                    .position(x: w * 0.32, y: h * 0.32)
                    .offset(y: bob ? -5 : 5)

                // Speech bubble (white outlined, pointing right)
                bubble(text: "Tonight?", textColor: Color.black, fill: Color.white, tail: .bottomRight)
                    .rotationEffect(.degrees(7))
                    .position(x: w * 0.68, y: h * 0.62)
                    .offset(y: bob ? 5 : -5)

                // Hearts + person doodles
                floating("person.2.fill", color: Color.black, size: 30)
                    .position(x: w * 0.5, y: h * 0.85)
                    .offset(y: bob ? -3 : 3)

                floating("heart.fill", color: Color.thriveOrange, size: 16)
                    .position(x: w * 0.18, y: h * 0.62)
                    .offset(y: bob ? 4 : -4)

                floating("heart.fill", color: Color.thriveOrange.opacity(0.6), size: 12)
                    .position(x: w * 0.82, y: h * 0.30)
                    .offset(y: bob ? 4 : -4)

                floating("sparkles", color: Color.thriveOrange, size: 22)
                    .position(x: w * 0.15, y: h * 0.18)
                    .offset(y: bob ? -5 : 5)
                    .rotationEffect(.degrees(-12))

                floating("sparkle", color: Color.black, size: 14)
                    .position(x: w * 0.88, y: h * 0.85)

                // Arrow doodle connecting bubbles
                ConnectArrow(start: CGPoint(x: w * 0.40, y: h * 0.42),
                             end: CGPoint(x: w * 0.58, y: h * 0.55),
                             bow: 14)
                    .stroke(Color.black.opacity(0.4),
                            style: StrokeStyle(lineWidth: 1.4, lineCap: .round, dash: [4, 4]))
            }
            .onAppear {
                withAnimation(.easeInOut(duration: 2.8).repeatForever(autoreverses: true)) { bob = true }
            }
        }
    }

    enum TailCorner { case bottomLeft, bottomRight }

    private func bubble(text: String, textColor: Color, fill: Color, tail: TailCorner) -> some View {
        ZStack(alignment: tail == .bottomLeft ? .bottomLeading : .bottomTrailing) {
            Text(text)
                .font(.system(size: 18, weight: .heavy))
                .foregroundStyle(textColor)
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(fill)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(Color.black.opacity(0.08), lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(0.10), radius: 10, x: 0, y: 6)

            // Tail
            Triangle()
                .fill(fill)
                .frame(width: 14, height: 12)
                .offset(x: tail == .bottomLeft ? 12 : -12, y: 8)
                .rotationEffect(.degrees(tail == .bottomLeft ? -10 : 10))
        }
    }

    private func floating(_ symbol: String, color: Color, size: CGFloat) -> some View {
        Image(systemName: symbol)
            .font(.system(size: size, weight: .black))
            .foregroundStyle(color)
            .shadow(color: color.opacity(0.20), radius: 4, x: 0, y: 2)
    }
}

// MARK: - Doodle Illustration #3 — THRIVE (growth / celebration)

private struct ThriveIllustration: View {
    @State private var bob = false
    @State private var sparkle = false

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            ZStack {
                // Spotlight glow
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.thriveOrange.opacity(0.40), Color.clear],
                            center: .center, startRadius: 10, endRadius: w * 0.48
                        )
                    )
                    .frame(width: w * 0.95, height: w * 0.95)
                    .position(x: w / 2, y: h * 0.55)

                // Light beams
                Canvas { ctx, size in
                    let center = CGPoint(x: size.width / 2, y: size.height * 0.55)
                    for i in 0..<8 {
                        let angle = Double(i) * .pi / 4 + .pi / 8
                        let length = size.width * 0.55
                        let endX = center.x + cos(angle) * length
                        let endY = center.y + sin(angle) * length
                        var p = Path()
                        p.move(to: center)
                        p.addLine(to: CGPoint(x: endX, y: endY))
                        ctx.stroke(p, with: .color(Color.thriveOrange.opacity(0.10)), lineWidth: 1)
                    }
                }
                .frame(width: w, height: h)
                .opacity(sparkle ? 1 : 0.6)

                // Sketchy oval around the trophy
                ThriveSketchyOval(jitter: 4, seed: 42, steps: 90)
                    .stroke(Color.thriveOrange,
                            style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round))
                    .frame(width: w * 0.55, height: w * 0.55)
                    .position(x: w * 0.5, y: h * 0.5)

                ThriveSketchyOval(jitter: 5, seed: 17, steps: 90)
                    .stroke(Color.thriveOrange.opacity(0.30),
                            style: StrokeStyle(lineWidth: 1.4, lineCap: .round, lineJoin: .round))
                    .frame(width: w * 0.50, height: w * 0.50)
                    .position(x: w * 0.5, y: h * 0.5)

                // Big trophy
                Image(systemName: "trophy.fill")
                    .font(.system(size: 96, weight: .black))
                    .foregroundStyle(Color.thriveOrange)
                    .shadow(color: Color.thriveOrange.opacity(0.5), radius: 14, x: 0, y: 8)
                    .position(x: w * 0.5, y: h * 0.5)
                    .scaleEffect(bob ? 1.02 : 0.98)

                // Floating doodles
                floating("party.popper.fill", color: Color.thriveOrange, size: 30)
                    .position(x: w * 0.18, y: h * 0.20)
                    .offset(y: bob ? -6 : 6)
                    .rotationEffect(.degrees(-20))

                floating("sparkles", color: Color.thriveOrange, size: 28)
                    .position(x: w * 0.83, y: h * 0.20)
                    .offset(y: bob ? 6 : -6)

                floating("star.fill", color: Color.black, size: 18)
                    .position(x: w * 0.10, y: h * 0.55)
                    .offset(y: bob ? 4 : -4)

                floating("star.fill", color: Color.black, size: 14)
                    .position(x: w * 0.92, y: h * 0.55)
                    .offset(y: bob ? -4 : 4)

                floating("flame.fill", color: Color.thriveOrange, size: 20)
                    .position(x: w * 0.20, y: h * 0.85)
                    .offset(y: bob ? -3 : 3)

                floating("heart.fill", color: Color.thriveOrange, size: 16)
                    .position(x: w * 0.82, y: h * 0.85)
                    .offset(y: bob ? 3 : -3)

                // Confetti
                confetti(in: CGSize(width: w, height: h))
            }
            .onAppear {
                withAnimation(.easeInOut(duration: 2.6).repeatForever(autoreverses: true)) { bob = true }
                withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) { sparkle = true }
            }
        }
    }

    private func floating(_ symbol: String, color: Color, size: CGFloat) -> some View {
        Image(systemName: symbol)
            .font(.system(size: size, weight: .black))
            .foregroundStyle(color)
            .shadow(color: color.opacity(0.25), radius: 4, x: 0, y: 2)
    }

    private func confetti(in size: CGSize) -> some View {
        let dots: [(CGFloat, CGFloat, Color, CGFloat)] = [
            (0.10, 0.10, Color.thriveOrange, 5),
            (0.30, 0.07, Color.black, 4),
            (0.70, 0.07, Color.thriveOrange.opacity(0.6), 4),
            (0.90, 0.10, Color.black, 3),
            (0.07, 0.40, Color.thriveOrange, 4),
            (0.95, 0.40, Color.thriveOrange.opacity(0.7), 4),
            (0.30, 0.94, Color.black.opacity(0.6), 3),
            (0.70, 0.94, Color.thriveOrange, 4),
            (0.50, 0.97, Color.thriveOrange.opacity(0.6), 3)
        ]
        return ZStack {
            ForEach(0..<dots.count, id: \.self) { i in
                Circle()
                    .fill(dots[i].2)
                    .frame(width: dots[i].3, height: dots[i].3)
                    .position(x: size.width * dots[i].0, y: size.height * dots[i].1)
                    .offset(y: bob ? -2 : 2)
            }
        }
    }
}

// MARK: - Shapes

private struct DoodleTicketShape: Shape {
    var notchRadius: CGFloat = 8
    var cornerRadius: CGFloat = 14

    func path(in rect: CGRect) -> Path {
        let r = cornerRadius
        let nr = notchRadius
        var p = Path()

        p.move(to: CGPoint(x: rect.minX + r, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX - r, y: rect.minY))
        p.addArc(center: CGPoint(x: rect.maxX - r, y: rect.minY + r),
                 radius: r, startAngle: .degrees(-90), endAngle: .degrees(0), clockwise: false)
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY - nr))
        p.addArc(center: CGPoint(x: rect.maxX, y: rect.midY),
                 radius: nr, startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: true)
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - r))
        p.addArc(center: CGPoint(x: rect.maxX - r, y: rect.maxY - r),
                 radius: r, startAngle: .degrees(0), endAngle: .degrees(90), clockwise: false)
        p.addLine(to: CGPoint(x: rect.minX + r, y: rect.maxY))
        p.addArc(center: CGPoint(x: rect.minX + r, y: rect.maxY - r),
                 radius: r, startAngle: .degrees(90), endAngle: .degrees(180), clockwise: false)
        p.addLine(to: CGPoint(x: rect.minX, y: rect.midY + nr))
        p.addArc(center: CGPoint(x: rect.minX, y: rect.midY),
                 radius: nr, startAngle: .degrees(90), endAngle: .degrees(-90), clockwise: true)
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + r))
        p.addArc(center: CGPoint(x: rect.minX + r, y: rect.minY + r),
                 radius: r, startAngle: .degrees(180), endAngle: .degrees(270), clockwise: false)
        p.closeSubpath()
        return p
    }
}

private struct ThriveSketchyOval: Shape {
    var jitter: CGFloat = 4
    var seed: Double = 0
    var steps: Int = 80

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let cx = rect.midX
        let cy = rect.midY
        let rx = rect.width / 2
        let ry = rect.height / 2

        for i in 0...steps {
            let t = Double(i) / Double(steps)
            let angle = t * 2 * .pi
            let jx = sin(t * 11 + seed) * Double(jitter)
            let jy = cos(t * 13 + seed * 1.3) * Double(jitter)
            let x = cx + CGFloat(cos(angle) * (Double(rx) + jx))
            let y = cy + CGFloat(sin(angle) * (Double(ry) + jy))
            if i == 0 {
                path.move(to: CGPoint(x: x, y: y))
            } else {
                path.addLine(to: CGPoint(x: x, y: y))
            }
        }
        return path
    }
}

private struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        p.closeSubpath()
        return p
    }
}

private struct ConnectArrow: Shape {
    var start: CGPoint
    var end: CGPoint
    var bow: CGFloat = 14

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let mid = CGPoint(
            x: (start.x + end.x) / 2 + bow,
            y: (start.y + end.y) / 2 - abs(bow) * 0.3
        )
        path.move(to: start)
        path.addQuadCurve(to: end, control: mid)
        return path
    }
}

// MARK: - Pressable Style

private struct WelcomePressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.easeOut(duration: 0.18), value: configuration.isPressed)
    }
}

#Preview {
    WelcomeOnboardingView()
}
