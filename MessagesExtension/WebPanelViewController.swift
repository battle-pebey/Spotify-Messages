import UIKit
import Messages
import WebKit

/// One web screen. In `.browser` mode it's a normal browser with an address bar.
/// In `.spotify` mode it's the Spotify web player with Spotify controls.
final class WebPanelViewController: UIViewController, WKNavigationDelegate, WKUIDelegate, UITextFieldDelegate {

    enum Mode { case browser, spotify }

    weak var host: PanelHost?
    private let mode: Mode

    private static let desktopUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15"

    private let spotifyHome = URL(string: "https://open.spotify.com")!
    private let spotifyGreen = UIColor(red: 0.12, green: 0.84, blue: 0.38, alpha: 1)
    private let background = UIColor(red: 0.07, green: 0.07, blue: 0.07, alpha: 1)

    private var webView: WKWebView!
    private let webContainer = UIView()
    private var tabs: [BrowserTab] = []
    private var currentTab = 0
    private var toolbarMinWidth: CGFloat = 7 * 62 + 20
    private let topBar = UIView()
    private let addressField = UITextField()
    private let toolbar = UIToolbar()
    private let toolbarScroll = UIScrollView()
    private let progressView = UIProgressView(progressViewStyle: .bar)

    private var backItem: UIBarButtonItem!
    private var forwardItem: UIBarButtonItem!
    private var playHereItem: UIBarButtonItem!
    private var sendItem: UIBarButtonItem!

    private var observations: [NSKeyValueObservation] = []
    private var lastFitWidth = 0
    private var desktopSite = false

    init(mode: Mode) {
        self.mode = mode
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = background

        setUpWebView()
        setUpTopBar()
        setUpToolbar()
        setUpLayout()
        setUpObservers()

        switch mode {
        case .browser: loadTab(tabs[currentTab])
        case .spotify: webView.load(URLRequest(url: spotifyHome))
        }
        updateChrome()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard mode == .spotify else { return }
        let width = Int(view.bounds.width)
        guard width > 0, width != lastFitWidth else { return }
        lastFitWidth = width
        applyFit(width: width)
    }

    // MARK: Setup

    private func setUpWebView() {
        if mode == .browser {
            let saved = BrowserTabStore.load()
            tabs = saved.urls.map { BrowserTab(savedURL: $0) }
            if tabs.isEmpty { tabs = [BrowserTab(savedURL: "")] }
            currentTab = min(max(saved.index, 0), tabs.count - 1)
        } else {
            tabs = [BrowserTab(savedURL: "")]
            currentTab = 0
        }
        webView = makeWebView()
        tabs[currentTab].webView = webView
    }

    private func makeWebView() -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.allowsAirPlayForMediaPlayback = true
        config.allowsPictureInPictureMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        // The default data store is persistent, so logins (including Spotify) are kept.
        config.websiteDataStore = WKWebsiteDataStore.default()

        if mode == .spotify {
            // The Spotify web player only works as a desktop page, so scale it to fit the screen.
            config.defaultWebpagePreferences.preferredContentMode = .desktop
            let script = WKUserScript(source: WebPanelViewController.fitScript(width: Int(UIScreen.main.bounds.width)),
                                      injectionTime: .atDocumentStart,
                                      forMainFrameOnly: true)
            config.userContentController.addUserScript(script)
        }

        let web = WKWebView(frame: .zero, configuration: config)
        web.navigationDelegate = self
        web.uiDelegate = self
        web.allowsBackForwardNavigationGestures = true
        web.isOpaque = false
        web.backgroundColor = background
        web.scrollView.backgroundColor = background
        if mode == .spotify || desktopSite {
            web.customUserAgent = WebPanelViewController.desktopUserAgent
        }
        return web
    }

    // MARK: Tabs

    private func installWebView() {
        webContainer.subviews.forEach { $0.removeFromSuperview() }
        webView.translatesAutoresizingMaskIntoConstraints = false
        webContainer.addSubview(webView)
        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: webContainer.topAnchor),
            webView.bottomAnchor.constraint(equalTo: webContainer.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: webContainer.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: webContainer.trailingAnchor)
        ])
    }

    /// Loads a tab's saved page (or the start page) into the current web view.
    private func loadTab(_ tab: BrowserTab) {
        if let url = URL(string: tab.savedURL), !tab.savedURL.isEmpty,
           url.scheme == "http" || url.scheme == "https" {
            webView.load(URLRequest(url: url))
        } else {
            loadStartPage()
        }
    }

    private func activateTab(_ index: Int) {
        guard tabs.indices.contains(index) else { return }
        view.endEditing(true)
        currentTab = index
        var needsLoad = false
        if tabs[index].webView == nil {
            tabs[index].webView = makeWebView()
            needsLoad = true
        }
        webView = tabs[index].webView
        installWebView()
        setUpObservers()
        if needsLoad { loadTab(tabs[index]) }
        progressView.isHidden = !webView.isLoading
        updateChrome()
        saveTabs()
    }

    private func newTab() {
        tabs.append(BrowserTab(savedURL: ""))
        activateTab(tabs.count - 1)
    }

    private func closeTab(_ index: Int) {
        guard tabs.indices.contains(index) else { return }
        let closing = tabs.remove(at: index)
        closing.webView?.stopLoading()
        closing.webView?.navigationDelegate = nil
        closing.webView?.uiDelegate = nil
        if tabs.isEmpty { tabs = [BrowserTab(savedURL: "")] }
        if index < currentTab {
            currentTab -= 1
            saveTabs()
        } else if index == currentTab {
            activateTab(min(index, tabs.count - 1))
        } else {
            saveTabs()
        }
    }

    private func tabEntries() -> [TabSwitcherViewController.Entry] {
        return tabs.map { tab -> TabSwitcherViewController.Entry in
            let url = tab.webView?.url
            let isWeb = url?.scheme == "http" || url?.scheme == "https"
            let saved = URL(string: tab.savedURL)
            if tab.webView != nil {
                guard isWeb, let url = url else { return .init(title: "Start page", subtitle: "") }
                let title = tab.webView?.title ?? ""
                return .init(title: title.isEmpty ? (url.host ?? url.absoluteString) : title, subtitle: url.host ?? "")
            }
            if let saved = saved, !tab.savedURL.isEmpty {
                return .init(title: saved.host ?? tab.savedURL, subtitle: saved.host ?? "")
            }
            return .init(title: "Start page", subtitle: "")
        }
    }

    private func saveTabs() {
        guard mode == .browser else { return }
        let urls = tabs.map { tab -> String in
            guard let web = tab.webView else { return tab.savedURL }
            if let url = web.url, url.scheme == "http" || url.scheme == "https" { return url.absoluteString }
            return ""
        }
        BrowserTabStore.save(urls: urls, index: currentTab)
    }

    @objc private func showTabs() {
        let controller = TabSwitcherViewController(entries: tabEntries(), current: currentTab)
        controller.onSelect = { [weak self] index in self?.activateTab(index) }
        controller.onNew = { [weak self] in self?.newTab() }
        controller.onClose = { [weak self] index in
            guard let self = self else { return ([], 0) }
            self.closeTab(index)
            return (self.tabEntries(), self.currentTab)
        }
        let nav = UINavigationController(rootViewController: controller)
        nav.overrideUserInterfaceStyle = .dark
        present(nav, animated: true)
    }

    @objc private func newTabTapped() { newTab() }

    private func setUpTopBar() {
        topBar.backgroundColor = background

        switch mode {
        case .browser:
            addressField.delegate = self
            addressField.placeholder = "Search or enter website"
            addressField.textColor = .white
            addressField.tintColor = spotifyGreen
            addressField.backgroundColor = UIColor(white: 0.18, alpha: 1)
            addressField.layer.cornerRadius = 12
            addressField.clearButtonMode = .whileEditing
            addressField.autocapitalizationType = .none
            addressField.autocorrectionType = .no
            addressField.keyboardType = .webSearch
            addressField.returnKeyType = .go
            addressField.textAlignment = .center
            addressField.attributedPlaceholder = NSAttributedString(
                string: "Search or enter website",
                attributes: [.foregroundColor: UIColor(white: 0.6, alpha: 1)])
            addressField.translatesAutoresizingMaskIntoConstraints = false
            topBar.addSubview(addressField)
            NSLayoutConstraint.activate([
                addressField.leadingAnchor.constraint(equalTo: topBar.leadingAnchor, constant: 12),
                addressField.trailingAnchor.constraint(equalTo: topBar.trailingAnchor, constant: -12),
                addressField.centerYAnchor.constraint(equalTo: topBar.centerYAnchor),
                addressField.heightAnchor.constraint(equalToConstant: 38)
            ])

        case .spotify:
            let close = UIButton(type: .system)
            close.setTitle(" Browser", for: .normal)
            close.setImage(UIImage(systemName: "chevron.left"), for: .normal)
            close.tintColor = spotifyGreen
            close.addTarget(self, action: #selector(closeSpotify), for: .touchUpInside)
            close.translatesAutoresizingMaskIntoConstraints = false

            let label = UILabel()
            label.text = "Spotify"
            label.textColor = .white
            label.font = .systemFont(ofSize: 17, weight: .bold)
            label.translatesAutoresizingMaskIntoConstraints = false

            topBar.addSubview(close)
            topBar.addSubview(label)
            NSLayoutConstraint.activate([
                close.leadingAnchor.constraint(equalTo: topBar.leadingAnchor, constant: 12),
                close.centerYAnchor.constraint(equalTo: topBar.centerYAnchor),
                label.centerXAnchor.constraint(equalTo: topBar.centerXAnchor),
                label.centerYAnchor.constraint(equalTo: topBar.centerYAnchor)
            ])
        }
    }

    private func makeItem(_ symbol: String, _ label: String, _ action: Selector) -> UIBarButtonItem {
        let button = UIBarButtonItem(image: UIImage(systemName: symbol),
                                     style: .plain, target: self, action: action)
        button.accessibilityLabel = label
        return button
    }

    /// A little room at the left and right ends so buttons aren't squeezed against the screen corners.
    private func edgeSpace() -> UIBarButtonItem {
        let space = UIBarButtonItem(barButtonSystemItem: .fixedSpace, target: nil, action: nil)
        space.width = 10
        return space
    }

    private func flex() -> UIBarButtonItem {
        return UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
    }

    private func setUpToolbar() {
        backItem = makeItem("chevron.left", "Back", #selector(goBack))
        forwardItem = makeItem("chevron.right", "Forward", #selector(goForward))

        switch mode {
        case .browser:
            let bookmarks = makeItem("book", "Bookmarks", #selector(showBookmarks))
            let spotify = makeItem("music.note", "Spotify", #selector(openSpotifyTapped))
            let games = makeItem("gamecontroller.fill", "Games", #selector(openGamesTapped))
            sendItem = makeItem("square.and.arrow.up", "Send page to chat", #selector(sendToChat))
            let more = UIBarButtonItem(image: UIImage(systemName: "ellipsis.circle"), menu: makeMoreMenu())
            more.accessibilityLabel = "More"
            let tabsButton = makeItem("square.on.square", "Tabs", #selector(showTabs))
            let plus = makeItem("plus", "New tab", #selector(newTabTapped))
            toolbarMinWidth = 9 * 62 + 20
            toolbar.setItems([edgeSpace(), backItem, flex(), forwardItem, flex(), tabsButton, flex(), plus, flex(),
                              bookmarks, flex(), spotify, flex(), games, flex(), sendItem, flex(), more,
                              edgeSpace()], animated: false)

        case .spotify:
            let home = makeItem("house.fill", "Spotify home", #selector(spotifyHomeTapped))
            let search = makeItem("magnifyingglass", "Search", #selector(spotifySearch))
            let library = makeItem("books.vertical.fill", "Your Library", #selector(spotifyLibrary))
            playHereItem = makeItem("play.circle", "Play here in Messages", #selector(playHere))
            let app = makeItem("arrow.up.right.square", "Open in Spotify app", #selector(openInSpotifyApp))
            sendItem = makeItem("paperplane.fill", "Send to chat", #selector(sendToChat))
            toolbar.setItems([edgeSpace(), backItem, flex(), home, flex(), search, flex(), library, flex(),
                              playHereItem, flex(), app, flex(), sendItem, edgeSpace()], animated: false)
        }

        toolbar.tintColor = spotifyGreen
        toolbar.barTintColor = background
        toolbar.isTranslucent = false
        toolbar.overrideUserInterfaceStyle = .dark
    }

    private func makeMoreMenu() -> UIMenu {
        let deferred = UIDeferredMenuElement.uncached { [weak self] completion in
            guard let self = self else { completion([]); return }
            let reload = UIAction(title: "Reload", image: UIImage(systemName: "arrow.clockwise")) { [weak self] _ in
                self?.webView.reload()
            }
            let home = UIAction(title: "Start page", image: UIImage(systemName: "house")) { [weak self] _ in
                self?.loadStartPage()
            }
            let addBookmark = UIAction(title: "Add bookmark", image: UIImage(systemName: "star")) { [weak self] _ in
                self?.addBookmark()
            }
            let siteTitle = self.desktopSite ? "Request mobile site" : "Request desktop site"
            let desktop = UIAction(title: siteTitle, image: UIImage(systemName: "desktopcomputer")) { [weak self] _ in
                self?.toggleDesktopSite()
            }
            let clear = UIAction(title: "Clear cookies and data",
                                 image: UIImage(systemName: "trash"),
                                 attributes: .destructive) { [weak self] _ in
                self?.clearWebsiteData()
            }
            completion([reload, home, addBookmark, desktop, clear])
        }
        return UIMenu(children: [deferred])
    }

    private func setUpLayout() {
        progressView.progressTintColor = spotifyGreen
        progressView.trackTintColor = .clear
        progressView.isHidden = true

        [topBar, webContainer, toolbarScroll, progressView].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview($0)
        }

        let guide = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            topBar.topAnchor.constraint(equalTo: guide.topAnchor),
            topBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            topBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            topBar.heightAnchor.constraint(equalToConstant: 52),

            progressView.topAnchor.constraint(equalTo: topBar.bottomAnchor),
            progressView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            progressView.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            webContainer.topAnchor.constraint(equalTo: topBar.bottomAnchor),
            webContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            webContainer.bottomAnchor.constraint(equalTo: toolbarScroll.topAnchor),

            toolbarScroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            toolbarScroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            toolbarScroll.bottomAnchor.constraint(equalTo: guide.bottomAnchor),
            toolbarScroll.heightAnchor.constraint(equalToConstant: 49)
        ])

        installWebView()

        // The bottom bar scrolls sideways, so every button can be reached on a small screen.
        toolbarScroll.showsHorizontalScrollIndicator = false
        toolbarScroll.alwaysBounceHorizontal = true
        toolbarScroll.backgroundColor = background
        toolbar.translatesAutoresizingMaskIntoConstraints = false
        toolbarScroll.addSubview(toolbar)

        let fitWidth = toolbar.widthAnchor.constraint(equalTo: toolbarScroll.frameLayoutGuide.widthAnchor)
        fitWidth.priority = UILayoutPriority(250)
        NSLayoutConstraint.activate([
            toolbar.topAnchor.constraint(equalTo: toolbarScroll.contentLayoutGuide.topAnchor),
            toolbar.bottomAnchor.constraint(equalTo: toolbarScroll.contentLayoutGuide.bottomAnchor),
            toolbar.leadingAnchor.constraint(equalTo: toolbarScroll.contentLayoutGuide.leadingAnchor),
            toolbar.trailingAnchor.constraint(equalTo: toolbarScroll.contentLayoutGuide.trailingAnchor),
            toolbar.heightAnchor.constraint(equalTo: toolbarScroll.frameLayoutGuide.heightAnchor),
            toolbar.widthAnchor.constraint(greaterThanOrEqualTo: toolbarScroll.frameLayoutGuide.widthAnchor),
            toolbar.widthAnchor.constraint(greaterThanOrEqualToConstant: toolbarMinWidth),
            fitWidth
        ])
    }

    private func setUpObservers() {
        observations.forEach { $0.invalidate() }
        observations = [
            webView.observe(\.estimatedProgress, options: [.new]) { [weak self] webView, _ in
                self?.progressView.setProgress(Float(webView.estimatedProgress), animated: true)
            },
            webView.observe(\.isLoading, options: [.new]) { [weak self] webView, _ in
                guard let self = self else { return }
                self.progressView.isHidden = !webView.isLoading
                if !webView.isLoading { self.progressView.setProgress(0, animated: false) }
            },
            webView.observe(\.url, options: [.new]) { [weak self] _, _ in
                self?.updateChrome()
                self?.saveTabs()
            },
            webView.observe(\.canGoBack, options: [.new]) { [weak self] _, _ in self?.updateChrome() },
            webView.observe(\.canGoForward, options: [.new]) { [weak self] _, _ in self?.updateChrome() }
        ]
    }

    private func updateChrome() {
        backItem.isEnabled = webView.canGoBack
        forwardItem?.isEnabled = webView.canGoForward

        switch mode {
        case .browser:
            if !addressField.isFirstResponder {
                if let url = webView.url, url.scheme == "http" || url.scheme == "https" {
                    addressField.text = url.host ?? url.absoluteString
                } else {
                    addressField.text = ""
                }
            }
        case .spotify:
            let link = SpotifyLink(url: webView.url)
            let onEmbed = webView.url?.path.hasPrefix("/embed") ?? false
            playHereItem.isEnabled = link != nil && !onEmbed
            sendItem.isEnabled = link != nil
        }
    }

    // MARK: Browser actions

    @objc private func goBack() { webView.goBack() }
    @objc private func goForward() { webView.goForward() }
    @objc private func openSpotifyTapped() { host?.openSpotify() }
    @objc private func openGamesTapped() { host?.openGames() }
    @objc private func closeSpotify() { host?.closeToBrowser() }

    private func loadStartPage() {
        webView.loadHTMLString(startPageHTML(), baseURL: nil)
    }

    private func toggleDesktopSite() {
        desktopSite.toggle()
        webView.customUserAgent = desktopSite ? WebPanelViewController.desktopUserAgent : nil
        if webView.url?.scheme == "http" || webView.url?.scheme == "https" {
            webView.reload()
        }
    }

    private func clearWebsiteData() {
        let store = WKWebsiteDataStore.default()
        store.removeData(ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(),
                         modifiedSince: Date.distantPast) { [weak self] in
            DispatchQueue.main.async { self?.host?.showAlert("Cookies and website data cleared. You'll need to log in to sites again.") }
        }
    }

    private func currentBookmark() -> Bookmark? {
        guard let url = webView.url, url.scheme == "http" || url.scheme == "https" else { return nil }
        let pageTitle = webView.title ?? ""
        let title = pageTitle.isEmpty ? (url.host ?? url.absoluteString) : pageTitle
        return Bookmark(title: title, url: url.absoluteString)
    }

    private func addBookmark() {
        guard let bookmark = currentBookmark() else {
            host?.showAlert("Open a web page first, then add it to your bookmarks.")
            return
        }
        var all = BookmarkStore.all
        if !all.contains(where: { $0.url == bookmark.url }) {
            all.append(bookmark)
            BookmarkStore.all = all
        }
        host?.showAlert("Bookmark added.")
    }

    @objc private func showBookmarks() {
        let controller = BookmarksViewController()
        controller.currentPage = { [weak self] in self?.currentBookmark() }
        controller.onSelect = { [weak self] url in self?.webView.load(URLRequest(url: url)) }
        let nav = UINavigationController(rootViewController: controller)
        nav.overrideUserInterfaceStyle = .dark
        present(nav, animated: true)
    }

    /// Turns what someone typed into a web address, or a search if it doesn't look like one.
    static func resolve(_ input: String) -> URL? {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }

        if let url = URL(string: text), let scheme = url.scheme?.lowercased(),
           scheme == "http" || scheme == "https", url.host != nil {
            return url
        }
        if !text.contains(" "), text.contains("."), let url = URL(string: "https://" + text), url.host != nil {
            return url
        }
        var components = URLComponents(string: "https://duckduckgo.com/")!
        components.queryItems = [URLQueryItem(name: "q", value: text)]
        return components.url
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        if let url = WebPanelViewController.resolve(textField.text ?? "") {
            webView.load(URLRequest(url: url))
        }
        return true
    }

    func textFieldDidBeginEditing(_ textField: UITextField) {
        textField.textAlignment = .left
        if let url = webView.url, url.scheme == "http" || url.scheme == "https" {
            textField.text = url.absoluteString
        }
        DispatchQueue.main.async { textField.selectAll(nil) }
    }

    func textFieldDidEndEditing(_ textField: UITextField) {
        textField.textAlignment = .center
        updateChrome()
    }

    private static func escapeHTML(_ text: String) -> String {
        return text
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }

    private func startPageHTML() -> String {
        let tiles = BookmarkStore.all.prefix(12).map { bookmark -> String in
            let letter = WebPanelViewController.escapeHTML(String(bookmark.title.prefix(1)).uppercased())
            let title = WebPanelViewController.escapeHTML(bookmark.title)
            let link = WebPanelViewController.escapeHTML(bookmark.url)
            return "<a class=\"tile\" href=\"\(link)\"><span>\(letter)</span>\(title)</a>"
        }.joined()

        return """
        <html><head><meta name="viewport" content="width=device-width, initial-scale=1">
        <style>
        body { margin: 0; background: #121212; color: #fff; font-family: -apple-system, sans-serif; padding: 24px; text-align: center; }
        h1 { font-size: 28px; margin: 24px 0 16px; }
        form { margin-bottom: 28px; }
        input { width: 100%; box-sizing: border-box; padding: 14px 18px; border-radius: 24px; border: 0; font-size: 17px; background: #2a2a2a; color: #fff; }
        .grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(88px, 1fr)); gap: 18px; }
        .tile { display: flex; flex-direction: column; align-items: center; color: #ddd; text-decoration: none; font-size: 13px; gap: 8px; }
        .tile span { width: 56px; height: 56px; border-radius: 16px; background: #2a2a2a; display: flex; align-items: center; justify-content: center; font-size: 24px; font-weight: 700; color: #1ed760; }
        </style></head><body>
        <h1>Browse</h1>
        <form action="https://duckduckgo.com/" method="get"><input name="q" placeholder="Search the web" autocomplete="off" autocapitalize="none"></form>
        <div class="grid">\(tiles)</div>
        </body></html>
        """
    }

    // MARK: Spotify actions

    @objc private func spotifyHomeTapped() { webView.load(URLRequest(url: spotifyHome)) }
    @objc private func spotifySearch() { webView.load(URLRequest(url: URL(string: "https://open.spotify.com/search")!)) }
    @objc private func spotifyLibrary() { webView.load(URLRequest(url: URL(string: "https://open.spotify.com/collection/playlists")!)) }

    /// Switch to Spotify's compact player for the song/album/playlist being viewed.
    @objc private func playHere() {
        guard let link = SpotifyLink(url: webView.url) else { return }
        webView.load(URLRequest(url: link.embedURL))
    }

    /// Open the current item in the Spotify app. If the app isn't installed, keep listening on the web.
    @objc private func openInSpotifyApp() {
        let link = SpotifyLink(url: webView.url)
        openSpotifyApp(link?.appURL ?? URL(string: "spotify://")!, webFallback: link?.webURL)
    }

    private func openSpotifyApp(_ url: URL, webFallback: URL?) {
        host?.openExternalApp(url) { [weak self] in
            if let fallback = webFallback {
                self?.webView.load(URLRequest(url: fallback))
                self?.host?.showAlert("The Spotify app isn't available, so you can keep listening here with the web player.")
            } else {
                self?.host?.showAlert("The Spotify app isn't available. You can use the web player here instead.")
            }
        }
    }

    // MARK: Send to chat

    @objc private func sendToChat() {
        switch mode {
        case .browser:
            guard let url = webView.url, url.scheme == "http" || url.scheme == "https" else {
                host?.showAlert("Open a web page first, then tap share to send it to the chat.")
                return
            }
            host?.insertText(url.absoluteString)
        case .spotify:
            guard let link = SpotifyLink(url: webView.url) else {
                host?.showAlert("Open a song, album or playlist first, then tap send.")
                return
            }
            host?.insertText(link.webURL.absoluteString)
        }
    }

    // MARK: Spotify page fitting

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

    // MARK: WKNavigationDelegate

    func webView(_ webView: WKWebView,
                 decidePolicyFor navigationAction: WKNavigationAction,
                 preferences: WKWebpagePreferences,
                 decisionHandler: @escaping (WKNavigationActionPolicy, WKWebpagePreferences) -> Void) {
        let prefs = preferences
        prefs.preferredContentMode = (mode == .spotify || desktopSite) ? .desktop : .mobile

        guard let url = navigationAction.request.url else {
            decisionHandler(.allow, prefs)
            return
        }
        let scheme = url.scheme?.lowercased() ?? ""

        // Spotify deep link: try the app, otherwise stay on the web.
        if scheme == "spotify" {
            openSpotifyApp(url, webFallback: nil)
            decisionHandler(.cancel, prefs)
            return
        }

        // Block App Store redirects so pages don't kick people out of Messages.
        if scheme == "itms-apps" || scheme == "itms-appss" || url.host?.lowercased() == "apps.apple.com" {
            decisionHandler(.cancel, prefs)
            return
        }

        // Anything that isn't a normal web page (mailto:, tel:, ...) is handed to iOS.
        if !["http", "https", "about", "data", "blob", "file"].contains(scheme) {
            host?.openExternalApp(url) {}
            decisionHandler(.cancel, prefs)
            return
        }

        decisionHandler(.allow, prefs)
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        if mode == .spotify { applyFit(width: Int(view.bounds.width)) }
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        showOfflinePage(for: error, in: webView)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        showOfflinePage(for: error, in: webView)
    }

    private func showOfflinePage(for error: Error, in webView: WKWebView) {
        let nsError = error as NSError
        // Ignore normal cancellations (for example when a redirect is blocked).
        if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled { return }
        // "Frame load interrupted" happens when a link is handed to another app.
        if nsError.domain == "WebKitErrorDomain" && nsError.code == 102 { return }

        let html = """
        <html><head><meta name="viewport" content="width=device-width, initial-scale=1"></head>
        <body style="background:#121212;color:#fff;font-family:-apple-system;text-align:center;padding-top:30vh">
        <h2>Can't open this page</h2>
        <p style="color:#b3b3b3">Check your connection and try again.</p>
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


// MARK: - Tab model

final class BrowserTab {
    var webView: WKWebView?
    var savedURL: String
    init(savedURL: String) { self.savedURL = savedURL }
}

enum BrowserTabStore {
    private static let urlsKey = "savedTabURLs"
    private static let indexKey = "savedTabIndex"

    static func load() -> (urls: [String], index: Int) {
        let defaults = UserDefaults.standard
        return (defaults.stringArray(forKey: urlsKey) ?? [], defaults.integer(forKey: indexKey))
    }

    static func save(urls: [String], index: Int) {
        let defaults = UserDefaults.standard
        defaults.set(urls, forKey: urlsKey)
        defaults.set(index, forKey: indexKey)
    }
}
