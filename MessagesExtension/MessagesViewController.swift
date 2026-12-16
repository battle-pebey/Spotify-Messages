import UIKit
import Messages

/// The main controller. It switches between the browser, Spotify and the games,
/// and is the only part that talks to the Messages conversation.
final class MessagesViewController: MSMessagesAppViewController, PanelHost {

    private let background = UIColor(red: 0.07, green: 0.07, blue: 0.07, alpha: 1)

    private lazy var browser: WebPanelViewController = {
        let panel = WebPanelViewController(mode: .browser)
        panel.host = self
        return panel
    }()

    private lazy var spotify: WebPanelViewController = {
        let panel = WebPanelViewController(mode: .spotify)
        panel.host = self
        return panel
    }()

    private lazy var gamesMenu: GamesMenuViewController = {
        let menu = GamesMenuViewController()
        menu.host = self
        return menu
    }()

    private lazy var gamesNav: UINavigationController = {
        let nav = UINavigationController(rootViewController: gamesMenu)
        nav.overrideUserInterfaceStyle = .dark
        return nav
    }()

    private var current: UIViewController?

    // MARK: Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = background
        show(browser)
    }

    override func willBecomeActive(with conversation: MSConversation) {
        super.willBecomeActive(with: conversation)
        requestPresentationStyle(.expanded)
        if let message = conversation.selectedMessage {
            openGame(from: message)
        }
    }

    // Someone tapped a game bubble while the app was already open.
    override func didSelect(_ message: MSMessage, conversation: MSConversation) {
        super.didSelect(message, conversation: conversation)
        requestPresentationStyle(.expanded)
        openGame(from: message)
    }

    // MARK: Switching screens

    private func show(_ controller: UIViewController) {
        guard controller !== current else { return }

        if let old = current {
            old.willMove(toParent: nil)
            old.view.removeFromSuperview()
            old.removeFromParent()
        }

        addChild(controller)
        controller.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(controller.view)
        NSLayoutConstraint.activate([
            controller.view.topAnchor.constraint(equalTo: view.topAnchor),
            controller.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            controller.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            controller.view.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
        controller.didMove(toParent: self)
        current = controller
    }

    private func openGame(from message: MSMessage) {
        guard let url = message.url, let state = GameState(url: url) else { return }
        loadViewIfNeeded()
        let board = makeGameViewController(state: state,
                                           localID: localParticipantID ?? "",
                                           session: message.session,
                                           host: self)
        gamesNav.setViewControllers([gamesMenu, board], animated: false)
        show(gamesNav)
    }

    // MARK: PanelHost

    var localParticipantID: String? {
        return activeConversation?.localParticipantIdentifier.uuidString
    }

    func openSpotify() { show(spotify) }
    func openGames() { show(gamesNav) }
    func closeToBrowser() { show(browser) }

    func startGame(_ kind: GameKind) {
        guard let id = localParticipantID else {
            showAlert("Open this from inside a conversation to start a game.")
            return
        }
        let state = GameState.new(kind: kind, creator: id)
        let board = makeGameViewController(state: state, localID: id, session: nil, host: self)
        gamesNav.setViewControllers([gamesMenu, board], animated: true)
        show(gamesNav)
    }

    func insertText(_ text: String) {
        guard let conversation = activeConversation else {
            showAlert("Open this from inside a conversation to send things to the chat.")
            return
        }
        conversation.insertText(text) { [weak self] error in
            DispatchQueue.main.async {
                if let error = error {
                    self?.showAlert("Couldn't add it to the message: \(error.localizedDescription)")
                } else {
                    // Shrink the drawer so what you're sending is visible in the message box.
                    self?.requestPresentationStyle(.compact)
                }
            }
        }
    }

    /// Sends a game move straight to the chat. If Messages won't allow that, it's put in the message box instead.
    func send(_ message: MSMessage) {
        guard let conversation = activeConversation else {
            showAlert("Open this from inside a conversation to send your move.")
            return
        }
        conversation.send(message) { [weak self] error in
            DispatchQueue.main.async {
                guard let self = self else { return }
                if error == nil {
                    self.requestPresentationStyle(.compact)
                    return
                }
                // Fall back to adding it to the message box so the move isn't lost.
                conversation.insert(message) { insertError in
                    DispatchQueue.main.async {
                        if let insertError = insertError {
                            self.showAlert("Couldn't send your move: \(insertError.localizedDescription)")
                        } else {
                            self.requestPresentationStyle(.compact)
                        }
                    }
                }
            }
        }
    }

    func openExternalApp(_ url: URL, fallback: @escaping () -> Void) {
        guard let context = extensionContext else {
            fallback()
            return
        }
        context.open(url) { success in
            if !success { DispatchQueue.main.async { fallback() } }
        }
    }

    func showAlert(_ text: String) {
        let alert = UIAlertController(title: nil, message: text, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        // If a sheet (like Bookmarks) is open, show the alert on top of it.
        var presenter: UIViewController = self
        while let next = presenter.presentedViewController { presenter = next }
        presenter.present(alert, animated: true)
    }
}
