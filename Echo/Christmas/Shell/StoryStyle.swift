import SwiftUI

/// The same lacquer, brass and stitched velvet are used on the workshop
/// controls, the travel book and the in-flight pause menu.
extension Color {
    static let polarNight = Color(red: 0.028, green: 0.069, blue: 0.145)
    static let storyBlue = Color(red: 0.095, green: 0.216, blue: 0.321)
    static let snowBlue = Color(red: 0.77, green: 0.873, blue: 0.916)
    static let spruce = Color(red: 0.066, green: 0.406, blue: 0.395)
    static let oldGold = Color(red: 0.646, green: 0.36, blue: 0.138)
    static let letterInk = Color(red: 0.198, green: 0.155, blue: 0.157)
    static let holly = Color(red: 0.605, green: 0.065, blue: 0.127)
}

extension LinearGradient {
    static var brass: LinearGradient {
        LinearGradient(colors: [Color(red: 1, green: 0.97, blue: 0.77), .winterGold, .oldGold, .winterGold],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var velvet: LinearGradient {
        LinearGradient(colors: [Color(red: 0.119, green: 0.268, blue: 0.395),
                                Color(red: 0.073, green: 0.164, blue: 0.272)],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var paper: LinearGradient {
        LinearGradient(colors: [Color(red: 1.0, green: 0.963, blue: 0.829),
                                Color(red: 0.984, green: 0.896, blue: 0.716),
                                Color(red: 0.922, green: 0.784, blue: 0.571)],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

struct StoryArt: View {
    let name: String
    init(_ name: String) { self.name = name }
    var body: some View {
        Image(uiImage: UIImage(named: name) ?? UIImage())
            .resizable().scaledToFit().accessibilityHidden(true)
    }
}

/// Four-pointed painted reflections, also used for the page markers.
struct Glimmer: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let x = rect.midX, y = rect.midY
        let w = rect.width * 0.5, h = rect.height * 0.5
        path.move(to: CGPoint(x: x, y: y - h))
        path.addQuadCurve(to: CGPoint(x: x + w, y: y), control: CGPoint(x: x + w * 0.13, y: y - h * 0.12))
        path.addQuadCurve(to: CGPoint(x: x, y: y + h), control: CGPoint(x: x + w * 0.13, y: y + h * 0.12))
        path.addQuadCurve(to: CGPoint(x: x - w, y: y), control: CGPoint(x: x - w * 0.13, y: y + h * 0.12))
        path.addQuadCurve(to: CGPoint(x: x, y: y - h), control: CGPoint(x: x - w * 0.13, y: y - h * 0.12))
        return path
    }
}

struct StoryStar: View {
    var size: CGFloat = 12
    var body: some View {
        Glimmer().fill(LinearGradient.brass)
            .frame(width: size * 0.78, height: size)
            .shadow(color: .orange.opacity(0.7), radius: size * 0.32)
            .accessibilityHidden(true)
    }
}

/// A bookbinder's plate with recessed corners, outlined twice like foil stamping.
struct Bookplate: InsettableShape {
    var inset: CGFloat = 0
    func inset(by amount: CGFloat) -> Self { Self(inset: inset + amount) }

    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: inset, dy: inset)
        let d = min(17, min(r.width, r.height) * 0.21)
        let l = r.minX, t = r.minY, b = r.maxY, e = r.maxX
        var p = Path()
        p.move(to: CGPoint(x: l + d, y: t))
        p.addLine(to: CGPoint(x: e - d, y: t))
        p.addQuadCurve(to: CGPoint(x: e, y: t + d), control: CGPoint(x: e - d * 0.85, y: t + d * 0.85))
        p.addLine(to: CGPoint(x: e, y: b - d))
        p.addQuadCurve(to: CGPoint(x: e - d, y: b), control: CGPoint(x: e - d * 0.85, y: b - d * 0.85))
        p.addLine(to: CGPoint(x: l + d, y: b))
        p.addQuadCurve(to: CGPoint(x: l, y: b - d), control: CGPoint(x: l + d * 0.85, y: b - d * 0.85))
        p.addLine(to: CGPoint(x: l, y: t + d))
        p.addQuadCurve(to: CGPoint(x: l + d, y: t), control: CGPoint(x: l + d * 0.85, y: t + d * 0.85))
        p.closeSubpath()
        return p
    }
}

struct StoryPanel<Content: View>: View {
    private let content: Content
    private let paper: Bool
    private let frost: Bool

    init(paper: Bool = false, frost: Bool = true, @ViewBuilder content: () -> Content) {
        self.paper = paper
        self.frost = frost
        self.content = content()
    }

    var body: some View {
        content
            .foregroundStyle(paper ? Color.letterInk : Color.winterCream)
            .padding(.horizontal, 19).padding(.vertical, 18)
            .frame(maxWidth: .infinity)
            .background {
                Bookplate().fill(paper ? LinearGradient.paper : LinearGradient.velvet)
                    .overlay(Bookplate().strokeBorder(LinearGradient.brass, lineWidth: 1.6))
                    .overlay(Bookplate().inset(by: 5).stroke(
                        (paper ? Color.oldGold : Color.winterGold).opacity(0.34), lineWidth: 0.8))
                    .shadow(color: .black.opacity(0.36), radius: 6, y: 5)
            }
            .overlay(alignment: .topLeading) {
                if frost {
                    SnowRidge().fill(LinearGradient(colors: [.white, .snowBlue],
                                                  startPoint: .top, endPoint: .bottom))
                        .frame(width: 77, height: 10).offset(x: 16, y: -5)
                        .shadow(color: Color.winterInk.opacity(0.28), radius: 1, y: 1)
                        .allowsHitTesting(false)
                }
            }
    }
}

struct SnowRidge: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var p = Path()
        p.move(to: CGPoint(x: 0, y: h * 0.55))
        p.addCurve(to: CGPoint(x: w * 0.4, y: h * 0.23), control1: CGPoint(x: 2, y: 1), control2: CGPoint(x: w * 0.29, y: 0))
        p.addCurve(to: CGPoint(x: w, y: h * 0.47), control1: CGPoint(x: w * 0.6, y: h * 0.46), control2: CGPoint(x: w * 0.89, y: -1))
        p.addQuadCurve(to: CGPoint(x: w * 0.45, y: h * 0.69), control: CGPoint(x: w * 0.83, y: h * 0.96))
        p.addCurve(to: CGPoint(x: 0, y: h * 0.55), control1: CGPoint(x: w * 0.24, y: h * 0.61), control2: CGPoint(x: 2, y: h * 1.5))
        return p
    }
}

struct StoryButtonStyle: ButtonStyle {
    var secondary = false
    @Environment(\.isEnabled) private var enabled
    @Environment(\.accessibilityReduceMotion) private var reduced

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        let top = secondary ? Color(red: 0.13, green: 0.49, blue: 0.485) : Color(red: 0.923, green: 0.236, blue: 0.236)
        let bottom = secondary ? Color(red: 0.044, green: 0.251, blue: 0.283) : Color.holly
        let rim = secondary ? Color(red: 0.022, green: 0.152, blue: 0.193) : Color(red: 0.35, green: 0.033, blue: 0.092)
        return configuration.label
            .font(.system(secondary ? .headline : .title3, design: .rounded, weight: .bold))
            .foregroundStyle(Color.winterCream).lineLimit(2).minimumScaleFactor(0.7)
            .multilineTextAlignment(.center)
            .shadow(color: .black.opacity(0.33), radius: 1, y: 1.5)
            .padding(.horizontal, secondary ? 13 : 22).padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: secondary ? 46 : 53)
            .background {
                Capsule().fill(rim).offset(y: pressed ? 1 : 4)
                Capsule().fill(LinearGradient(colors: [top, bottom], startPoint: .top, endPoint: .bottom))
                    .overlay(Capsule().strokeBorder(LinearGradient.brass, lineWidth: 2))
                    .overlay(Capsule().inset(by: 5).stroke(Color.winterCream.opacity(0.36),
                                                            style: StrokeStyle(lineWidth: 0.8, dash: [3, 3])))
            }
            .contentShape(Capsule()).shadow(color: .black.opacity(0.26), radius: 4, y: 4)
            .offset(y: pressed ? 3 : 0).opacity(enabled ? 1 : 0.57)
            .animation(reduced ? nil : .easeOut(duration: 0.12), value: pressed)
    }
}

struct StoryCoin: View {
    let symbol: String
    var size: CGFloat = 45
    var red = false

    var body: some View {
        let upper = red ? Color(red: 0.924, green: 0.218, blue: 0.204) : Color(red: 0.175, green: 0.392, blue: 0.478)
        let lower = red ? Color.holly : Color(red: 0.05, green: 0.161, blue: 0.235)
        return ZStack {
            Circle().fill(Color.polarNight).offset(y: 3)
            Circle().fill(LinearGradient(colors: [upper, lower], startPoint: .topLeading, endPoint: .bottomTrailing))
            Circle().strokeBorder(LinearGradient.brass, lineWidth: 1.7)
            Circle().inset(by: 4).stroke(Color.winterCream.opacity(0.23), lineWidth: 0.8)
            Image(systemName: symbol).font(.system(size: size * 0.405, weight: .bold, design: .rounded))
                .foregroundStyle(Color.winterCream)
                .shadow(color: .black.opacity(0.45), radius: 0.6, y: 1.8)
        }
        .frame(width: size, height: size).shadow(color: .black.opacity(0.25), radius: 3, y: 3)
    }
}

struct StoryHeading: View {
    let title: String
    var body: some View {
        HStack(spacing: 9) {
            rule
            Text(title).font(.system(.title3, design: .serif, weight: .bold))
                .foregroundStyle(Color.winterCream).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true).layoutPriority(1)
                .shadow(color: .black.opacity(0.45), radius: 2, y: 2)
            rule.scaleEffect(x: -1, y: 1)
        }.accessibilityAddTraits(.isHeader)
    }

    private var rule: some View {
        HStack(spacing: 4) {
            Rectangle().fill(LinearGradient(colors: [.clear, .winterGold.opacity(0.86)],
                                             startPoint: .leading, endPoint: .trailing)).frame(height: 1)
            StoryStar(size: 10)
        }.frame(minWidth: 12, maxWidth: 83)
    }
}

struct StoryHeader: View {
    let title: String
    let backLabel: String
    let back: () -> Void
    var trailingIcon: String?
    var trailingLabel = ""
    var trailingAction: (() -> Void)?
    var singleLine = false
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: 7) {
            Button(action: back) { StoryCoin(symbol: "chevron.left", red: true) }
                .buttonStyle(.plain).accessibilityLabel(backLabel)
            Text(title)
                .font(.system(.largeTitle, design: .serif, weight: .heavy))
                .foregroundStyle(LinearGradient(colors: [Color.white, Color.winterCream, Color.winterGold],
                                                startPoint: .top, endPoint: .bottom))
                .lineLimit(singleLine ? 1 : (typeSize.isAccessibilitySize ? 3 : 2)).minimumScaleFactor(0.53)
                .multilineTextAlignment(.center).frame(maxWidth: .infinity)
                .shadow(color: .black.opacity(0.55), radius: 2, y: 3)
                .accessibilityAddTraits(.isHeader)
            if let trailingIcon, let trailingAction {
                Button(action: trailingAction) { StoryCoin(symbol: trailingIcon) }
                    .buttonStyle(.plain).accessibilityLabel(trailingLabel)
            } else {
                StoryStar(size: 17).frame(width: 45, height: 45)
            }
        }
        .padding(.horizontal, 17).padding(.top, 9).padding(.bottom, 9)
        .frame(maxWidth: 970)
    }
}

/// The controls are native buttons with visible, persistent selection and a
/// VoiceOver label. The paper folio is kept distinct from the dark controls.
struct StoryChoice: View {
    let options: [String]
    let selected: Int
    let pick: (Int) -> Void
    @Environment(\.dynamicTypeSize) private var typeSize
    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 3)) : AnyLayout(HStackLayout(spacing: 3))
        layout {
            ForEach(options.indices, id: \.self) { i in
                Button { pick(i) } label: {
                    Text(options[i])
                        .font(.system(.subheadline, design: .rounded, weight: .bold))
                        .lineLimit(typeSize.isAccessibilitySize ? 2 : 1).minimumScaleFactor(0.7)
                        .foregroundStyle(i == selected ? Color.letterInk : Color.snowBlue)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background {
                            if i == selected {
                                RoundedRectangle(cornerRadius: 14, style: .continuous).fill(LinearGradient.paper)
                                    .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(LinearGradient.brass, lineWidth: 1.2))
                                    .shadow(color: .black.opacity(0.3), radius: 2, y: 2)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(i == selected ? .isSelected : [])
            }
        }
        .padding(4).background(Color.polarNight.opacity(0.84), in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Color.winterGold.opacity(0.38)))
    }
}
