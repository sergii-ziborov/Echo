import CoreGraphics
import Foundation

/// Offline, north-rotated city plans in the same coordinates as the flight
/// recorder. The atlas is generated from OSM by scripts/art/maps/compose.py.
struct TownGeography: Decodable {
    struct Point: Decodable {
        let value: Vec2
        init(from decoder: Decoder) throws {
            var coordinates = try decoder.unkeyedContainer()
            value = try Vec2(x: coordinates.decode(Double.self), y: coordinates.decode(Double.self))
        }
    }

    struct Line: Decodable {
        let width: Double
        let points: [Point]
    }

    let rings: [[Point]]
    let streets: [Line]
    let bridges: [Line]
    let boats: [[Point]]
    let crossing: [Point]

    private static let atlas: [String: TownGeography] = {
        guard let url = Bundle.main.url(forResource: "TownGeography", withExtension: "json") else {
            preconditionFailure("Missing city atlas")
        }
        do {
            return try JSONDecoder().decode([String: TownGeography].self, from: Data(contentsOf: url))
        } catch {
            preconditionFailure("Invalid city atlas \(error)")
        }
    }()

    static func district(_ id: String) -> TownGeography {
        guard let result = atlas[id] else { preconditionFailure("Missing district \(id)") }
        return result
    }
}

/// The same boundaries are used by the painter, traffic and scenery. Holes in
/// the water polygons are real islands. A single hit test at the centre of a
/// building is insufficient, especially on the narrow quays.
struct TownShore {
    let water: CGPath
    private let segments: [(a: Vec2, b: Vec2, bounds: CGRect)]

    init(_ district: TownGeography) {
        let path = CGMutablePath()
        var edges = [(Vec2, Vec2, CGRect)]()
        for ring in district.rings {
            guard var previous = ring.last?.value else { continue }
            path.move(to: previous.cg)
            for point in ring {
                let p = point.value
                path.addLine(to: p.cg)
                let bounds = CGRect(x: min(p.x, previous.x), y: min(p.y, previous.y),
                                    width: abs(p.x - previous.x), height: abs(p.y - previous.y))
                edges.append((previous, p, bounds))
                previous = p
            }
            path.closeSubpath()
        }
        water = path
        segments = edges
    }

    func dry(_ point: Vec2, radius: Double) -> Bool {
        if segments.isEmpty { return true }
        guard !water.contains(point.cg, using: .evenOdd) else { return false }
        for edge in segments where edge.bounds.insetBy(dx: -radius, dy: -radius).contains(point.cg) {
            if point.distance(toSegmentFrom: edge.a, to: edge.b) < radius { return false }
        }
        return true
    }
}
