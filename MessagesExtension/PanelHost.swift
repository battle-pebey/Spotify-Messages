import UIKit
import Messages

/// What every screen (browser, Spotify, games) can ask the main controller to do.
protocol PanelHost: AnyObject {
    /// This person's ID in the current conversation, if there is one.
    var localParticipantID: String? { get }

    /// Put text (usually a link) in the message box.
    func insertText(_ text: String)
    /// Put a game move in the message box.
    func send(_ message: MSMessage)

    func openSpotify()
    func openGames()
    func closeToBrowser()
    func startGame(_ kind: GameKind)

    /// Try to open another app. Calls `fallback` if that isn't possible.
    func openExternalApp(_ url: URL, fallback: @escaping () -> Void)
    func showAlert(_ text: String)
}

/// A parsed open.spotify.com link (track, album, playlist, artist, episode or show).
struct SpotifyLink {
    let kind: String
    let id: String

    private static let kinds: Set<String> = ["track", "album", "playlist", "artist", "episode", "show"]

    init?(url: URL?) {
        guard let url = url,
              let host = url.host?.lowercased(),
              host == "open.spotify.com" else { return nil }

        // Handles /track/ID, /intl-de/track/ID and /embed/track/ID
        let parts = url.pathComponents.filter { $0 != "/" && $0 != "embed" && !$0.hasPrefix("intl-") }
        guard parts.count >= 2,
              SpotifyLink.kinds.contains(parts[0]),
              parts[1].allSatisfy({ $0.isLetter || $0.isNumber }) else { return nil }

        kind = parts[0]
        id = parts[1]
    }

    /// Clean shareable link. iMessage turns this into a rich Spotify preview.
    var webURL: URL { URL(string: "https://open.spotify.com/\(kind)/\(id)")! }
    /// Deep link that opens the Spotify app (if installed).
    var appURL: URL { URL(string: "spotify:\(kind):\(id)")! }
    /// Compact player page that works well inside a small window.
    var embedURL: URL { URL(string: "https://open.spotify.com/embed/\(kind)/\(id)")! }
}
