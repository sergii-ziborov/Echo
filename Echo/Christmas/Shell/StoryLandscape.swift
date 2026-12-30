import SwiftUI

/// Distant hills, windows and branches are static. Only a handful of drifting
/// flecks move, and the user can turn that layer off with Reduce Motion.
struct StoryLandscape: View {
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var phase
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack {
                LinearGradient(colors: [Color.polarNight, Color(red: 0.075, green: 0.22, blue: 0.339),
                                        Color(red: 0.101, green: 0.355, blue: 0.404), Color.polarNight],
                               startPoint: .top, endPoint: .bottom)
                Ellipse().fill(RadialGradient(colors: [Color.cyan.opacity(0.15), .clear],
                                               center: .center, startRadius: 0, endRadius: w * 0.52))
                    .frame(width: w * 1.25, height: h * 0.47).rotationEffect(.degrees(-20))
                    .position(x: w * 0.6, y: h * 0.23)
                WinterHills()
                let span = min(w * 1.21, h * 1.1)
                StoryArt("village").frame(width: span, height: span)
                    .position(x: w / 2, y: h - span * 0.117).opacity(0.92)
                if w > 695 {
                    ForEach(0..<2, id: \.self) { edge in
                        StoryArt("pine").frame(width: min(w * 0.21, 227))
                            .position(x: edge == 0 ? w * 0.035 : w * 0.966, y: h * 0.86)
                    }
                }
                LinearGradient(colors: [.clear, Color.polarNight.opacity(0.4), Color.polarNight.opacity(0.92)],
                               startPoint: UnitPoint(x: 0.5, y: 0.61), endPoint: .bottom)
                WinterStarlight()
                PineBoughs()
                if !reduced && phase == .active { WorkshopSnow() }
            }.frame(width: w, height: h).clipped()
        }
        .ignoresSafeArea().allowsHitTesting(false).accessibilityHidden(true)
    }
}

struct WinterStarlight: View {
    var body: some View {
        Canvas { context, size in
            for i in 0..<130 {
                let x = size.width * CGFloat((i * 311 + 73) % 1009) / 1009
                let y = size.height * CGFloat((i * i * 29 + i * 3 + 89) % 1013) / 1013
                let r = CGFloat((i * 13) % 6) * 0.19 + 0.42
                let dot = CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)
                context.fill(Path(ellipseIn: dot), with: .color(Color.white.opacity(0.24 + Double(i % 5) * 0.12)))
                if i.isMultiple(of: 9) {
                    let star = CGRect(x: x - 4 * r, y: y - 5 * r, width: 8 * r, height: 10 * r)
                    context.fill(Glimmer().path(in: star), with: .color(.winterGold))
                    let glow = dot.insetBy(dx: -12, dy: -12)
                    context.fill(Path(ellipseIn: glow), with: .radialGradient(
                        Gradient(colors: [Color.winterGold.opacity(0.4), .clear]),
                        center: CGPoint(x: x, y: y), startRadius: 0, endRadius: 12))
                }
            }
        }
        .allowsHitTesting(false)
    }
}

private struct WorkshopSnow: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 15)) { time in
            let seconds = time.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                for i in 0..<37 {
                    let r = Double(i % 3) + 1.25
                    let u = Double(i * 37) + seconds * (r + 1.1)
                    let v = Double(i * 173) + seconds * (r * 5 + 3.0)
                    let x = u.truncatingRemainder(dividingBy: size.width + 12) + sin(seconds + Double(i)) * 4
                    let y = v.truncatingRemainder(dividingBy: size.height + 12)
                    let dot = CGRect(x: x, y: y, width: r, height: r)
                    context.fill(Path(ellipseIn: dot), with: .color(.white.opacity(0.52)))
                }
            }
        }
    }
}

private struct WinterHills: View {
    var body: some View {
        Canvas { context, size in
            for level in 0..<3 {
                let base = size.height * (0.68 + 0.082 * Double(level))
                var ridge = Path()
                ridge.move(to: CGPoint(x: 0, y: size.height))
                for step in 0...76 {
                    let t = Double(step) / 76
                    let crest = sin(3 * t + Double(level) * 2) * 0.049 + sin(12 * t + Double(level)) * 0.034
                    let loc = CGPoint(x: size.width * t, y: base + crest * size.height)
                    ridge.addLine(to: loc)
                    if step % 2 == 0 {
                        let height = Double((step * 47 + level * 103) % 42 + 18)
                        var pine = Path()
                        for j in 0...2 {
                            let y = loc.y - height + Double(j) * height * 0.25
                            let span = height * (0.145 + Double(j) * 0.061)
                            pine.move(to: CGPoint(x: loc.x, y: y))
                            pine.addLine(to: CGPoint(x: loc.x + span, y: y + height * 0.51))
                            pine.addLine(to: CGPoint(x: loc.x - span, y: y + height * 0.51))
                            pine.closeSubpath()
                        }
                        context.fill(pine, with: .color(Color.polarNight.opacity(0.18 + 0.17 * Double(level))))
                    }
                }
                ridge.addLine(to: CGPoint(x: size.width, y: size.height))
                ridge.closeSubpath()
                context.fill(ridge, with: .linearGradient(Gradient(colors: [.snowBlue.opacity(0.48), .winterInk]),
                                                          startPoint: CGPoint(x: 0, y: base - 20),
                                                          endPoint: CGPoint(x: 0, y: base + 92)))
            }
        }
    }
}

/// Draw each twig in its own local coordinate system. Small fans of pointed
/// needles sit underneath an uneven ribbon of frost and polished red berries.
struct PineBoughs: View {
    var body: some View {
        Canvas { context, size in
            let reach = min(188, size.width * 0.36)
            for side in 0...1 {
                var c = context
                if side == 1 { c.translateBy(x: size.width, y: 0); c.scaleBy(x: -1, y: 1) }
                c.scaleBy(x: reach / 150, y: reach / 150)
                c.translateBy(x: -7, y: -12)
                drawBranch(&c, angle: 0.16, length: 149)
                drawBranch(&c, angle: 0.61, length: 91)
                drawBranch(&c, angle: 1.25, length: 87)
                for (x, y) in [(49.0, 35.0), (58.0, 31.0), (57.0, 40.0), (101.0, 21.0), (109.0, 25.0)] {
                    let berry = CGRect(x: x - 4.7, y: y - 4.7, width: 9.4, height: 9.4)
                    c.fill(Path(ellipseIn: berry), with: .radialGradient(
                        Gradient(colors: [Color(red: 1, green: 0.57, blue: 0.36), .winterRed, .holly]),
                        center: CGPoint(x: x - 2, y: y - 2), startRadius: 0, endRadius: 6.5))
                }
                for (x, y) in [(36.0, 75.0), (66.0, 43.0), (90.0, 24.0), (128.0, 31.0)] {
                    let glow = CGRect(x: x - 12, y: y - 12, width: 24, height: 24)
                    c.fill(Path(ellipseIn: glow), with: .radialGradient(
                        Gradient(colors: [Color.orange.opacity(0.74), .clear]), center: CGPoint(x: x, y: y),
                        startRadius: 0, endRadius: 12))
                    c.fill(Path(ellipseIn: glow.insetBy(dx: 9.5, dy: 9.5)), with: .color(.winterCream))
                }
            }
        }.allowsHitTesting(false).accessibilityHidden(true)
    }

    private func drawBranch(_ context: inout GraphicsContext, angle: Double, length: CGFloat) {
        var branch = context
        branch.rotate(by: .radians(angle))
        let colors = [Color(red: 0.034, green: 0.176, blue: 0.171), Color(red: 0.056, green: 0.255, blue: 0.244),
                      Color(red: 0.099, green: 0.361, blue: 0.318), Color(red: 0.165, green: 0.434, blue: 0.395)]
        for i in 0..<16 {
            let t = CGFloat(i) / 16
            let x = length * t
            let radius = (1.15 - t * 0.67) * 22
            for sign: CGFloat in [-1, 1] {
                for j in 0..<5 {
                    let y = sign * (radius - CGFloat(j) * radius * 0.135)
                    let d = 0.55 + CGFloat(j) * 0.15
                    var needle = Path()
                    needle.move(to: CGPoint(x: x - 4, y: 0))
                    needle.addQuadCurve(to: CGPoint(x: x + d * radius, y: y),
                                        control: CGPoint(x: x + 3, y: y * 0.92))
                    needle.addQuadCurve(to: CGPoint(x: x + 4, y: 0),
                                        control: CGPoint(x: x + 5, y: y * 0.46))
                    needle.closeSubpath()
                    branch.fill(needle, with: .color(colors[(j + i * 3) % colors.count]))
                }
            }
            if i.isMultiple(of: 2) {
                let patch = CGRect(x: x, y: -radius * 0.35, width: radius * 1.55, height: radius * 0.52)
                branch.fill(SnowRidge().path(in: CGRect(origin: .zero, size: patch.size))
                    .applying(CGAffineTransform(translationX: patch.minX, y: patch.minY)), with: .color(.snowBlue.opacity(0.94)))
            }
        }
    }
}

struct StoryPage<Content: View>: View {
    let title: String
    let backLabel: String
    let back: () -> Void
    private let content: Content
    private let singleLineTitle: Bool

    init(_ title: String, backLabel: String, back: @escaping () -> Void, singleLineTitle: Bool = false,
         @ViewBuilder content: () -> Content) {
        self.singleLineTitle = singleLineTitle
        self.title = title
        self.backLabel = backLabel
        self.back = back
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 4) {
            StoryHeader(title: title, backLabel: backLabel, back: back, singleLine: singleLineTitle)
            ScrollView {
                content
                    .frame(maxWidth: 940).padding(.horizontal, 17).padding(.top, 9).padding(.bottom, 46)
                    .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { StoryLandscape() }
        .foregroundStyle(Color.winterCream).tint(.winterGold)
        .preferredColorScheme(.dark)
        .statusBarHidden()
    }
}

struct StoryColumns<Left: View, Right: View>: View {
    let left: Left
    let right: Right
    @Environment(\.horizontalSizeClass) private var size
    @Environment(\.dynamicTypeSize) private var typeSize

    init(@ViewBuilder left: () -> Left, @ViewBuilder right: () -> Right) {
        self.left = left()
        self.right = right()
    }
    var body: some View {
        if size == .regular && !typeSize.isAccessibilitySize {
            HStack(alignment: .top, spacing: 22) {
                left.frame(maxWidth: .infinity)
                right.frame(maxWidth: .infinity)
            }
        } else {
            VStack(spacing: 17) { left; right }
        }
    }
}
