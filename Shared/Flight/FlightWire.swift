import Foundation

/// The two sides exchange a complete, revision-bound recipe with each frame.
/// Older versions reject the leading marker before decoding a command.
enum FlightWire {
    static let version: UInt8 = 3
    static let header = Data([0x53, version, UInt8(City.catalogRevision), UInt8(City.rulesVersion)])
    static let helloPeriod = 0.2
    static let stickTimeout = 0.6
    static let disconnectTimeout = 0.6

    static func payload(_ data: Data) -> Data? {
        guard data.count <= 128, data.starts(with: header) else { return nil }
        return Data(data.dropFirst(header.count))
    }
}

struct FlightInput: Equatable, Sendable {
    var run: UInt64
    var revision: UInt32
    var sequence: UInt64
    var command: RemoteCommand

    init(run: UInt64, revision: UInt32 = 0, sequence: UInt64, command: RemoteCommand) {
        self.run = run
        self.revision = revision
        self.sequence = sequence
        self.command = command
    }

    var data: Data {
        var writer = ByteWriter(.stick)
        writer.u64(run)
        writer.u32(revision)
        writer.u64(sequence)
        return FlightWire.header + writer.data + command.data
    }

    init?(data: Data) {
        guard let payload = FlightWire.payload(data) else { return nil }
        var reader = ByteReader(payload)
        guard (try? reader.kind()) == .stick,
              let run = try? reader.u64(), let revision = try? reader.u32(),
              let sequence = try? reader.u64(), sequence > 0,
              let command = RemoteCommand(data: Data(payload.dropFirst(21))),
              command != .dash, payload.count == 21 + command.data.count else { return nil }
        self.init(run: run, revision: revision, sequence: sequence, command: command)
    }
}

/// Renderer snapshot for both the miniatures and the full remote map. No
/// decorative data travels over Bluetooth. Coordinates use 1/8 world units.
struct WristFrame: Equatable, Sendable {
    enum Phase: UInt8, Sendable {
        case ready, flying, paused, crashed, won
        var acceptsInput: Bool { self == .ready || self == .flying }
    }

    struct Plane: Sendable, Equatable {
        var position: Vec2
        var flags: UInt8
        var helicopter: Bool { flags & 1 != 0 }
        var warning: Bool { flags & 2 != 0 }
        var jet: Bool { flags & 4 != 0 }
        var facingLeft: Bool { flags & 8 != 0 }
        var seaplane: Bool { flags & 16 != 0 }
    }

    var run: UInt64
    var revision: UInt32
    var sequence: UInt64
    var cityNumber: Int
    var cityID: String { City.all[cityNumber - 1].id }
    var tick: Int
    var visitIndex: Int
    var mode: UInt8
    var phase: Phase
    var player: Vec2
    var delivered: UInt64
    var canRewind: Bool
    var rewinds: UInt32
    var boostTicks: UInt16
    var boosted: Bool { boostTicks > 0 }
    var shielded: Bool
    var treats: TreatPouch
    var dangerous: UInt8
    var star: Vec2?
    var echoes: [Vec2]
    var planes: [Plane]
    var echoSecond: Int? {
        let city = City.all[cityNumber - 1]
        let limit = run == 0 ? min(2, city.echoLimit) : city.echoLimit
        guard echoes.count < limit else { return nil }
        let remaining = max(0, (echoes.count + 1) * city.echoTicks - tick)
        let percent = mode & 2 != 0 ? City.nightSpeedPercent(at: visitIndex) : 100
        return Int(ceil(Double(remaining) * 100 / Double(60 * percent)))
    }

    func isLit(_ id: Int) -> Bool { (0..<64).contains(id) && delivered & (1 << id) != 0 }

    init(world: FlightWorld, paused: Bool, run: UInt64 = 0, revision: UInt32 = 0, sequence: UInt64 = 0,
         visitIndex: Int = 0, endless: Bool = false, replay: Bool = false) {
        self.run = run
        self.revision = revision
        self.sequence = sequence
        self.visitIndex = visitIndex
        self.mode = (world.relaxed ? 1 : 0) | (endless ? 2 : 0) | (replay ? 4 : 0)
        tick = world.tickIndex
        cityNumber = world.city.number
        switch world.phase {
        case .playing: phase = paused ? .paused : world.hasStarted ? .flying : .ready
        case .crashed: phase = .crashed
        case .won: phase = .won
        }
        player = world.player
        delivered = world.delivered.reduce(UInt64.zero) { $0 | (1 << $1) }
        canRewind = !endless && world.canRewind
        rewinds = UInt32(clamping: world.rewinds)
        boostTicks = UInt16(clamping: Int((world.boostRemaining * 60).rounded()))
        shielded = world.protected
        treats = world.treats
        dangerous = world.dangerousEchoes.reduce(UInt8.zero) { $0 | (1 << $1) }
        star = world.star
        echoes = world.echoes
        planes = world.aircraft.map { aircraft in
            var flags: UInt8 = 0
            if case .helicopter = aircraft.kind { flags |= 1 }
            if aircraft.warning { flags |= 2 }
            if case .jet = aircraft.kind { flags |= 4 }
            if aircraft.velocity.x < 0 { flags |= 8 }
            if case .seaplane = aircraft.kind { flags |= 16 }
            return Plane(position: aircraft.position, flags: flags)
        }
    }

    var data: Data {
        var writer = ByteWriter(.frame)
        writer.u64(run)
        writer.u32(revision)
        writer.u64(sequence)
        writer.u32(UInt32(clamping: tick))
        writer.u32(UInt32(clamping: visitIndex))
        writer.u8(mode)
        for byte in cityID.utf8 { writer.u8(byte) }
        writer.u8(phase.rawValue)
        writer.point(player)
        writer.u64(delivered)
        writer.u32(rewinds)
        writer.u16(boostTicks)
        let flags: UInt8 = (canRewind ? 1 : 0) | (shielded ? 2 : 0) | (star != nil ? 4 : 0)
        writer.u8(flags | (treats.milk.rawValue << 3) | (treats.gingerbread.rawValue << 5))
        writer.u8(dangerous)
        if let star { writer.point(star) }
        writer.count(echoes.count)
        for p in echoes { writer.point(p) }
        writer.count(planes.count)
        for p in planes {
            writer.point(p.position)
            writer.u8(p.flags)
        }
        return FlightWire.header + writer.data
    }

    init?(data: Data) {
        guard let payload = FlightWire.payload(data) else { return nil }
        var reader = ByteReader(payload)
        do {
            guard try reader.kind() == .frame else { return nil }
            run = try reader.u64()
            revision = try reader.u32()
            sequence = try reader.u64()
            guard let tick = Int(exactly: try reader.u32()),
                  let visitIndex = Int(exactly: try reader.u32()) else { return nil }
            self.tick = tick
            self.visitIndex = visitIndex
            mode = try reader.u8()
            let key = String(decoding: try (0..<3).map { _ in try reader.u8() }, as: UTF8.self)
            guard run != 0, sequence != 0, mode < 8,
                  let city = City.all.first(where: { $0.id == key }),
                  let phase = Phase(rawValue: try reader.u8()) else { return nil }
            cityNumber = city.number
            self.phase = phase
            player = try reader.point()
            delivered = try reader.u64()
            guard City.bounds.contains(player), delivered >> city.houses.count == 0 else { return nil }
            rewinds = try reader.u32()
            boostTicks = try reader.u16()
            let flags = try reader.u8()
            guard flags < 128, boostTicks <= 180,
                  let milk = TreatPouch.Status(rawValue: (flags >> 3) & 3),
                  let gingerbread = TreatPouch.Status(rawValue: (flags >> 5) & 3) else { return nil }
            treats = TreatPouch(milk: milk, gingerbread: gingerbread)
            canRewind = flags & 1 != 0
            shielded = flags & 2 != 0
            dangerous = try reader.u8()
            star = flags & 4 == 0 ? nil : try reader.point()
            let echoCount = Int(try reader.u8())
            guard echoCount <= city.echoLimit, dangerous >> echoCount == 0 else { return nil }
            echoes = try (0..<echoCount).map { _ in try reader.point() }
            let planeCount = Int(try reader.u8())
            guard planeCount <= city.airways.count else { return nil }
            planes = try (0..<planeCount).map { _ in
                Plane(position: try reader.point(), flags: try reader.u8())
            }
            guard self.data.count == data.count else { return nil }
        } catch { return nil }
    }
}

/// Frame sequence is global to a phone process. Keep retired attempt IDs
/// across timeouts, so a late reply cannot bring the previous run back.
struct WatchFrameReceiver {
    private(set) var latest: WristFrame?
    private var previous: WristFrame?
    private var retired = [UInt64]()
    private var receivedAt: TimeInterval = -.infinity

    @discardableResult
    mutating func receive(_ frame: WristFrame, now: TimeInterval) -> Bool {
        guard !retired.contains(frame.run) else { return false }
        if let old = previous {
            if frame.run == old.run {
                guard frame.revision >= old.revision, frame.sequence > old.sequence,
                      frame.revision > old.revision || frame.tick >= old.tick,
                      frame.cityNumber == old.cityNumber else { return false }
            } else {
                guard frame.sequence > old.sequence || expired(now: now) else { return false }
                retired.append(old.run)
                if retired.count > 64 { retired.removeFirst() }
            }
        }
        latest = frame
        previous = frame
        receivedAt = now
        return true
    }

    func expired(now: TimeInterval) -> Bool { now - receivedAt >= FlightWire.disconnectTimeout }

    mutating func expire(now: TimeInterval) {
        if expired(now: now) { latest = nil }
    }
}

/// Reserve one command slot for stop/rewind/pause. Frames can use all three.
struct FlightWindow {
    private var pending = [UInt64: TimeInterval]()
    let limit: Int
    let prioritySlot: Bool
    var count: Int { pending.count }

    mutating func reserve(_ sequence: UInt64, now: TimeInterval, urgent: Bool = false) -> Bool {
        pending = pending.filter { now - $0.value < RemoteOutbox.replyTimeout }
        let capacity = prioritySlot && !urgent ? max(1, limit - 1) : limit
        guard pending.count < capacity else { return false }
        pending[sequence] = now
        return true
    }

    mutating func finish(_ sequence: UInt64) { pending.removeValue(forKey: sequence) }
    init(limit: Int = 3, prioritySlot: Bool = false) {
        self.limit = max(1, limit)
        self.prioritySlot = prioritySlot
    }
}
