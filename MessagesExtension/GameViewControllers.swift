import UIKit
import Messages

// MARK: - Game list

final class GamesMenuViewController: UITableViewController {

    weak var host: PanelHost?

    init() {
        super.init(style: .insetGrouped)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Games"
        view.backgroundColor = UIColor(red: 0.07, green: 0.07, blue: 0.07, alpha: 1)
        navigationItem.leftBarButtonItem = UIBarButtonItem(title: "Browser", style: .plain,
                                                           target: self, action: #selector(closeGames))
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
    }

    @objc private func closeGames() {
        host?.closeToBrowser()
    }

    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        return "Start a game, then send it. Your friend taps the bubble to play their move."
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return GameKind.allCases.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let kind = GameKind.allCases[indexPath.row]
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        var content = cell.defaultContentConfiguration()
        content.text = kind.title
        content.secondaryText = kind.subtitle
        content.image = UIImage(systemName: kind.symbolName)
        content.imageProperties.tintColor = UIColor(red: 0.12, green: 0.84, blue: 0.38, alpha: 1)
        cell.contentConfiguration = content
        cell.accessoryType = .disclosureIndicator
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        host?.startGame(GameKind.allCases[indexPath.row])
    }
}

// MARK: - A game board

final class GameViewController: UIViewController {

    private var state: GameState
    private let localID: String
    private let session: MSSession?
    private weak var host: PanelHost?

    private var moveSent = false
    private let statusLabel = UILabel()
    private let grid = UIStackView()
    private var buttons: [UIButton] = []

    init(state: GameState, localID: String, session: MSSession?, host: PanelHost?) {
        self.state = state
        self.localID = localID
        self.session = session
        self.host = host
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// 1 if you started this game, 2 if you're the friend.
    private var myNumber: Int { return state.creator == localID ? 1 : 2 }
    private var canMove: Bool { return !moveSent && state.winner == 0 && state.turn == myNumber }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = state.kind.title
        view.backgroundColor = UIColor(red: 0.07, green: 0.07, blue: 0.07, alpha: 1)
        navigationItem.rightBarButtonItem = UIBarButtonItem(title: "New game", style: .plain,
                                                            target: self, action: #selector(newGame))

        statusLabel.textColor = .white
        statusLabel.font = .systemFont(ofSize: 20, weight: .semibold)
        statusLabel.textAlignment = .center
        statusLabel.numberOfLines = 0
        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(statusLabel)

        grid.axis = .vertical
        grid.distribution = .fillEqually
        grid.spacing = 6
        grid.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(grid)

        for row in 0..<state.rows {
            let rowStack = UIStackView()
            rowStack.axis = .horizontal
            rowStack.distribution = .fillEqually
            rowStack.spacing = 6
            for col in 0..<state.cols {
                let button = UIButton(type: .system)
                button.tag = row * state.cols + col
                button.titleLabel?.font = .systemFont(ofSize: 44, weight: .bold)
                button.addTarget(self, action: #selector(cellTapped(_:)), for: .touchUpInside)
                buttons.append(button)
                rowStack.addArrangedSubview(button)
            }
            grid.addArrangedSubview(rowStack)
        }

        let guide = view.safeAreaLayoutGuide
        let fillWidth = grid.widthAnchor.constraint(equalTo: view.widthAnchor, constant: -32)
        fillWidth.priority = .defaultHigh
        NSLayoutConstraint.activate([
            statusLabel.topAnchor.constraint(equalTo: guide.topAnchor, constant: 16),
            statusLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            statusLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            grid.topAnchor.constraint(equalTo: statusLabel.bottomAnchor, constant: 24),
            grid.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            grid.widthAnchor.constraint(lessThanOrEqualToConstant: 560),
            grid.widthAnchor.constraint(equalTo: grid.heightAnchor,
                                        multiplier: CGFloat(state.cols) / CGFloat(state.rows)),
            grid.bottomAnchor.constraint(lessThanOrEqualTo: guide.bottomAnchor, constant: -16),
            fillWidth
        ])

        refresh()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        for button in buttons {
            button.layer.cornerRadius = state.kind == .connectFour ? button.bounds.width / 2 : 12
        }
    }

    private func refresh() {
        for (index, button) in buttons.enumerated() {
            let value = state.board[index]
            switch state.kind {
            case .ticTacToe:
                button.backgroundColor = UIColor(white: 0.18, alpha: 1)
                button.setTitle(value == 1 ? "X" : (value == 2 ? "O" : ""), for: .normal)
                button.setTitleColor(value == 1 ? .systemRed : .systemCyan, for: .normal)
            case .connectFour:
                button.setTitle("", for: .normal)
                button.backgroundColor = value == 1 ? .systemRed : (value == 2 ? .systemYellow : UIColor(white: 0.18, alpha: 1))
            }
        }
        statusLabel.text = statusText()
    }

    private func statusText() -> String {
        if state.winner == 3 { return "It's a draw!" }
        if state.winner != 0 { return state.winner == myNumber ? "You win! 🎉" : "Your friend won this one." }
        if moveSent { return "Move ready. Tap the send arrow in Messages." }
        if state.turn == myNumber {
            switch state.kind {
            case .ticTacToe: return "Your turn. You're " + (myNumber == 1 ? "X" : "O")
            case .connectFour: return "Your turn. You're " + (myNumber == 1 ? "red" : "yellow")
            }
        }
        return "Waiting for your friend to move…"
    }

    @objc private func cellTapped(_ sender: UIButton) {
        guard canMove else { return }
        var next = state
        let allowed: Bool
        switch state.kind {
        case .ticTacToe: allowed = next.play(index: sender.tag)
        case .connectFour: allowed = next.drop(column: sender.tag % next.cols)
        }
        guard allowed else { return }

        state = next
        moveSent = true
        refresh()
        host?.send(next.makeMessage(session: session))
    }

    @objc private func newGame() {
        host?.startGame(state.kind)
    }
}
