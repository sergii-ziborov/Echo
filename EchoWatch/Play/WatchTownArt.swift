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
        for tower in city.landmarks {
            let p = Self.point(tower.position)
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
        let adobe = city.warm && (city.number == 30 || house.id.isMultiple(of: 2))
        let node = Self.sprite(adobe ? "adobe" : "cottage\(variant)", width: city.houses.count <= 7 ? 220 : 175)
        node.position = CGPoint(x: p.x, y: p.y - node.size.height * 0.14)
        node.zPosition = 2
        root.addChild(node)

        let marker = SKNode()
        marker.position = p
        marker.zPosition = 4
        marker.addChild(Self.sprite("parcel", width: 102))
        root.addChild(marker)

        let light = SKNode()
        light.position = node.position
        light.addChild(Self.sprite(adobe ? "sunlit" : "lit\(variant)", width: node.size.width))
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
        // The 30 plates use the phone's map coordinates, without its player
        // or interactable buildings. The wrist projection is still 1000 × 1500.
        let texture = SKTexture(imageNamed: "town-" + city.id + ".jpg")
        for edge in [-1, 0, 1] {
            let plate = SKSpriteNode(texture: texture)
            plate.size = CGSize(width: 1560, height: 2460)
            plate.position = CGPoint(x: 500 + 1560 * edge, y: 750)
            if edge != 0 { plate.xScale = -1; plate.alpha = 0.57 }
            root.addChild(plate)
        }
        for i in 0..<34 {
            let side = i.isMultiple(of: 2) ? -1 : 1
            let x = 500 + side * (696 + (i * 113 + city.number * 61) % 330)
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
