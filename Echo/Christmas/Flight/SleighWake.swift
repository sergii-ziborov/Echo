import SpriteKit
import UIKit

/// A cross section through two runners. The fine cores sit inside a much
/// wider, soft scattering of light. Shared textures keep the wake batchable.
@MainActor
enum SnowLight {
    static let star: SKTexture = {
        let f = UIGraphicsImageRendererFormat()
        f.scale = 1
        let image = UIGraphicsImageRenderer(size: CGSize(width: 96, height: 96), format: f).image { renderer in
            let c = renderer.cgContext
            c.translateBy(x: 48, y: 48)
            c.setFillColor(UIColor.white.cgColor)
            c.setShadow(offset: .zero, blur: 12, color: UIColor.white.cgColor)
            c.move(to: CGPoint(x: 0, y: -48))
            c.addCurve(to: CGPoint(x: 38, y: 0), control1: CGPoint(x: 5, y: -7), control2: CGPoint(x: 7, y: -4))
            c.addCurve(to: CGPoint(x: 0, y: 48), control1: CGPoint(x: 7, y: 4), control2: CGPoint(x: 5, y: 7))
            c.addCurve(to: CGPoint(x: -38, y: 0), control1: CGPoint(x: -5, y: 7), control2: CGPoint(x: -7, y: 4))
            c.addCurve(to: CGPoint(x: 0, y: -48), control1: CGPoint(x: -7, y: -4), control2: CGPoint(x: -5, y: -7))
            c.fillPath()
        }
        return SKTexture(image: image)
    }()

    static let ember = beam(0xff7112, center: 0xffcc52)
    static let silver = beam(0x50b3fa, center: 0xccfbff)
    static let white = beam(0x99dfff, center: 0xfffaf1)

    private static func beam(_ edge: Int, center: Int) -> SKTexture {
        let f = UIGraphicsImageRendererFormat()
        f.scale = 1
        let image = UIGraphicsImageRenderer(size: CGSize(width: 12, height: 128), format: f).image { renderer in
            let c = renderer.cgContext
            let stops: [(CGFloat, Int, CGFloat)] = [
                (0,edge,0), (0.12,edge,0.09), (0.24,edge,0.32),
                (0.295,center,0.85), (0.32,0xfff8eb,1), (0.34,center,0.78),
                (0.41,edge,0.27), (0.50,edge,0.19), (0.59,edge,0.27),
                (0.66,center,0.78), (0.68,0xfff8eb,1), (0.705,center,0.85),
                (0.76,edge,0.32), (0.88,edge,0.09), (1,edge,0)
            ]
            let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                      colors: stops.map { UIColor(winter: $0.1, $0.2).cgColor } as CFArray,
                                      locations: stops.map(\.0))!
            c.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: 128), options: [])
        }
        return SKTexture(image: image)
    }

    static func point(_ color: Int, size: Double, flare: Bool = false) -> SKSpriteNode {
        let node = SKSpriteNode(texture: flare ? star : SpritePaint.halo, color: UIColor(winter: color),
                                size: CGSize(width: size, height: size))
        node.colorBlendFactor = 1
        node.blendMode = .add
        return node
    }

    /// Event accents are short-lived and never tied to a steering target.
    static func burst(on root: SKNode, at p: Vec2, tint: Int, radius: Double, delay: Double = 0,
                      count: Int = 12, inward: Bool = false) {
        let group = SKNode()
        group.position = p.cg
        group.zPosition = 48
        group.alpha = 0
        root.addChild(group)
        let bloom = point(tint, size: radius * 1.85)
        bloom.alpha = 0
        group.addChild(bloom)
        bloom.run(.sequence([.wait(forDuration: delay), .fadeAlpha(to: 0.68, duration: 0.1),
                             .fadeOut(withDuration: 0.48)]))
        group.run(.sequence([.wait(forDuration: delay), .fadeIn(withDuration: 0.03),
                             .wait(forDuration: 1.15), .removeFromParent()]))
        for i in 0..<count {
            let a = Double(i) * 2.39996 + p.y
            let d = radius * (0.58 + Double(i * 31 % 11) * 0.045)
            let offset = Vec2(x: d * cos(a), y: d * sin(a))
            let star = point(i.isMultiple(of: 3) ? 0xfff9ea : tint,
                             size: i.isMultiple(of: 3) ? 32 : 19, flare: i.isMultiple(of: 3))
            group.addChild(star)
            star.position = (offset * (inward ? 1 : 0.12)).cg
            star.zRotation = a / 3
            star.alpha = 0
            let length = 0.46 + Double(i % 4) * 0.08
            let drift = SKAction.move(to: (offset * (inward ? 0 : 1)).cg, duration: length)
            drift.timingMode = inward ? .easeIn : .easeOut
            let shimmer = SKAction.sequence([.fadeIn(withDuration: 0.07), .wait(forDuration: length * 0.28),
                                            .fadeOut(withDuration: length * 0.6)])
            star.run(.sequence([.wait(forDuration: delay + Double(i % 3) * 0.036),
                                .group([drift, shimmer, .rotate(byAngle: 0.83, duration: length),
                                        .scale(to: 0.26, duration: length)])]))
        }
    }
}

@MainActor
final class SleighWake {
    let root = SKNode()
    private let ghost: Bool
    private let strip: [SKSpriteNode]
    private let flecks: [SKSpriteNode]
    private let lanterns: Bool

    init(ghost: Bool, decoration: Int) {
        self.ghost = ghost
        lanterns = !ghost && decoration == 4
        let beam = ghost ? SnowLight.silver : (decoration == 1 ? SnowLight.white : SnowLight.ember)
        strip = (0..<(ghost ? 8 : 23)).map { _ in
            let node = SKSpriteNode(texture: beam)
            node.blendMode = .add
            return node
        }
        let palette = ghost ? [0xc3f7ff, 0x8bdfff] : decoration == 1 ? [0xfffcf4, 0xd0faff]
            : decoration == 4 ? [0xffcf50, 0xfe625b, 0x72ffd5, 0xfbdb8e] : [0xfff7d6, 0xffaf37, 0xffd967]
        flecks = (0..<(ghost ? 9 : 49)).map { i in
            SnowLight.point(palette[i % palette.count], size: i % 4 == 0 ? 34 : 17, flare: i % 4 == 0)
        }
        root.zPosition = ghost ? 35 : 37
        for sprite in strip + flecks { root.addChild(sprite) }
    }

    // Each fleck belongs to a sample of the recorded path. It drifts away from
    // the runner in world space. Rewinding automatically discards later light.
    func draw(path: [Vec2], tick: Int, head: Vec2, boost: Bool, busy: Bool, reduced: Bool) {
        let stride = ghost ? (busy ? 4 : 5) : (boost ? 4 : 3)
        let visible = reduced ? (ghost ? 6 : 11) : strip.count
        var near = head
        for (i, segment) in strip.enumerated() {
            let sample = tick - (i + 1) * stride
            guard i < visible, sample >= 0 else { segment.isHidden = true; continue }
            let far = path[sample]
            let step = near - far
            let length = step.length
            defer { near = far }
            guard length > 0.8 else { segment.isHidden = true; continue }
            let life = 1 - Double(i) / Double(visible)
            let width = ghost ? 41.0 : (boost ? 78.0 : 62.0)
            segment.isHidden = false
            segment.position = near.lerp(far, ghost ? 0.39 : 0.5).cg
            segment.zRotation = atan2(step.y, step.x)
            segment.size = CGSize(width: ghost ? length * 0.61 : length + 0.85,
                                  height: width * (0.37 + 0.63 * sqrt(life)))
            segment.alpha = (ghost ? 0.70 : 0.98) * life * (0.45 + 0.55 * life)
        }
        let step = ghost ? 5 : 2
        let limit = reduced ? 0 : (busy && ghost ? 6 : flecks.count)
        for (i, point) in flecks.enumerated() {
            guard i < limit else { point.isHidden = true; continue }
            let age = (tick - i * step + step * flecks.count) % (step * flecks.count)
            let k = tick - age
            guard k >= 2, age > 2, path[k].distance(to: path[k-2]) > 0.35 else {
                point.isHidden = true
                continue
            }
            let t = Double(age) / Double(step * limit)
            guard t < 1 else { point.isHidden = true; continue }
            let normal = (path[k] - path[k-2]).normalized()
            let sign = i.isMultiple(of: 2) ? 1.0 : -1.0
            let spread = ghost ? 14.0 : (boost ? 71.0 : 49.0)
            let phase = Double(k % 193) * 1.883 + Double(i % 7) * 0.73
            let outward = sign * (12 + sqrt(t) * spread * sin(phase + t * 3))
            let drift = Vec2(x: -normal.y * outward + sin(phase) * t * 13,
                             y: normal.x * outward + t * (cos(phase) * 23 - 25 * t))
            point.isHidden = false
            point.position = (path[k] + drift).cg
            let shine = 0.82 + 0.18 * sin(phase + t * 17)
            point.alpha = min(1, (1 - t) * 1.75) * shine
            point.setScale((ghost ? 0.66 : lanterns || boost ? 1.46 : 1.26) * (1.32 - 0.65 * t) * shine)
            point.zRotation = 0.22 + sign * t * 1.4
        }
    }
}
