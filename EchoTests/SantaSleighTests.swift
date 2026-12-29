import XCTest
import SpriteKit
@testable import Echo

final class SantaSleighTests: XCTestCase {
    @MainActor
    func testSackStaysAtSeatAndRewindRestoresItsSize() {
        let hull = SKSpriteNode(imageNamed: "sleighEmpty")
        hull.size = CGSize(width: 107, height: 107)
        let cargo = SleighCargo(on: hull)
        let seat = cargo.sack.position
        for total in [4, 9, 15] {
            var lastHeight = CGFloat.infinity
            for count in 0...total {
                cargo.update(delivered: count, total: total, animated: false)
                XCTAssertLessThan(cargo.sack.yScale, lastHeight)
                XCTAssertEqual(cargo.sack.position, seat)
                XCTAssertEqual(cargo.sack.isHidden, count == total)
                lastHeight = cargo.sack.yScale
            }
            cargo.update(delivered: 1, total: total, animated: true)
            XCTAssertFalse(cargo.sack.isHidden)
            XCTAssertFalse(cargo.sack.hasActions())
            let previous = cargo.sack.yScale
            cargo.update(delivered: 2, total: total, animated: true)
            XCTAssertTrue(cargo.sack.hasActions())
            cargo.update(delivered: 1, total: total, animated: true)
            XCTAssertEqual(cargo.sack.yScale, previous)
            XCTAssertFalse(cargo.sack.hasActions())
            cargo.update(delivered: 0, total: total, animated: false)
            XCTAssertEqual(cargo.sack.yScale, 1)
        }
    }

    @MainActor
    func testNineDeerTwoReinsAndAllStrideFrames() {
        let team = SleighTeam()
        let sprites = team.root.children.compactMap { $0 as? SKSpriteNode }
        let deer = sprites.filter { $0.texture != nil }
        XCTAssertEqual(deer.count, 9)
        XCTAssertEqual(sprites.count - deer.count, 10)
        for i in 0..<8 {
            for id in [0, ReindeerFormation.leader] {
                let key = ReindeerFormation.sprite(id, frame: i)
                XCTAssertNotNil(UIImage(named: key), key)
            }
        }
        for key in ["sleighEmpty", "giftSack"] { XCTAssertNotNil(UIImage(named: key), key) }
        for step in 0..<24 {
            let phase = Double(step) * .pi / 12
            team.pose(phase: phase, motion: 1, pitch: 0.55, bend: sin(phase), reduced: false)
            for i in stride(from: 0, to: 8, by: 2) {
                XCTAssertGreaterThan(deer[i].position.y - deer[i+1].position.y, 28)
                XCTAssertGreaterThan(deer[i+2].position.x - deer[i].position.x, 32)
            }
        }
    }
}
