import GameKit
import UIKit

/// Local results work without GameKit. An empty allow-list deliberately
/// suppresses all score submissions until the new boards exist in sandbox.
@MainActor
final class WinterCenter {
    static let shared = WinterCenter()
    private let verified: Set<WinterBoard> = []
    private var authentication: UIViewController?
    private var started = false
    private weak var book: FlightBook?
    private var inFlight = Set<String>()

    var account: String? {
        #if DEBUG
        nil
        #else
        started && GKLocalPlayer.local.isAuthenticated ? GKLocalPlayer.local.gamePlayerID : nil
        #endif
    }

    func open(_ book: FlightBook) {
        self.book = book
        if GKLocalPlayer.local.isAuthenticated {
            started = true
            GKAccessPoint.shared.trigger(state: .dashboard) {}
            sync(book)
        } else if let authentication, let presenter, authentication.presentingViewController == nil {
            presenter.present(authentication, animated: true)
        } else if !started {
            started = true
            GKLocalPlayer.local.authenticateHandler = { [weak self] sheet, _ in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    self.authentication = sheet
                    if let sheet, let presenter = self.presenter, sheet.presentingViewController == nil {
                        presenter.present(sheet, animated: true)
                    } else if GKLocalPlayer.local.isAuthenticated, let current = self.book {
                        self.sync(current)
                    }
                }
            }
        } else if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }

    private var presenter: UIViewController? {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
        var top = scene?.keyWindow?.rootViewController
        while let screen = top?.presentedViewController { top = screen }
        return top
    }

    func sync(_ book: FlightBook) {
        guard let player = account else { return }
        for board in verified {
            let key = player + "/" + board.rawValue
            guard let score = book.pending(board, account: player), inFlight.insert(key).inserted else { continue }
            GKLeaderboard.submitScore(score, context: 0, player: GKLocalPlayer.local, leaderboardIDs: [board.rawValue]) { [weak self, weak book] error in
                let success = error == nil
                Task { @MainActor [weak self, weak book] in
                    guard let self, let book else { return }
                    self.inFlight.remove(key)
                    guard success, self.account == player else { return }
                    book.confirm(score, board: board, account: player)
                    if let newer = book.pending(board, account: player), newer > score { self.sync(book) }
                }
            }
        }
    }
}
