import UIKit
import SpriteKit
import SwiftUI

extension Vec2 {
    var cg: CGPoint { CGPoint(x: x, y: y) }
}

extension UIColor {
    convenience init(winter hex: Int, _ alpha: CGFloat = 1) {
        self.init(red: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255,
                  blue: CGFloat(hex & 255) / 255, alpha: alpha)
    }
}

struct FlightProjection: Equatable {
    let frame: CGRect
    init(_ size: CGSize, insets: UIEdgeInsets) {
        let usable = CGRect(origin: .zero, size: size).inset(by: insets)
        let scale = max(0, min(usable.width / 1000, usable.height / 1500))
        frame = CGRect(x: usable.midX - 500 * scale, y: usable.midY - 750 * scale,
                       width: 1000 * scale, height: 1500 * scale)
    }
    func point(_ p: CGPoint, tracking: Bool) -> Vec2? {
        guard frame.width > 0, tracking || frame.contains(p) else { return nil }
        return Vec2(x: (p.x - frame.minX) * 1000 / frame.width, y: (frame.maxY - p.y) * 1500 / frame.height)
            .clamped(minX: 52, minY: 52, maxX: 948, maxY: 1448)
    }
}

@MainActor
enum TownPainting {
    static let size = CGSize(width: 1560, height: 2460)
    static let palettes: [(Int,Int)] = [
        (0x91b9d0,0x285071),(0x8b9bbe,0x394760),(0xb3a6ad,0x515e7a),(0xa2b2bb,0x206074),(0x88b1ae,0x175264),
        (0xafa3bd,0x4e426a),(0x9babb6,0x3c5667),(0x8fb8c6,0x275078),(0xb5a09a,0x574369),(0xb0b4da,0x5c6290),
        (0x91b9ca,0x285578),(0x96acbb,0x36516d),(0xb49a9b,0x633c53),(0xb7bebf,0x48617b),(0xb9cacc,0x41616b),
        (0xa6b8d5,0x4f5170),(0x86b5d1,0x315080),(0x9bbad2,0x254774),(0xb99887,0x594973),(0xc59a88,0x593956),
        (0xd2a585,0x684553),(0xd6ad87,0x576281),(0xbb9a88,0x4c546a),(0xd4b18c,0x65515d),(0xa6acb1,0x57455b),
        (0x9099ba,0x4a4268),(0x80afa9,0x235270),(0xb9aecb,0x50467c),(0x8eabc1,0x293d62),(0xc78967,0x643849)
    ]
    static func render(_ city: City, lit: Bool = false, postcard: Bool = false, separateBridge: Bool = false) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.opaque = true
        format.scale = postcard ? 0.48 : 1
        let layout = TownLayout.plan(city)
        return UIGraphicsImageRenderer(size: size, format: format).image { canvas in
            let c = canvas.cgContext
            c.translateBy(x: 280, y: 1980)
            c.scaleBy(x: 1, y: -1)
            TownPainter(layout, context: c).draw(lit: lit, separateBridge: separateBridge)
        }
    }

    /// Separate, tightly cropped textures let a boat go behind the deck
    /// without duplicating a full-size background or covering the banks.
    static func installBridges(_ city: City, on map: SKNode) {
        let plan = TownLayout.plan(city)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        func install(_ lane: TownLayout.Lane, principal: Bool) {
            let bleed = principal ? 212.0 : 29.0
            let frame = lane.path.boundingBoxOfPath.insetBy(dx: -bleed, dy: -bleed).integral
            let image = UIGraphicsImageRenderer(size: frame.size, format: format).image { canvas in
                let c = canvas.cgContext
                c.translateBy(x: -frame.minX, y: frame.maxY)
                c.scaleBy(x: 1, y: -1)
                TownPainter(plan, context: c).deck(lane, principal: principal)
            }
            let node = SKSpriteNode(texture: SKTexture(image: image))
            node.position = CGPoint(x: frame.midX, y: frame.midY)
            node.zPosition = -9
            map.addChild(node)
        }
        for lane in plan.bridges { install(lane, principal: false) }
        if let lane = plan.crossing { install(lane, principal: true) }
    }

    static func houseArt(_ city: City, _ id: Int, _ lit: Bool) -> String {
        if city.warm && (city.number==30 || id.isMultiple(of:2)) {return lit ? "sunlit" : "adobe"}
        return (lit ? "lit" : "cottage") + String((city.number+id)%4+1)
    }

    static func landmarkPosition(_ city: City) -> Vec2 {
        if let tower=city.landmarks.first { return tower.position }
        let deck = TownGeography.district(city.id).crossing
        if let a = deck.first, let b = deck.last {
            return a.value.lerp(b.value, 0.5) + Vec2(x: 0, y: city.number == 1 ? 70 : 32)
        }
        switch city.number {
        case 2:return Vec2(x:536,y:857)
        case 3:return Vec2(x:492,y:663)
        case 4:return Vec2(x:499,y:827)
        case 5:return Vec2(x:476,y:764)
        case 6:return Vec2(x:556,y:904)
        case 17:return Vec2(x:439,y:682)
        case 20:return Vec2(x:470,y:777)
        default:return Vec2(x:475,y:602)
        }
    }
}

struct CityCard: View {
    let city: City
    @State private var painting: UIImage?
    var body: some View {
        ZStack {
            Color(red:0.11,green:0.23,blue:0.34)
            if let painting { Image(uiImage:painting).resizable().scaledToFill() }
        }
        .clipped()
        .task(id:city.id) { painting = TownPainting.render(city,lit:true,postcard:true) }
    }
}

/// Paint all fixed details into a single background texture. The flight scene
/// only animates the moving actors and a small selection of the lights.
@MainActor
private final class TownPainter {
    let c: CGContext
    let layout: TownLayout
    let city: City
    let n: Int
    let ground: Int
    let shadow: Int
    let frost: Int
    let ink = 0x0c203e
    let bounds = CGRect(x: -280, y: -480, width: 1560, height: 2460)
    var random: SplitMix64
    var washes = [Int: CGGradient]()
    let space = CGColorSpaceCreateDeviceRGB()

    init(_ plan: TownLayout, context: CGContext) {
        layout = plan
        c = context
        city = plan.city
        n = plan.city.number
        (ground, shadow) = TownPainting.palettes[plan.city.number - 1]
        frost = plan.city.warm ? 0xffdbac : 0xe4faff
        random = SplitMix64(seed: plan.city.seed &+ 492)
    }

    func draw(lit: Bool, separateBridge: Bool) {
        c.setLineCap(.round)
        c.setLineJoin(.round)
        landscape()
        c.saveGState()
        clipToLand()
        streets()
        for lot in layout.lots { miniature(lot) }
        for house in city.houses { yard(house.position, width: 172, fence: house.id.isMultiple(of: 2)) }
        c.restoreGState()
        rivers()
        c.setFillColor(UIColor(winter: city.warm ? 0x211d44 : 0x102950, 0.28).cgColor)
        c.fill(bounds)
        c.saveGState()
        clipToLand()
        for light in layout.lamps { lantern(light) }
        for (a, b) in layout.garlands { garland(a, b) }
        c.restoreGState()
        landmarks(separateBridge: separateBridge)
        for house in city.houses {
            let p = house.position
            glow(p + Vec2(x: 10, y: -48), 93, ink, 0.87, aspect: 0.56)
            if lit {
                glow(p, 128, 0xffb456, 0.93)
                paint(TownPainting.houseArt(city, house.id, true), p + Vec2(x: 0, y: -13), 165)
            }
        }
        let colors = [UIColor.clear.cgColor, UIColor(winter: 0x081c33, 0.14).cgColor,
                      UIColor(winter: 0x08182f, 0.96).cgColor]
        let edge = CGGradient(colorsSpace: space, colors: colors as CFArray, locations: [0, 0.71, 1])!
        c.saveGState()
        c.translateBy(x: 500, y: 750)
        c.scaleBy(x: 1, y: 1.51)
        c.drawRadialGradient(edge, startCenter: .zero, startRadius: 296, endCenter: .zero,
                             endRadius: 816, options: .drawsAfterEndLocation)
        c.restoreGState()
    }

    private func rnd(_ a: Double, _ b: Double) -> Double { Double.random(in: a...b, using: &random) }

    private func oval(_ p: Vec2, _ w: Double, _ h: Double, _ color: Int, _ alpha: Double = 1) {
        c.setFillColor(UIColor(winter: color, alpha).cgColor)
        c.fillEllipse(in: CGRect(x: p.x - w / 2, y: p.y - h / 2, width: w, height: h))
    }

    private func glow(_ p: Vec2, _ r: Double, _ color: Int, _ alpha: Double, aspect: Double = 1) {
        let wash: CGGradient
        if let cached = washes[color] { wash = cached }
        else {
            let colors = [1.0, 0.56, 0.16, 0].map { UIColor(winter: color, $0).cgColor }
            wash = CGGradient(colorsSpace: space, colors: colors as CFArray, locations: [0, 0.31, 0.69, 1])!
            washes[color] = wash
        }
        c.saveGState()
        c.translateBy(x: p.x, y: p.y)
        c.scaleBy(x: 1, y: aspect)
        c.setAlpha(alpha)
        c.drawRadialGradient(wash, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: r, options: [])
        c.restoreGState()
    }

    private func paint(_ key: String, _ p: Vec2, _ width: Double, _ alpha: Double = 1, turn: Double = 0) {
        guard let image = UIImage(named: key) else { return }
        c.saveGState()
        c.translateBy(x: p.x, y: p.y)
        c.rotate(by: turn)
        c.scaleBy(x: 1, y: -1)
        image.draw(in: CGRect(x: -width/2, y: -width/2, width: width, height: width), blendMode: .normal, alpha: alpha)
        c.restoreGState()
    }

    private func stroke(_ path: CGPath, _ width: Double, _ color: Int, _ alpha: Double = 1) {
        c.setLineWidth(width)
        c.setStrokeColor(UIColor(winter: color, alpha).cgColor)
        c.addPath(path)
        c.strokePath()
    }

    private func bar(_ a: Vec2, _ b: Vec2, _ w: Double, _ color: Int, _ alpha: Double = 1) {
        let path = CGMutablePath()
        path.move(to: a.cg)
        path.addLine(to: b.cg)
        stroke(path, w, color, alpha)
    }

    private func landscape() {
        let colors = [shadow, ground, ground, shadow].map { UIColor(winter: $0).cgColor }
        let g = CGGradient(colorsSpace: space, colors: colors as CFArray, locations: [0, 0.35, 0.67, 1])!
        c.drawLinearGradient(g, start: CGPoint(x: 180, y: -480), end: CGPoint(x: 900, y: 1980),
                             options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        for _ in 0..<75 {
            let p = Vec2(x: rnd(-280, 1280), y: rnd(-480, 1980))
            let dark = random.next().isMultiple(of: 2)
            glow(p, rnd(119, 352), dark ? shadow : frost, dark ? 0.42 : 0.22, aspect: rnd(0.41, 1.16))
        }
        for _ in 0..<132 {
            let p = Vec2(x: rnd(-190, 1190), y: rnd(-270, 1770))
            let span = rnd(22, 71)
            glow(p, span, shadow, 0.23, aspect: 0.35)
            for k in -1...1 {
                let q = p + Vec2(x: Double(k) * span * 0.28, y: rnd(1, 8))
                oval(q, span * rnd(0.38, 0.66), span * rnd(0.12, 0.24), frost, 0.15)
            }
        }
        // Frost catches light at grazing angles. The stipple is baked even
        // with Reduce Motion on, so the scene retains its depth without snow.
        for layer in 0..<2 {
            let dots = CGMutablePath()
            for _ in 0..<2700 {
                let d = rnd(0.7, 2.8)
                dots.addEllipse(in: CGRect(x: rnd(-210, 1200), y: rnd(-310, 1860), width: d * 1.42, height: d))
            }
            c.setFillColor(UIColor(winter: layer == 0 ? shadow : frost, 0.32).cgColor)
            c.addPath(dots)
            c.fillPath()
        }
        if [1, 5, 17, 27].contains(n) {
            for i in 0...8 {
                let x = Double(i) * 158 - 120
                let p = Vec2(x: x, y: 1300 + 186 * sin(x / 215))
                glow(p, 295, 0x69fbd9, 0.20, aspect: 0.58)
                glow(p + Vec2(x: 136, y: 129), 258, 0x9892fc, 0.16, aspect: 0.55)
            }
        } else {
            glow(Vec2(x: 845, y: 1034), 602, layout.tint, 0.19)
        }
    }

    // Both clips use the same rings as traffic and lot placement. Islands
    // inside a harbour are dry, including when a canal cuts through an island.
    private func clipToLand() {
        guard !layout.water.isEmpty else { return }
        c.beginPath()
        c.addRect(bounds)
        c.addPath(layout.water)
        c.clip(using: .evenOdd)
    }

    private func clipToWater() {
        c.beginPath()
        c.addPath(layout.water)
        c.clip(using: .evenOdd)
    }

    private func streets() {
        // Keep every way as its own subpath, including two-point alleys.
        // Paint kerbs before paving so the roads join cleanly at junctions.
        var roads = [Double: CGMutablePath]()
        for lane in layout.streets where lane.points.count >= 2 && lane.width > 0 {
            let path = roads[lane.width] ?? CGMutablePath()
            path.addPath(lane.path)
            roads[lane.width] = path
        }
        let groups = roads.sorted { $0.key < $1.key }
        for (w, path) in groups { stroke(path, w + 12, shadow, 0.23) }
        for (w, path) in groups { stroke(path, w + 7, frost, 0.48) }
        for (w, path) in groups { stroke(path, w + 3, ground, 0.91) }
        for (w, path) in groups {
            stroke(path, w, shadow, 0.78)
            stroke(path, w * 0.82, ground, 0.34)
            stroke(path, w * 0.56, shadow, 0.36)
            stroke(path, w * 0.33, ground, 0.22)
        }
        c.saveGState()
        c.setLineDash(phase: 3, lengths: [8, 16])
        for (w, path) in groups where w >= 24 { stroke(path, 1.6, 0xffecb5, 0.43) }
        c.restoreGState()
    }

    private func rivers() {
        let water = layout.water
        guard !water.isEmpty else { return }
        let area = water.boundingBoxOfPath.intersection(bounds)
        guard !area.isEmpty else { return }
        let teal = [4, 5, 19, 23, 27].contains(n)
        let deep = n == 1 ? 0x356589 : teal ? 0x104964 : 0x11345a
        let surface = n == 1 ? 0x6ea6c2 : teal ? 0x287e89 : 0x285687
        let surf = n == 1 ? 0xa4e2f3 : teal ? 0x5bdfce : 0x70c0e7

        // The water fill covers the inner half of the snowy quay, leaving
        // even narrow channels at their mapped width.
        stroke(water, 18, shadow, 0.36)
        stroke(water, 12, frost, 0.72)
        stroke(water, 7, 0x48627a, 0.94)
        stroke(water, 3, ink, 0.91)
        c.saveGState()
        defer { c.restoreGState() }
        clipToWater()
        let colors = [deep, surface, deep, surface, deep].map { UIColor(winter: $0).cgColor }
        let depth = CGGradient(colorsSpace: space, colors: colors as CFArray, locations: [0, 0.25, 0.46, 0.76, 1])!
        c.drawLinearGradient(depth, start: CGPoint(x: area.minX, y: area.minY),
                             end: CGPoint(x: area.maxX, y: area.maxY), options: [])
        stroke(water, 46, surf, 0.10)
        stroke(water, 19, surf, 0.18)
        stroke(water, 9, ink, 0.38)
        stroke(water, 3, ink, 0.72)

        // Bake clusters of ripples in three passes. The water mask clips
        // every glint and its shadow, even along tiny inlets and piers.
        let troughs = CGMutablePath(), ripples = CGMutablePath(), glints = CGMutablePath()
        let count = Int(area.width * area.height / 1250) + 1
        for i in 0..<count {
            let x = rnd(area.minX, area.maxX), y = rnd(area.minY, area.maxY)
            let w = rnd(6, 37)
            ripples.move(to: CGPoint(x: x - w / 2, y: y))
            ripples.addQuadCurve(to: CGPoint(x: x + w / 2, y: y), control: CGPoint(x: x, y: y + rnd(-3, 3)))
            troughs.move(to: CGPoint(x: x - w / 3, y: y - 3))
            troughs.addLine(to: CGPoint(x: x + w / 2, y: y - 3))
            if i.isMultiple(of: 3) {
                glints.move(to: CGPoint(x: x, y: y + 5))
                glints.addLine(to: CGPoint(x: x + w * 0.42, y: y + 5))
            }
            if n == 1, i.isMultiple(of: 23) {
                let joint = CGPoint(x: x + 28, y: y + 19)
                glints.move(to: CGPoint(x: x, y: y))
                glints.addLine(to: joint)
                glints.addLine(to: CGPoint(x: x + 54, y: y + 25))
                glints.move(to: joint)
                glints.addLine(to: CGPoint(x: x + 32, y: y + 32))
            }
        }
        stroke(troughs, 2.4, ink, 0.20)
        stroke(ripples, 1.9, surf, 0.35)
        stroke(glints, 1.6, frost, 0.39)
        for lamp in layout.lamps {
            guard let p = lamp.reflection else { continue }
            glow(p, 29, lamp.color, 0.54, aspect: 2.8)
            for j in -6...6 {
                let center = p + Vec2(x: rnd(-7, 7), y: Double(j) * 6 + rnd(-1.8, 1.8))
                let w = rnd(5, 23) * (1 - abs(Double(j)) / 10)
                oval(center, w, rnd(1.5, 3.6), j.isMultiple(of: 3) ? 0xffedc2 : lamp.color, rnd(0.45, 0.82))
            }
        }
    }

    private func miniature(_ lot: TownLayout.Lot) {
        let p = lot.center, w = lot.size
        let foot = p + Vec2(x: 0, y: -w * 0.23)
        glow(foot + Vec2(x: w * 0.19, y: -w * 0.07), w * 0.71, ink, 0.67, aspect: 0.48)
        oval(foot, w * 0.77, w * 0.24, ink, 0.29)
        if lot.tree {
            paint("pine", p, w, 0.97, turn: lot.turn * 0.14)
            guard lot.festive else { return }
            let gold = 0xffbf42
            for row in 0...2 {
                let count = row + 3
                for i in 0..<count {
                    let t = Double(i) / Double(count - 1) - 0.5
                    let x = w * t * (0.25 + Double(row) * 0.085)
                    let y = w * (0.115 - Double(row) * 0.121 + t * t * 0.18)
                    let q = p + Vec2(x: x, y: y)
                    let tint = [gold, layout.tint, 0xff6742][(i + row) % 3]
                    glow(q, 7, tint, 0.76)
                    oval(q, 3.6, 3.6, i.isMultiple(of: 2) ? 0xffefad : tint)
                }
            }
            let tip = p + Vec2(x: 0, y: w * 0.33)
            glow(tip, 16, gold, 0.83)
            bar(tip - Vec2(x: 0, y: 4), tip + Vec2(x: 0, y: 4), 2.5, 0xffec9a)
            bar(tip - Vec2(x: 3, y: 0), tip + Vec2(x: 3, y: 0), 2, 0xffec9a)
        } else {
            let key = TownPainting.houseArt(city, lot.style, lot.festive)
            if lot.festive { glow(foot, w * 0.82, 0xffac4a, 0.58, aspect: 0.64) }
            paint(key, p, w, 0.92, turn: lot.turn)
            if lot.festive {
                let door = p + Vec2(x: sin(lot.turn), y: -cos(lot.turn)) * (w * 0.24)
                glow(door, w * 0.32, lot.style == 1 ? 0xff9250 : 0xffc55c, 0.46)
                glow(door + Vec2(x: 3, y: -9), w * 0.50, 0xffbe62, 0.30, aspect: 0.54)
            }
        }
    }

    /// The dry-ground clip trims snow, rails and footsteps at the bank.
    private func yard(_ p: Vec2, width w: Double, fence: Bool) {
        let floor = p + Vec2(x: 0, y: -12)
        glow(floor, w * 0.75, frost, 0.78, aspect: 0.79)
        for i in 0...6 {
            let a = Double(i) * .pi / 3.5
            let q = floor + Vec2(x: 0.39 * w * cos(a), y: 0.33 * w * sin(a))
            oval(q - Vec2(x: 0, y: 3), 32, 15, shadow, 0.29)
            oval(q, rnd(28, 38), rnd(12, 20), frost, 0.58)
        }
        if fence {
            let a = p + Vec2(x: -79, y: -35)
            let b = p + Vec2(x: -51, y: -71)
            bar(a, b, 6, 0x54333a, 0.8)
            bar(a + Vec2(x: 0, y: 3), b + Vec2(x: 0, y: 3), 3, frost)
            for i in 0...3 {
                let post = a.lerp(b, Double(i) / 3)
                bar(post - Vec2(x: 0, y: 5), post + Vec2(x: 0, y: 8), 5, 0x744036)
                oval(post + Vec2(x: 0, y: 8), 7, 5, frost)
            }
        }
        for i in 0...6 {
            let step = Double(i)
            let q = p + Vec2(x: 3 * step + (i.isMultiple(of: 2) ? -3 : 3), y: -65 - 6 * step)
            oval(q, 4.5, 6, shadow, 0.56)
            oval(q - Vec2(x: 0, y: 1.5), 4.5, 4, frost, 0.43)
        }
    }

    private func lantern(_ light: TownLayout.Light) {
        let p = light.point, col = light.color
        let short = n == 30
        let paper = n == 25 || short
        let peak = p + Vec2(x: 0, y: short ? 5 : 13)
        glow(p, 44, col, 0.60, aspect: 0.68)
        bar(p - Vec2(x: 2, y: 0), p + Vec2(x: 12, y: -8), 4.5, ink, 0.42)
        oval(p, 9, 5, ink, 0.82)
        bar(p, peak, 3.4, ink)
        let flame = paper ? 0xff7437 : col
        glow(peak, 27, flame, 0.89)
        oval(peak, paper ? 11 : 8.7, paper ? 14 : 10, flame)
        oval(peak, 5.4, 7.8, 0xffefb0)
        oval(peak + Vec2(x: 0, y: 5.6), 9, 3.3, ink, 0.90)
        if !city.warm { oval(peak + Vec2(x: 0, y: 6.6), 8.2, 2.2, frost) }
    }

    private func garland(_ a: Vec2, _ b: Vec2) {
        let h = Vec2(x: 0, y: 13)
        bar(b, b + h, 3.4, ink, 0.76)
        let wire = CGMutablePath()
        wire.move(to: (a + h).cg)
        wire.addQuadCurve(to: (b + h).cg, control: (a.lerp(b, 0.5) - Vec2(x: 0, y: 14)).cg)
        stroke(wire, 1.9, ink, 0.73)
        for i in 1...7 {
            let t = Double(i) / 8
            let q = a.lerp(b, t) + Vec2(x: 0, y: 11 - 54 * t * (1 - t))
            let color = [0xffc652, layout.tint, 0xff714e, 0xffcc79][i % 4]
            glow(q, 10, color, 0.80)
            oval(q, 4.7, 6, color)
            oval(q + Vec2(x: 0, y: 0.6), 2.8, 3.7, 0xffefbe)
        }
    }

    /// Draw a real span, including the dry abutments. The same function
    /// paints the flat Watch plate and the occluding layer above live boats.
    func deck(_ lane: TownLayout.Lane, principal: Bool) {
        guard let first = lane.points.first, let last = lane.points.last else { return }
        let w = lane.width
        let path: CGPath
        if principal, let bridge = layout.bridge {
            // Rise from the quays to the snowy upper walkway. Leave both
            // arches open all the way down to the reflected light.
            let walkway = bridge.center - Vec2(x: 0, y: bridge.size * 0.17)
            let reach = Vec2(x: bridge.size * 0.428, y: 0)
            let step = first.x < last.x ? reach : reach * -1
            path = TownLayout.Lane([first, walkway - step, walkway + step, last], width: w).path
        } else {
            path = lane.path
        }
        c.saveGState()
        defer { c.restoreGState() }
        c.setLineJoin(.round)
        c.setLineCap(.butt)
        c.saveGState()
        c.translateBy(x: 2, y: -6)
        stroke(path, w + 6, ink, 0.77)
        c.restoreGState()
        stroke(path, w + 5, 0x21314b)
        stroke(path, w + 2, 0xac7c51)
        stroke(path, w - 3, frost)
        stroke(path, w - 8, 0x3c516b)
        stroke(path, w - 12, 0x6e849d)
        c.saveGState()
        c.setLineDash(phase: 1, lengths: [3, 10])
        stroke(path, 1.7, 0xffedbe, 0.85)
        c.restoreGState()
        for (end, next) in [(first, lane.points[1]), (last, lane.points[lane.points.count - 2])] {
            let f = (next - end).normalized()
            for side in [-1.0, 1.0] {
                let p = end + Vec2(x: -f.y, y: f.x) * (w * 0.49 * side)
                oval(p, 8, 8, ink)
                glow(p, 21, 0xffb94d, 0.81)
                oval(p, 5, 5, 0xffedaf)
            }
        }
        guard principal else { return }
        if let bridge = layout.bridge {
            paint("city11a", bridge.center, bridge.size)
            return
        }

        // Align the model's deck with the mapped crossing by shearing its
        // ground plane. Towers, pylons and roofs remain upright on screen.
        let delta = last - first
        let center = first.lerp(last, 0.5)
        let breadth = max(n == 1 ? 298 : n == 29 ? 125 : 207, abs(delta.x) * 1.09)
        let baseline: (height: Double, incline: Double)
        switch n {
        case 1:  baseline = (0.2108, 0.0863)
        case 7:  baseline = (0.1734, -0.0502)
        case 8:  baseline = (0.1000, -0.1430)
        case 14: baseline = (0.1406, -0.0603)
        case 18: baseline = (0.1297, -0.0603)
        case 19: baseline = (0.2596, 0.0704)
        default: baseline = (0.1314, -0.1358)
        }
        let slope = delta.y / delta.x
        c.translateBy(x: center.x, y: center.y)
        c.concatenate(CGAffineTransform(a: 1, b: slope - baseline.incline, c: 0, d: 1, tx: 0, ty: 0))
        paint(n == 29 ? "city29b" : String(format: "city%02da", n),
              Vec2(x: 0, y: baseline.height * breadth), breadth)
    }

    private func landmarks(separateBridge: Bool) {
        let center = TownPainting.landmarkPosition(city)
        if let bridge = layout.bridge {
            let foot = bridge.waterline
            glow(foot, 142, ink, 0.76, aspect: 0.37)
            c.saveGState()
            clipToWater()
            for side in [-1.0, 1.0] {
                let p = foot + Vec2(x: side * bridge.archOffset, y: -15)
                glow(p, 35, 0xffb457, 0.52, aspect: 1.7)
                for row in 0..<8 {
                    let j = Double(row)
                    oval(p + Vec2(x: 4 * sin(j * 2), y: -j * 5), 18 - j, 2, 0xffdc89, 0.66 - j * 0.07)
                }
            }
            c.restoreGState()
        }
        if !separateBridge {
            for lane in layout.bridges { deck(lane, principal: false) }
            if let lane = layout.crossing { deck(lane, principal: true) }
        }
        let extra = TownLayout.otherSites(n)
        if n == 1 {
            paint("city01b", extra[0], 192)
            paint("city01c", extra[1], 153)
        }
        if n == 29 { paint("city29d", extra[0], 220) }
        if layout.crossing != nil && n != 29 { return }
        let anchor = String(format: "city%02da", n)
        let span: Double = n == 29 ? 234 : city.landmarks.isEmpty ? 244 : 230
        let baseY = center.y - (city.landmarks.isEmpty ? 0 : n == 29 ? 76 : 55)
        // The plinth sits near the bottom of the orthographic image. Cast
        // the shadow and pools of light on the square at its feet.
        let groundPoint = Vec2(x: center.x, y: baseY - span * 0.34)
        c.saveGState()
        clipToLand()
        glow(groundPoint + Vec2(x: 14, y: -10), span * 0.60, ink, 0.87, aspect: 0.45)
        glow(groundPoint, span * 0.56, layout.tint, 0.33, aspect: 0.57)
        glow(groundPoint + Vec2(x: 0, y: -14), span * 0.41, ink, 0.85, aspect: 0.28)
        glow(groundPoint + Vec2(x: -8, y: -24), span * 0.29, 0xffbf61, 0.48, aspect: 0.35)
        c.restoreGState()
        paint(anchor, Vec2(x: center.x, y: baseY), span)
        if city.landmarks.count == 2 {
            let p = city.landmarks[1].position
            glow(p - Vec2(x: -10, y: 103), 109, ink, 0.76, aspect: 0.52)
            paint(n == 28 ? "city02a" : "city29c", p - Vec2(x: 0, y: 60), 213)
        }
    }
}


#if DEBUG
extension TownPainting {
    // Freeze the same street, tree and harbor plan for low-power watchOS.
    // Export only the backdrop. Chimneys, sleighs and scenery stay interactive.
    static func exportWatchPlates() async {
        for city in City.all {
            guard !Task.isCancelled else { return }
            autoreleasepool {
                let plate = render(city, postcard: true)
                let url = URL.documentsDirectory.appending(path: "town-" + city.id + ".jpg")
                try? plate.jpegData(compressionQuality: 0.83)?.write(to: url, options: .atomic)
            }
            try? await Task.sleep(for: .milliseconds(60))
        }
    }
}
#endif
