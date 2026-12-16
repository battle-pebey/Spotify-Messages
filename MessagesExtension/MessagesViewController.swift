import UIKit
import Messages
import WebKit

// MARK: - Spotify link helper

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

// MARK: - View controller

final class MessagesViewController: MSMessagesAppViewController, WKNavigationDelegate, WKUIDelegate {

    private let homeURL = URL(string: "https://open.spotify.com")!
    private let spotifyGreen = UIColor(red: 0.12, green: 0.84, blue: 0.38, alpha: 1)
    private let spotifyBlack = UIColor(red: 0.07, green: 0.07, blue: 0.07, alpha: 1)

    private var webView: WKWebView!
    private let toolbar = UIToolbar()
    private let progressView = UIProgressView(progressViewStyle: .bar)

    private var backItem: UIBarButtonItem!
    private var playHereItem: UIBarButtonItem!
    private var sendItem: UIBarButtonItem!

    private var observations: [NSKeyValueObservation] = []
    private var lastFitWidth = 0

    // MARK: Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = spotifyBlack

        setUpWebView()
        setUpToolbar()
        setUpLayout()
        setUpObservers()

        webView.load(URLRequest(url: homeURL))
        updateToolbar()
    }

    // Re-fit the page whenever the drawer size changes (rotation, iPad, expanded or compact).
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let width = Int(view.bounds.width)
        guard width > 0, width != lastFitWidth else { return }
        lastFitWidth = width
        applyFit(width: width)
    }

    private func applyFit(width: Int) {
        webView.evaluateJavaScript("window.__fitToScreen && window.__fitToScreen(\(width));", completionHandler: nil)
    }

    /// Spotify's web player is a desktop layout. Phones get it scaled down to fit the width;
    /// anything 900pt or wider (iPad) uses it at full size. Also hides the web footer links.
    private static func fitScript(width: Int) -> String {
        return """
        (function () {
          var currentWidth = \(width);
          function fit(w) {
            currentWidth = w;
            var layout = w >= 900 ? w : 800;
            var scale = w / layout;
            var content = 'width=' + layout + ', initial-scale=' + scale +
              ', minimum-scale=' + (scale * 0.8) + ', maximum-scale=3, user-scalable=yes';
            var metas = document.querySelectorAll('meta[name=viewport]');
            if (metas.length === 0) {
              var m = document.createElement('meta');
              m.name = 'viewport';
              (document.head || document.documentElement).appendChild(m);
              metas = [m];
            }
            for (var i = 0; i < metas.length; i++) { metas[i].setAttribute('content', content); }
          }
          window.__fitToScreen = fit;
          fit(currentWidth);
          document.addEventListener('DOMContentLoaded', function () { fit(currentWidth); });
          window.addEventListener('load', function () { fit(currentWidth); });
          var style = document.createElement('style');
          style.textContent = 'footer { display: none !important; }';
          (document.head || document.documentElement).appendChild(style);
        })();
        """
    }

    // Open full screen so the player has room.
    override func willBecomeActive(with conversation: MSConversation) {
        super.willBecomeActive(with: conversation)
        requestPresentationStyle(.expanded)
    }

    // MARK: Setup

    private func setUpWebView() {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.allowsAirPlayForMediaPlayback = true
        config.allowsPictureInPictureMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        // Default data store is persistent, so people stay logged in to Spotify.
        config.websiteDataStore = WKWebsiteDataStore.default()
        // The web player only works in desktop mode, so scale that layout to fit the screen.
        config.defaultWebpagePreferences.preferredContentMode = .desktop
        let fitScript = WKUserScript(source: MessagesViewController.fitScript(width: Int(UIScreen.main.bounds.width)),
                                     injectionTime: .atDocumentStart,
                                     forMainFrameOnly: true)
        config.userContentController.addUserScript(fitScript)

        webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        webView.isOpaque = false
        webView.backgroundColor = spotifyBlack
        webView.scrollView.backgroundColor = spotifyBlack
        // Desktop user agent so Spotify serves the web player instead of an "open the app" wall.
        webView.customUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15"
    }

    private func setUpToolbar() {
        func makeItem(_ symbol: String, _ label: String, _ action: Selector) -> UIBarButtonItem {
            let button = UIBarButtonItem(image: UIImage(systemName: symbol),
                                         style: .plain, target: self, action: action)
            button.accessibilityLabel = label
            return button
        }

        backItem = makeItem("chevron.left", "Back", #selector(goBack))
        let homeItem = makeItem("house.fill", "Home", #selector(goHome))
        let searchItem = makeItem("magnifyingglass", "Search", #selector(goSearch))
        let libraryItem = makeItem("books.vertical.fill", "Your Library", #selector(goLibrary))
        playHereItem = makeItem("play.circle", "Play here in Messages", #selector(playHere))
        let appItem = makeItem("arrow.up.right.square", "Open in Spotify app", #selector(openInSpotifyApp))
        sendItem = makeItem("paperplane.fill", "Send to chat", #selector(sendToChat))

        func flex() -> UIBarButtonItem {
            UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
        }
        toolbar.setItems([backItem, flex(), homeItem, flex(), searchItem, flex(), libraryItem, flex(),
                          playHereItem, flex(), appItem, flex(), sendItem], animated: false)
        toolbar.tintColor = spotifyGreen
        toolbar.barTintColor = spotifyBlack
        toolbar.isTranslucent = false
        toolbar.overrideUserInterfaceStyle = .dark
    }

    private func setUpLayout() {
        progressView.progressTintColor = spotifyGreen
        progressView.trackTintColor = .clear
        progressView.isHidden = true

        [webView, toolbar, progressView].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview($0)
        }

        let guide = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: guide.topAnchor),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: toolbar.topAnchor),

            toolbar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            toolbar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            toolbar.bottomAnchor.constraint(equalTo: guide.bottomAnchor),

            progressView.topAnchor.constraint(equalTo: guide.topAnchor),
            progressView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            progressView.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
    }

    private func setUpObservers() {
        observations = [
            webView.observe(\.estimatedProgress, options: [.new]) { [weak self] webView, _ in
                guard let self = self else { return }
                self.progressView.setProgress(Float(webView.estimatedProgress), animated: true)
            },
            webView.observe(\.isLoading, options: [.new]) { [weak self] webView, _ in
                guard let self = self else { return }
                self.progressView.isHidden = !webView.isLoading
                if !webView.isLoading { self.progressView.setProgress(0, animated: false) }
            },
            webView.observe(\.url, options: [.new]) { [weak self] _, _ in
                self?.updateToolbar()
            },
            webView.observe(\.canGoBack, options: [.new]) { [weak self] _, _ in
                self?.updateToolbar()
            },
            webView.observe(\.canGoForward, options: [.new]) { [weak self] _, _ in
                self?.updateToolbar()
            }
        ]
    }

    private func updateToolbar() {
        backItem.isEnabled = webView.canGoBack

        let link = SpotifyLink(url: webView.url)
        let onEmbed = webView.url?.path.hasPrefix("/embed") ?? false
        // "Play here" only makes sense on a track/album/playlist page that isn't already the compact player.
        playHereItem.isEnabled = link != nil && !onEmbed
        // "Send" needs something to send.
        sendItem.isEnabled = link != nil
    }

    // MARK: Actions

    @objc private func goBack() { webView.goBack() }
    @objc private func goSearch() { webView.load(URLRequest(url: URL(string: "https://open.spotify.com/search")!)) }
    @objc private func goLibrary() { webView.load(URLRequest(url: URL(string: "https://open.spotify.com/collection/playlists")!)) }
    @objc private func goHome() { webView.load(URLRequest(url: homeURL)) }

    /// Switch to Spotify's compact player for the song/album/playlist being viewed.
    @objc private func playHere() {
        guard let link = SpotifyLink(url: webView.url) else { return }
        webView.load(URLRequest(url: link.embedURL))
    }

    /// Open the current item in the Spotify app. If the app isn't installed, keep listening on the web.
    @objc private func openInSpotifyApp() {
        let link = SpotifyLink(url: webView.url)
        let target = link?.appURL ?? URL(string: "spotify://")!
        openSpotifyApp(target, webFallback: link?.webURL)
    }

    /// Put a clean Spotify link in the message box. iMessage shows it as a rich preview,
    /// and friends with the Spotify app open it right there.
    @objc private func sendToChat() {
        guard let conversation = activeConversation else {
            showMessage("Open Spotify from inside a conversation to send songs.")
            return
        }
        guard let link = SpotifyLink(url: webView.url) else {
            showMessage("Open a song, album or playlist first, then tap send.")
            return
        }
        conversation.insertText(link.webURL.absoluteString) { [weak self] error in
            DispatchQueue.main.async {
                if let error = error {
                    self?.showMessage("Couldn't add the link: \(error.localizedDescription)")
                } else {
                    // Shrink the drawer so the link is visible in the message box.
                    self?.requestPresentationStyle(.compact)
                }
            }
        }
    }

    private func openSpotifyApp(_ url: URL, webFallback: URL?) {
        extensionContext?.open(url) { [weak self] success in
            guard !success else { return }
            DispatchQueue.main.async {
                guard let self = self else { return }
                if let fallback = webFallback {
                    self.webView.load(URLRequest(url: fallback))
                    self.showMessage("The Spotify app isn't available, so you can keep listening here with the web player.")
                } else {
                    self.showMessage("The Spotify app isn't available. You can use the web player here instead.")
                }
            }
        }
    }

    private func showMessage(_ text: String) {
        let alert = UIAlertController(title: nil, message: text, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    // MARK: WKNavigationDelegate

    func webView(_ webView: WKWebView,
                 decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else {
            decisionHandler(.allow)
            return
        }

        let scheme = url.scheme?.lowercased() ?? ""

        // Spotify deep link (for example "Open in app" buttons): try the app, otherwise stay on the web.
        if scheme == "spotify" {
            openSpotifyApp(url, webFallback: nil)
            decisionHandler(.cancel)
            return
        }

        // Block App Store redirects so the web player doesn't kick people out of Messages.
        if scheme == "itms-apps" || scheme == "itms-appss" || url.host?.lowercased() == "apps.apple.com" {
            decisionHandler(.cancel)
            return
        }

        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        applyFit(width: Int(view.bounds.width))
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        showOfflinePage(for: error)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        showOfflinePage(for: error)
    }

    private func showOfflinePage(for error: Error) {
        let nsError = error as NSError
        // Ignore normal cancellations (for example when a redirect is blocked).
        if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled { return }

        let html = """
        <html><head><meta name="viewport" content="width=device-width, initial-scale=1"></head>
        <body style="background:#121212;color:#fff;font-family:-apple-system;text-align:center;padding-top:30vh">
        <h2>Can't reach Spotify</h2>
        <p style="color:#b3b3b3">Check your connection and try again.</p>
        <p><a href="\(homeURL.absoluteString)" style="color:#1ed760;font-weight:600">Retry</a></p>
        </body></html>
        """
        webView.loadHTMLString(html, baseURL: nil)
    }

    // MARK: WKUIDelegate

    // Links that try to open a new window load in the same view instead.
    func webView(_ webView: WKWebView,
                 createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction,
                 windowFeatures: WKWindowFeatures) -> WKWebView? {
        if navigationAction.targetFrame == nil {
            webView.load(navigationAction.request)
        }
        return nil
    }
}
