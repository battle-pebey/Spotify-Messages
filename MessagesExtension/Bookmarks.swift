import UIKit

struct Bookmark: Codable {
    var title: String
    var url: String
}

enum BookmarkStore {
    private static let key = "savedBookmarks"

    private static let defaults: [Bookmark] = [
        Bookmark(title: "DuckDuckGo", url: "https://duckduckgo.com"),
        Bookmark(title: "Google", url: "https://www.google.com"),
        Bookmark(title: "YouTube", url: "https://m.youtube.com"),
        Bookmark(title: "Wikipedia", url: "https://en.m.wikipedia.org"),
        Bookmark(title: "Reddit", url: "https://www.reddit.com"),
        Bookmark(title: "Weather", url: "https://weather.com")
    ]

    static var all: [Bookmark] {
        get {
            guard let data = UserDefaults.standard.data(forKey: key),
                  let saved = try? JSONDecoder().decode([Bookmark].self, from: data) else {
                return defaults
            }
            return saved
        }
        set {
            if let data = try? JSONEncoder().encode(newValue) {
                UserDefaults.standard.set(data, forKey: key)
            }
        }
    }
}

final class BookmarksViewController: UITableViewController {

    /// Returns the page that's open right now, so it can be saved.
    var currentPage: (() -> Bookmark?)?
    var onSelect: ((URL) -> Void)?

    private var items = BookmarkStore.all

    init() {
        super.init(style: .insetGrouped)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Bookmarks"
        navigationItem.leftBarButtonItem = editButtonItem
        navigationItem.rightBarButtonItems = [
            UIBarButtonItem(barButtonSystemItem: .done, target: self, action: #selector(close)),
            UIBarButtonItem(image: UIImage(systemName: "plus"), style: .plain,
                            target: self, action: #selector(addCurrentPage))
        ]
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
    }

    @objc private func close() {
        dismiss(animated: true)
    }

    @objc private func addCurrentPage() {
        guard let page = currentPage?() else {
            let alert = UIAlertController(title: nil, message: "Open a web page first, then tap + to save it.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
            return
        }
        if !items.contains(where: { $0.url == page.url }) {
            items.append(page)
            BookmarkStore.all = items
            tableView.reloadData()
        }
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return items.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        var content = cell.defaultContentConfiguration()
        content.text = items[indexPath.row].title
        content.secondaryText = items[indexPath.row].url
        content.secondaryTextProperties.numberOfLines = 1
        cell.contentConfiguration = content
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard let url = URL(string: items[indexPath.row].url) else { return }
        let handler = onSelect
        dismiss(animated: true) { handler?(url) }
    }

    override func tableView(_ tableView: UITableView,
                            commit editingStyle: UITableViewCell.EditingStyle,
                            forRowAt indexPath: IndexPath) {
        guard editingStyle == .delete else { return }
        items.remove(at: indexPath.row)
        BookmarkStore.all = items
        tableView.deleteRows(at: [indexPath], with: .automatic)
    }
}
