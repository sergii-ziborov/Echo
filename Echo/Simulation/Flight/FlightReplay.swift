#if DEBUG
import Foundation

/// A replay is a sequence of changes to the steering input. The clock counts
/// fixed physics steps even across rewinds, independently of render timing.
/// Hold a target for N ticks, release it for N ticks, or request a rewind.
struct FlightReplay: Equatable, Sendable {
    struct Command: Equatable, Sendable {
        let target: Vec2?
        var ticks: Int
        var isRewind: Bool { ticks == 0 }
    }

    let city: City
    let relaxed: Bool
    let endless: Bool
    private(set) var commands: [Command] = []
    private(set) var isComplete = true
    /// Bound even pathological continuous-touch input on the watch.
    private static let maxCommands = 36_000

    mutating func record(target: Vec2?) {
        guard isComplete else { return }
        if let previous = commands.last, !previous.isRewind, previous.target == target {
            commands[commands.count - 1].ticks += 1
        } else {
            append(Command(target: target, ticks: 1))
        }
    }

    mutating func recordRewind() {
        append(Command(target: nil, ticks: 0))
    }

    private mutating func append(_ command: Command) {
        guard commands.count < Self.maxCommands else {
            isComplete = false
            return
        }
        commands.append(command)
    }

    /// Reconstruct only simulation state. No game saves, sounds or presentation
    /// callbacks are involved, including when a command replays the final gift.
    func playback() -> FlightWorld? {
        guard isComplete else { return nil }
        let world = FlightWorld(city: city, relaxed: relaxed, endless: endless)
        for command in commands {
            if command.isRewind {
                guard world.rewind() else { return nil }
            } else {
                for _ in 0..<command.ticks {
                    guard world.phase == .playing else { return nil }
                    world.step(dt: FlightWorld.tickDuration, target: command.target)
                }
            }
        }
        return world
    }
}
#endif
