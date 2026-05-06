//
//  SplashScreenView.swift
//  ThriveUp
//
//  Doodle / whiteboard splash matching the new auth aesthetic:
//    • White background with subtle orange wash
//    • "ThriveUp" wordmark inside a sketchy orange oval
//    • Floating doodle accents (sparkles, party popper, music notes)
//    • Two-line tagline with orange highlight on "Thrive."
//

import SwiftUI

struct SplashScreenView: View {

    @State private var animateLogo = false
    @State private var animateMark = false
    @State private var animateText = false
    @State private var bob = false

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            ZStack {
                // Soft wash background
                Color.white.ignoresSafeArea()

                RadialGradient(
                    colors: [Color.thriveOrange.opacity(0.12), Color.clear],
                    center: .center,
                    startRadius: 30,
                    endRadius: 360
                )
                .ignoresSafeArea()

                // Decorative floating doodles around the wordmark
                doodleAccents(width: w, height: h)
                    .opacity(animateMark ? 1 : 0)

                VStack(spacing: 28) {
                    // Centerpiece: wordmark + sketchy oval + sparkle subtitle
                    ZStack {
                        // Sketchy orange oval (drawn twice for that "scribbled" feel)
                        SplashSketchyOval(jitter: 4, seed: 42, steps: 90)
                            .stroke(Color.thriveOrange,
                                    style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                            .frame(width: 280, height: 130)
                            .scaleEffect(animateMark ? 1 : 0.6)
                            .opacity(animateMark ? 1 : 0)

                        SplashSketchyOval(jitter: 5, seed: 17, steps: 90)
                            .stroke(Color.thriveOrange.opacity(0.35),
                                    style: StrokeStyle(lineWidth: 1.4, lineCap: .round, lineJoin: .round))
                            .frame(width: 264, height: 116)
                            .scaleEffect(animateMark ? 1 : 0.55)
                            .opacity(animateMark ? 1 : 0)

                        VStack(spacing: 4) {
                            Text("ThriveUp")
                                .font(.system(size: 48, weight: .black))
                                .foregroundStyle(Color.black)
                                .tracking(-1)
                                .scaleEffect(animateLogo ? 1 : 0.7)
                                .opacity(animateLogo ? 1 : 0)

                            HStack(spacing: 6) {
                                Image(systemName: "sparkle")
                                    .font(.system(size: 9, weight: .black))
                                    .foregroundStyle(Color.thriveOrange)
                                Text("LIVE CAMPUS EVENTS")
                                    .font(.system(size: 10, weight: .heavy))
                                    .tracking(2)
                                    .foregroundStyle(Color.thriveOrange)
                                Image(systemName: "sparkle")
                                    .font(.system(size: 9, weight: .black))
                                    .foregroundStyle(Color.thriveOrange)
                            }
                            .opacity(animateText ? 1 : 0)
                        }
                    }

                    // Tagline
                    HStack(spacing: 6) {
                        Text("Connect.")
                            .foregroundStyle(Color.black)
                        Text("Engage.")
                            .foregroundStyle(Color.black)
                        Text("Thrive.")
                            .foregroundStyle(Color.thriveOrange)
                    }
                    .font(.system(size: 16, weight: .heavy))
                    .tracking(0.3)
                    .opacity(animateText ? 1 : 0)
                    .offset(y: animateText ? 0 : 8)
                }
            }
            .onAppear {
                withAnimation(.spring(response: 0.6, dampingFraction: 0.7).delay(0.05)) {
                    animateLogo = true
                }
                withAnimation(.spring(response: 0.7, dampingFraction: 0.75).delay(0.18)) {
                    animateMark = true
                }
                withAnimation(.easeOut(duration: 0.55).delay(0.45)) {
                    animateText = true
                }
                withAnimation(.easeInOut(duration: 2.6).repeatForever(autoreverses: true)) {
                    bob = true
                }
            }
        }
    }

    // MARK: - Doodle accents around the splash wordmark

    private func doodleAccents(width w: CGFloat, height h: CGFloat) -> some View {
        ZStack {
            doodle("sparkles", color: Color.thriveOrange, size: 24)
                .position(x: w * 0.16, y: h * 0.22)
                .offset(y: bob ? -6 : 6)
                .rotationEffect(.degrees(-12))

            doodle("party.popper.fill", color: Color.thriveOrange, size: 30)
                .position(x: w * 0.84, y: h * 0.25)
                .offset(y: bob ? 6 : -6)
                .rotationEffect(.degrees(20))

            doodle("music.note", color: Color.black, size: 20)
                .position(x: w * 0.13, y: h * 0.78)
                .offset(y: bob ? 5 : -5)
                .rotationEffect(.degrees(-14))

            doodle("star.fill", color: Color.thriveOrange, size: 16)
                .position(x: w * 0.85, y: h * 0.74)
                .offset(y: bob ? -5 : 5)

            // Tiny corner sparks
            doodle("sparkle", color: Color.thriveOrange, size: 12)
                .position(x: w * 0.24, y: h * 0.38)
                .offset(y: bob ? -3 : 3)

            doodle("sparkle", color: Color.black.opacity(0.5), size: 10)
                .position(x: w * 0.78, y: h * 0.40)
                .offset(y: bob ? 3 : -3)
        }
        .allowsHitTesting(false)
    }

    private func doodle(_ symbol: String, color: Color, size: CGFloat) -> some View {
        Image(systemName: symbol)
            .font(.system(size: size, weight: .black))
            .foregroundStyle(color)
            .shadow(color: color.opacity(0.25), radius: 4, x: 0, y: 2)
    }
}

// MARK: - Sketchy oval (local to splash)

private struct SplashSketchyOval: Shape {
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

#Preview {
    SplashScreenView()
}
