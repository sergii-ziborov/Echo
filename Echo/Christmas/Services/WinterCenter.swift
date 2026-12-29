import GameKit
import Observation
import UIKit

/// Leaderboards are opt-in. Restoring an existing connection never presents a
/// sign-in sheet over a flight, the story, or a first launch.
@MainActor @Observable
final class WinterCenter {
    static let shared = WinterCenter()
    private static let preference = "santa.gameCenter.enabled"
    private static let boards: [WinterBoard] = [.journey, .endless]

    enum Connection { case off, connecting, signIn, unavailable, connected }
    private(set) var connection: Connection = .off
    private(set) var waiting = Set<WinterBoard>()
    var enabled: Bool { connection != .off }

    @ObservationIgnored private weak var book: FlightBook?
    @ObservationIgnored private var authentication: UIViewController?
    @ObservationIgnored private var requestedSignIn = false
    @ObservationIgnored private var session = UUID()
    @ObservationIgnored private var authenticatedID: String?
    @ObservationIgnored private var inFlight = Set<String>()

    private var playerID: String? {
        guard let id = authenticatedID, GKLocalPlayer.local.isAuthenticated,
              GKLocalPlayer.local.gamePlayerID == id else { return nil }
        return id
    }

    var account: String? {
        #if DEBUG
        nil // Capture sessions, test fixtures and autopilot never submit scores.
        #else
        playerID
        #endif
    }

    func restore(_ book: FlightBook) {
        #if !DEBUG
        guard !enabled, UserDefaults.standard.bool(forKey: Self.preference) else { return }
        connect(book, interactive: false)
        #endif
    }

    func setEnabled(_ value: Bool, book: FlightBook) {
        guard value != enabled else { return }
        #if !DEBUG
        UserDefaults.standard.set(value, forKey: Self.preference)
        #endif
        if value {
            connect(book, interactive: true)
        } else {
            session = UUID()
            requestedSignIn = false
            authentication = nil
            authenticatedID = nil
            self.book = nil
            waiting.removeAll()
            connection = .off
            GKLocalPlayer.local.authenticateHandler = nil
        }
    }

    func signIn(_ book: FlightBook) {
        guard enabled else { return }
        if let authentication {
            present(authentication)
        } else {
            connect(book, interactive: true)
        }
    }

    func leaveRecords() { requestedSignIn = false }

    private func connect(_ book: FlightBook, interactive: Bool) {
        self.book = book
        requestedSignIn = interactive
        connection = .connecting
        let token = UUID()
        session = token
        GKLocalPlayer.local.authenticateHandler = { [weak self] sheet, _ in
            Task { @MainActor [weak self] in
                guard let self, self.session == token, let current = self.book else { return }
                let player = GKLocalPlayer.local
                let id = player.isAuthenticated ? player.gamePlayerID : nil
                if self.authenticatedID != id { self.waiting.removeAll() }
                self.authenticatedID = id
                self.authentication = sheet
                if let sheet {
                    self.connection = .signIn
                    if self.requestedSignIn { self.present(sheet) }
                } else if id != nil {
                    self.connection = .connected
                    self.sync(current)
                } else {
                    self.connection = .unavailable
                }
                self.requestedSignIn = false
            }
        }
    }

    private func present(_ sheet: UIViewController) {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
        var top = scene?.keyWindow?.rootViewController
        while let screen = top?.presentedViewController { top = screen }
        guard let top, !top.isBeingDismissed, sheet.presentingViewController == nil else { return }
        top.present(sheet, animated: true)
    }

    func open(_ board: WinterBoard, book: FlightBook) {
        guard enabled, Self.boards.contains(board) else { return }
        guard playerID != nil else { signIn(book); return }
        sync(book)
        GKAccessPoint.shared.trigger(leaderboardID: board.rawValue, playerScope: .global, timeScope: .allTime) {}
    }

    func sync(_ book: FlightBook) {
        guard self.book === book else { return }
        guard let player = account else { return }
        for board in Self.boards {
            let key = player + "/" + board.rawValue
            guard let score = book.pending(board, account: player), inFlight.insert(key).inserted else { continue }
            GKLeaderboard.submitScore(score, context: 0, player: GKLocalPlayer.local, leaderboardIDs: [board.rawValue]) { [weak self, weak book] error in
                let success = error == nil
                Task { @MainActor [weak self, weak book] in
                    guard let self else { return }
                    self.inFlight.remove(key)
                    guard let book, self.book === book, self.account == player else { return }
                    guard success else {
                        self.waiting.insert(board)
                        return // The saved account retains its high score for the next sync.
                    }
                    self.waiting.remove(board)
                    book.confirm(score, board: board, account: player)
                    if let newer = book.pending(board, account: player), newer > score { self.sync(book) }
                }
            }
        }
    }
}
