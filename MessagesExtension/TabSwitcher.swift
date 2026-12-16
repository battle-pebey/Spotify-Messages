import UIKit

/// A simple list of open browser tabs: tap to switch, swipe or tap ✕ to close, + for a new tab.
final class TabSwitcherViewController: UITableViewController {

    struct Entry {
        let title: String
        let subtitle: String
    }

    private var entries: [Entry]
    private var current: Int

    var onSelect: ((Int) -> Void)?
    var onNew: (() -> Void)?
    /// Closes a tab and returns the refreshed list and current tab.
    var onClose: ((Int) -> ([Entry], Int))?

    init(entries: [Entry], current: Int) {
        self.entries = entries
        self.current = current
        super.init(style: .insetGrouped)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Tabs"
        tableView.backgroundColor = UIColor(red: 0.07, green: 0.07, blue: 0.07, alpha: 1)
        navigationItem.leftBarButtonItem = UIBarButtonItem(title: "Done", style: .done, target: self, action: #selector(done))
        navigationItem.rightBarButtonItem = UIBarButtonItem(image: UIImage(systemName: "plus"), style: .plain,
                                                            target: self, action: #selector(newTab))
        navigationController?.navigationBar.tintColor = UIColor(red: 0.12, green: 0.84, blue: 0.38, alpha: 1)
    }

    @objc private func done() { dismiss(animated: true) }

    @objc private func newTab() {
        dismiss(animated: true) { [onNew] in onNew?() }
    }

    @objc private func closeTapped(_ sender: UIButton) {
        closeTab(sender.tag)
    }

    private func closeTab(_ index: Int) {
        guard let result = onClose?(index) else { return }
        entries = result.0
        current = result.1
        tableView.reloadData()
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return entries.count
    }

    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        return "\(entries.count) open"
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
        let entry = entries[indexPath.row]
        cell.backgroundColor = UIColor(white: 0.14, alpha: 1)
        cell.textLabel?.text = entry.title
        cell.textLabel?.textColor = .white
        cell.textLabel?.font = .systemFont(ofSize: 16, weight: indexPath.row == current ? .bold : .regular)
        cell.detailTextLabel?.text = entry.subtitle
        cell.detailTextLabel?.textColor = UIColor(white: 0.6, alpha: 1)
        cell.imageView?.image = UIImage(systemName: indexPath.row == current ? "checkmark.circle.fill" : "globe")
        cell.imageView?.tintColor = UIColor(red: 0.12, green: 0.84, blue: 0.38, alpha: 1)

        let close = UIButton(type: .system)
        close.setImage(UIImage(systemName: "xmark.circle.fill"), for: .normal)
        close.tintColor = UIColor(white: 0.55, alpha: 1)
        close.frame = CGRect(x: 0, y: 0, width: 44, height: 44)
        close.tag = indexPath.row
        close.addTarget(self, action: #selector(closeTapped(_:)), for: .touchUpInside)
        cell.accessoryView = close
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let index = indexPath.row
        dismiss(animated: true) { [onSelect] in onSelect?(index) }
    }

    override func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle,
                            forRowAt indexPath: IndexPath) {
        if editingStyle == .delete { closeTab(indexPath.row) }
    }
}
