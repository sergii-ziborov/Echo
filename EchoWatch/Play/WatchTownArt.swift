import SpriteKit
import WatchKit

/// All art is in the canonical 1000×1500 map. Only the root is projected.
@MainActor
final class WatchTownArt {
    let root = SKNode()
    private var lights = [(marker: SKNode, light: SKNode)]()
    private let gold = SKColor(red: 1, green: 0.81, blue: 0.35, alpha: 1)
    private let ruby = SKColor(red: 0.87, green: 0.12, blue: 0.17, alpha: 1)
    private let reduced = WKAccessibilityIsReduceMotionEnabled()

    init(city: City) {
        landscape(city)
        let full = City.all[city.number - 1]
        let landmark = Self.sprite(Winter.landmark(city), width: city.landmarks.isEmpty ? 325 : 225)
        landmark.position = Self.point(city.landmarks.first?.position ?? scenicCenter(full))
        landmark.zPosition = 1
        root.addChild(landmark)
        for (index, tower) in city.landmarks.enumerated() {
            let p = Self.point(tower.position)
            if index > 0 {
                let spire = Self.sprite("pine", width: 145)
                spire.position = p
                spire.zPosition = 1
                root.addChild(spire)
            }
            let ridge = circle(tower.radius, color: .white.withAlphaComponent(0.8), weight: 11)
            ridge.position = p
            ridge.zPosition = 3
            root.addChild(ridge)
            let stripes = CGMutablePath()
            for j in 0..<8 {
                let a = Double(j) * .pi / 4
                stripes.addArc(center: p, radius: tower.radius, startAngle: a, endAngle: a + .pi / 8, clockwise: false)
                stripes.move(to: CGPoint(x: p.x + cos(a + .pi / 4) * tower.radius, y: p.y + sin(a + .pi / 4) * tower.radius))
            }
            let edge = SKShapeNode(path: stripes)
            edge.strokeColor = ruby
            edge.lineWidth = 11
            edge.zPosition = 3.1
            root.addChild(edge)
        }
        for house in full.houses.dropFirst(city.houses.count) {
            let building = Self.sprite("cottage\(house.id % 4 + 1)", width: 123)
            building.position = Self.point(house.position)
            building.zPosition = 1.5
            building.alpha = 0.65
            root.addChild(building)
        }
        for house in city.houses { cottage(house, in: city) }
        let arrival = circle(62, color: gold, weight: 9)
        arrival.position = Self.point(city.arrival)
        arrival.yScale = 0.62
        arrival.zPosition = 2
        arrival.glowWidth = 10
        root.addChild(arrival)
        if !reduced {
            arrival.run(.repeatForever(.sequence([.fadeAlpha(to: 0.43, duration: 1.2), .fadeIn(withDuration: 1.2)])))
            if !city.warm { addSnow() }
        }
    }

    private func scenicCenter(_ city: City) -> Vec2 {
        let occupied = city.houses.map(\.position) + [city.arrival]
        var best = Vec2(x: 500, y: 750)
        var distance = 0.0
        for x in stride(from: 210, through: 790, by: 95) {
            for y in stride(from: 240, through: 1260, by: 95) {
                let point = Vec2(x: Double(x), y: Double(y))
                let gap = occupied.reduce(1_500.0) { min($0, point.distance(to: $1)) }
                if gap > distance { distance = gap; best = point }
            }
        }
        return best
    }

    static func sprite(_ name: String, width: CGFloat) -> SKSpriteNode {
        let node = SKSpriteNode(imageNamed: name)
        node.size = CGSize(width: width, height: width * node.size.height / max(1, node.size.width))
        return node
    }

    static func point(_ p: Vec2) -> CGPoint { CGPoint(x: p.x, y: p.y) }

    func illuminate(_ frame: WristFrame) {
        for (id, pair) in lights.enumerated() {
            let lit = frame.isLit(id)
            guard pair.marker.isHidden != lit else { continue }
            pair.marker.isHidden = lit
            pair.light.isHidden = !lit
            pair.light.removeAllActions()
            pair.light.setScale(1)
            if lit, !reduced {
                pair.light.run(.sequence([.scale(to: 1.3, duration: 0.14), .scale(to: 1, duration: 0.26)]))
            }
        }
    }

    private func cottage(_ house: House, in city: City) {
        let p = Self.point(house.position)
        let variant = (house.id + city.number) % 4 + 1
        let node = Self.sprite("cottage\(variant)", width: city.houses.count <= 7 ? 220 : 175)
        node.position = CGPoint(x: p.x, y: p.y - node.size.height * 0.14)
        node.zPosition = 2
        root.addChild(node)

        let marker = SKNode()
        marker.position = p
        marker.zPosition = 4
        let ribbon = SKShapeNode(rectOf: CGSize(width: 68, height: 53), cornerRadius: 7)
        ribbon.fillColor = ruby
        ribbon.strokeColor = gold
        ribbon.lineWidth = 7
        marker.addChild(ribbon)
        for side in [-1, 1] {
            let loop = circle(15, color: gold, weight: 9)
            loop.position = CGPoint(x: 14 * side, y: 39)
            marker.addChild(loop)
        }
        let tie = SKSpriteNode(color: gold, size: CGSize(width: 12, height: 54))
        marker.addChild(tie)
        root.addChild(marker)

        let light = SKNode()
        light.position = node.position
        light.addChild(Self.sprite("lit\(variant)", width: node.size.width))
        light.zPosition = 4
        light.isHidden = true
        let lamp = circle(16, color: gold, weight: 2)
        lamp.fillColor = gold
        lamp.position = CGPoint(x: -18, y: -38)
        lamp.glowWidth = 25
        light.addChild(lamp)
        root.addChild(light)
        lights.append((marker, light))
    }

    private func circle(_ radius: CGFloat, color: SKColor, weight: CGFloat) -> SKShapeNode {
        let node = SKShapeNode(circleOfRadius: radius)
        node.strokeColor = color
        node.lineWidth = weight
        return node
    }

    private func landscape(_ city: City) {
        let tones: [SKColor] = [
            SKColor(red: 0.24, green: 0.39, blue: 0.55, alpha: 1),
            SKColor(red: 0.19, green: 0.39, blue: 0.43, alpha: 1),
            SKColor(red: 0.29, green: 0.34, blue: 0.54, alpha: 1)
        ]
        let ground = SKSpriteNode(color: city.warm ? SKColor(red: 0.37, green: 0.29, blue: 0.30, alpha: 1) :
                                    tones[(city.number - 1) % tones.count], size: CGSize(width: 2400, height: 2200))
        ground.position = CGPoint(x: 500, y: 750)
        root.addChild(ground)

        let banks = CGMutablePath()
        let y = CGFloat(560 + city.number * 131 % 480)
        banks.move(to: CGPoint(x: -610, y: y + 360))
        banks.addCurve(to: CGPoint(x: 1750, y: y - 410),
                       control1: CGPoint(x: 160, y: y - 650),
                       control2: CGPoint(x: 720, y: y + 630))
        let river = ![13, 16, 21, 24, 30].contains(city.number)
        for width: CGFloat in [150, 128] {
            let water = SKShapeNode(path: banks)
            water.lineWidth = river ? width : width * 0.48
            water.strokeColor = width == 150 ? .white.withAlphaComponent(0.32)
                : river ? SKColor(red: 0.07, green: 0.23, blue: 0.36, alpha: 1) : .white.withAlphaComponent(0.15)
            water.zPosition = width == 150 ? 0.1 : 0.2
            root.addChild(water)
        }
        let streets = CGMutablePath()
        for house in city.houses {
            let p = Self.point(house.position)
            streets.move(to: p)
            streets.addLine(to: CGPoint(x: 500, y: p.y + 75))
        }
        streets.move(to: CGPoint(x: 500, y: -40))
        streets.addLine(to: CGPoint(x: 500, y: 1540))
        let paths = SKShapeNode(path: streets)
        paths.lineWidth = 26
        paths.strokeColor = .white.withAlphaComponent(0.14)
        paths.zPosition = 0.3
        root.addChild(paths)
        for i in 0..<34 {
            let side = i.isMultiple(of: 2) ? -1 : 1
            let x = 500 + side * (545 + (i * 113 + city.number * 61) % 270)
            let tree = Self.sprite(city.warm ? "cottage\(i % 4 + 1)" : "pine", width: CGFloat(118 + i * 73 % 115))
            tree.position = CGPoint(x: x, y: (i * 171 + 19) % 1550)
            tree.zPosition = 0.5
            tree.alpha = i % 3 == 0 ? 0.8 : 0.52
            root.addChild(tree)
        }
    }

    private func addSnow() {
        for i in 0..<14 {
            let flake = circle(CGFloat(4 + i % 5), color: .white, weight: 1)
            flake.fillColor = .white
            flake.alpha = 0.55
            flake.zPosition = 8
            flake.position = CGPoint(x: i * 173 % 1495 - 225, y: 1530)
            let duration = Double(8 + i % 7)
            let fall = SKAction.moveBy(x: i.isMultiple(of: 2) ? -112 : 159, y: -1560, duration: duration)
            let reset = SKAction.move(to: flake.position, duration: 0)
            flake.run(.sequence([.wait(forDuration: Double(i) * 0.53), .repeatForever(.sequence([fall, reset]))]))
            root.addChild(flake)
        }
    }
}
