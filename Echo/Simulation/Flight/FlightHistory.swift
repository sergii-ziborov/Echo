import Foundation

struct TreatPouch: Equatable, Sendable {
    enum Status: UInt8, Sendable { case available, held, spent }
    var milk: Status = .available
    var gingerbread: Status = .available

    subscript(kind: FlightTreat) -> Status {
        get { kind == .milk ? milk : gingerbread }
        set {
            if kind == .milk { milk = newValue } else { gingerbread = newValue }
        }
    }
}

/// A rewind snapshot does not copy the trajectory, commands or charge budget.
struct FlightSnapshot {
    var tick = 0
    var player: Vec2
    var harness: FlightHarness
    var silverHarness: FlightHarness
    var flyby: FlightFlyby?
    var lastAim: [Int: Double] = [:]
    var velocity: Vec2 = .zero
    var reachedAim = true
    var distance = 0.0
    var delivered: Set<Int> = []
    var deliveryTicks: [Int] = []
    var dangerous: Set<Int> = []
    var eaveHits: [Int: Int] = [:]
    var touching: Set<Int> = []
    var tumbleTick: Int?
    var pickupTick: Int?
    var treats = TreatPouch()
    var protectedUntil = 0
    var shieldedCrossings: Set<Int> = []
}

/// The input log and album line live separately. The physics timeline has a
/// constant working set even if the player is stationary for a very long time.
struct FlightHistory {
    private var snapshots: [FlightSnapshot?]
    private var positions: [Vec2]
    private var silverSeats: [Vec2]
    private let ready: FlightSnapshot

    init(start: FlightSnapshot, delay: Int, copies: Int) {
        ready = start
        snapshots = Array(repeating: nil, count: 362)
        positions = Array(repeating: start.player, count: copies * delay + snapshots.count + 2)
        silverSeats = Array(repeating: start.player + start.silverHarness.seatOffset, count: positions.count)
        save(start)
    }

    mutating func save(_ sample: FlightSnapshot) {
        snapshots[sample.tick % snapshots.count] = sample
        let slot = sample.tick % positions.count
        positions[slot] = sample.player
        silverSeats[slot] = sample.player + sample.silverHarness.seatOffset
    }

    func position(at tick: Int, santa: Bool = false) -> Vec2 {
        let slot = tick % positions.count
        return santa ? silverSeats[slot] : positions[slot]
    }

    mutating func rewind(to target: Int) -> FlightSnapshot {
        // Terminal states are never saved. A slot whose tick disagrees belongs
        // to an older rotation or to the future of an abandoned path.
        var result = ready
        for tick in stride(from: target, through: max(1, target - 180), by: -1) {
            if let sample = snapshots[tick % snapshots.count], sample.tick == tick {
                result = sample
                break
            }
        }
        for i in snapshots.indices where (snapshots[i]?.tick ?? 0) > result.tick { snapshots[i] = nil }
        save(result)
        return result
    }
}
