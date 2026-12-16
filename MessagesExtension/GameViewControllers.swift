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
        return "Pick a game. Your move sends to the chat automatically, and your friend taps the bubble to play."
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

/// Builds the right screen for a game.
func makeGameViewController(state: GameState, localID: String, session: MSSession?,
                            host: PanelHost?) -> BaseGameViewController {
    switch state.kind {
    case .ticTacToe, .connectFour, .gomoku, .reversi:
        return GridGameViewController(state: state, localID: localID, session: session, host: host)
    case .rockPaperScissors:
        return RockPaperScissorsViewController(state: state, localID: localID, session: session, host: host)
    case .sticks:
        return SticksViewController(state: state, localID: localID, session: session, host: host)
    case .pig:
        return PigViewController(state: state, localID: localID, session: session, host: host)
    case .memory:
        return MemoryViewController(state: state, localID: localID, session: session, host: host)
    case .mancala:
        return MancalaViewController(state: state, localID: localID, session: session, host: host)
    }
}

// MARK: - Shared base

class BaseGameViewController: UIViewController {

    var state: GameState
    let localID: String
    let session: MSSession?
    weak var host: PanelHost?

    /// True once your move has been sent to the chat.
    var moveSent = false

    let statusLabel = UILabel()
    let content = UIView()

    let green = UIColor(red: 0.12, green: 0.84, blue: 0.38, alpha: 1)
    let darkCell = UIColor(white: 0.18, alpha: 1)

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
    var myNumber: Int { return state.creator == localID ? 1 : 2 }
    var isMyTurn: Bool { return !moveSent && state.winner == 0 && state.turn == myNumber }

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
        content.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(statusLabel)
        view.addSubview(content)

        let guide = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            statusLabel.topAnchor.constraint(equalTo: guide.topAnchor, constant: 12),
            statusLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            statusLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            content.topAnchor.constraint(equalTo: statusLabel.bottomAnchor, constant: 16),
            content.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            content.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            content.bottomAnchor.constraint(equalTo: guide.bottomAnchor, constant: -16)
        ])

        buildUI()
        refresh()
    }

    /// Subclasses add their controls to `content`.
    func buildUI() {}

    /// Subclasses update their controls, then call super.
    func refresh() {
        statusLabel.text = statusText()
    }

    func statusText() -> String {
        if state.winner == 3 { return "It's a draw!" }
        if state.winner != 0 { return state.winner == myNumber ? "You win! 🎉" : "Your friend won this one." }
        if moveSent { return "Sent! Waiting for your friend…" }
        if state.turn == myNumber { return "Your turn" }
        return "Waiting for your friend to move…"
    }

    /// Call after a move. If the turn passes (or the game ends) the move is sent to the chat on its own.
    func commit(_ next: GameState) {
        state = next
        if next.winner != 0 || next.turn != myNumber {
            moveSent = true
            host?.send(next.makeMessage(session: session))
        }
        refresh()
    }

    @objc func newGame() {
        host?.startGame(state.kind)
    }

    func makeButton(_ title: String, size: CGFloat = 40) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(title, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: size, weight: .bold)
        button.setTitleColor(.white, for: .normal)
        button.backgroundColor = darkCell
        button.layer.cornerRadius = 14
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }
}

// MARK: - Tic-Tac-Toe, Connect Four, Five in a Row, Reversi

final class GridGameViewController: BaseGameViewController {

    private let grid = UIStackView()
    private var buttons: [UIButton] = []

    override func buildUI() {
        grid.axis = .vertical
        grid.distribution = .fillEqually
        grid.spacing = state.kind == .gomoku || state.kind == .reversi ? 2 : 6
        grid.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(grid)

        for row in 0..<state.rows {
            let rowStack = UIStackView()
            rowStack.axis = .horizontal
            rowStack.distribution = .fillEqually
            rowStack.spacing = grid.spacing
            for col in 0..<state.cols {
                let button = UIButton(type: .system)
                button.tag = row * state.cols + col
                button.titleLabel?.font = .systemFont(ofSize: state.kind == .ticTacToe ? 44 : 28, weight: .bold)
                button.addTarget(self, action: #selector(cellTapped(_:)), for: .touchUpInside)
                buttons.append(button)
                rowStack.addArrangedSubview(button)
            }
            grid.addArrangedSubview(rowStack)
        }

        let fillWidth = grid.widthAnchor.constraint(equalTo: content.widthAnchor)
        fillWidth.priority = .defaultHigh
        NSLayoutConstraint.activate([
            grid.topAnchor.constraint(equalTo: content.topAnchor),
            grid.centerXAnchor.constraint(equalTo: content.centerXAnchor),
            grid.widthAnchor.constraint(lessThanOrEqualToConstant: 560),
            grid.widthAnchor.constraint(equalTo: grid.heightAnchor,
                                        multiplier: CGFloat(state.cols) / CGFloat(state.rows)),
            grid.bottomAnchor.constraint(lessThanOrEqualTo: content.bottomAnchor),
            fillWidth
        ])
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        for button in buttons {
            button.layer.cornerRadius = state.kind == .connectFour ? button.bounds.width / 2 : 6
        }
    }

    override func refresh() {
        let hints: Set<Int> = (state.kind == .reversi && isMyTurn) ? Set(state.reversiMoves(for: myNumber)) : []

        for (index, button) in buttons.enumerated() {
            let value = state.board[index]
            switch state.kind {
            case .ticTacToe:
                button.backgroundColor = darkCell
                button.setTitle(value == 1 ? "X" : (value == 2 ? "O" : ""), for: .normal)
                button.setTitleColor(value == 1 ? .systemRed : .systemCyan, for: .normal)

            case .connectFour:
                button.setTitle("", for: .normal)
                button.backgroundColor = value == 1 ? .systemRed : (value == 2 ? .systemYellow : darkCell)

            case .gomoku:
                button.backgroundColor = UIColor(red: 0.76, green: 0.6, blue: 0.42, alpha: 1)
                button.setTitle(value == 0 ? "" : "●", for: .normal)
                button.setTitleColor(value == 1 ? .black : .white, for: .normal)

            case .reversi:
                button.backgroundColor = UIColor(red: 0.08, green: 0.4, blue: 0.2, alpha: 1)
                if value != 0 {
                    button.setTitle("●", for: .normal)
                    button.setTitleColor(value == 1 ? .black : .white, for: .normal)
                } else if hints.contains(index) {
                    button.setTitle("•", for: .normal)
                    button.setTitleColor(UIColor(white: 1, alpha: 0.5), for: .normal)
                } else {
                    button.setTitle("", for: .normal)
                }

            default:
                break
            }
        }
        super.refresh()
    }

    override func statusText() -> String {
        if state.winner == 0 && !moveSent && state.turn == myNumber {
            switch state.kind {
            case .ticTacToe: return "Your turn. You're " + (myNumber == 1 ? "X" : "O")
            case .connectFour: return "Your turn. You're " + (myNumber == 1 ? "red" : "yellow")
            case .gomoku, .reversi: return "Your turn. You're " + (myNumber == 1 ? "black" : "white")
            default: break
            }
        }
        if state.kind == .reversi && state.winner != 0 {
            let mine = state.board.filter { $0 == myNumber }.count
            let theirs = state.board.filter { $0 == 3 - myNumber }.count
            return super.statusText() + "\n\(mine) to \(theirs)"
        }
        return super.statusText()
    }

    @objc private func cellTapped(_ sender: UIButton) {
        guard isMyTurn else { return }
        var next = state
        let allowed: Bool
        switch state.kind {
        case .connectFour: allowed = next.drop(column: sender.tag % next.cols)
        default: allowed = next.play(index: sender.tag)
        }
        guard allowed else { return }
        commit(next)
    }
}

// MARK: - Rock Paper Scissors

final class RockPaperScissorsViewController: BaseGameViewController {

    private let scoreLabel = UILabel()
    private let resultLabel = UILabel()
    private var choiceButtons: [UIButton] = []
    private let emoji = ["", "✊", "✋", "✌️"]
    private let names = ["", "rock", "paper", "scissors"]

    override func buildUI() {
        scoreLabel.font = .systemFont(ofSize: 18, weight: .medium)
        scoreLabel.textColor = green
        scoreLabel.textAlignment = .center
        resultLabel.font = .systemFont(ofSize: 17)
        resultLabel.textColor = UIColor(white: 0.75, alpha: 1)
        resultLabel.textAlignment = .center
        resultLabel.numberOfLines = 0

        let buttonRow = UIStackView()
        buttonRow.axis = .horizontal
        buttonRow.distribution = .fillEqually
        buttonRow.spacing = 12
        for choice in 1...3 {
            let button = makeButton(emoji[choice], size: 56)
            button.tag = choice
            button.addTarget(self, action: #selector(chosen(_:)), for: .touchUpInside)
            button.heightAnchor.constraint(equalToConstant: 110).isActive = true
            choiceButtons.append(button)
            buttonRow.addArrangedSubview(button)
        }

        let stack = UIStackView(arrangedSubviews: [scoreLabel, resultLabel, buttonRow])
        stack.axis = .vertical
        stack.spacing = 20
        stack.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 20),
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor)
        ])
    }

    override func refresh() {
        let mine = state.aux[myNumber]          // score 1 is aux[1], score 2 is aux[2]
        let theirs = state.aux[3 - myNumber]
        scoreLabel.text = "Round \(state.aux[5])   You \(mine) - \(theirs) Friend"

        let last1 = state.aux[3]
        let last2 = state.aux[4]
        if last1 != 0 && last2 != 0 {
            let myPick = myNumber == 1 ? last1 : last2
            let theirPick = myNumber == 1 ? last2 : last1
            var outcome = "Tie!"
            if GameState.beats(myPick, theirPick) { outcome = "You won the round!" }
            if GameState.beats(theirPick, myPick) { outcome = "Friend won the round." }
            resultLabel.text = "Last round: you picked \(emoji[myPick]), friend picked \(emoji[theirPick]). \(outcome)"
        } else {
            resultLabel.text = "Pick one. First to win 2 rounds wins."
        }

        for button in choiceButtons { button.alpha = isMyTurn ? 1 : 0.4 }
        super.refresh()
    }

    @objc private func chosen(_ sender: UIButton) {
        guard isMyTurn else { return }
        var next = state
        guard next.pick(sender.tag) else { return }
        commit(next)
    }
}

// MARK: - Sticks

final class SticksViewController: BaseGameViewController {

    private let sticksLabel = UILabel()
    private var takeButtons: [UIButton] = []

    override func buildUI() {
        sticksLabel.font = .systemFont(ofSize: 34, weight: .bold)
        sticksLabel.textColor = .white
        sticksLabel.textAlignment = .center
        sticksLabel.numberOfLines = 0

        let rule = UILabel()
        rule.text = "Take 1, 2 or 3 sticks each turn. Whoever takes the last stick loses!"
        rule.font = .systemFont(ofSize: 16)
        rule.textColor = UIColor(white: 0.75, alpha: 1)
        rule.textAlignment = .center
        rule.numberOfLines = 0

        let buttonRow = UIStackView()
        buttonRow.axis = .horizontal
        buttonRow.distribution = .fillEqually
        buttonRow.spacing = 12
        for count in 1...3 {
            let button = makeButton("Take \(count)", size: 22)
            button.tag = count
            button.addTarget(self, action: #selector(taken(_:)), for: .touchUpInside)
            button.heightAnchor.constraint(equalToConstant: 64).isActive = true
            takeButtons.append(button)
            buttonRow.addArrangedSubview(button)
        }

        let stack = UIStackView(arrangedSubviews: [rule, sticksLabel, buttonRow])
        stack.axis = .vertical
        stack.spacing = 24
        stack.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 12),
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor)
        ])
    }

    override func refresh() {
        let left = state.aux[0]
        sticksLabel.text = left == 0 ? "No sticks left" : String(repeating: "🥢", count: left) + "\n\(left) left"
        for button in takeButtons {
            button.isEnabled = isMyTurn && button.tag <= left
            button.alpha = button.isEnabled ? 1 : 0.4
        }
        super.refresh()
    }

    @objc private func taken(_ sender: UIButton) {
        guard isMyTurn else { return }
        var next = state
        guard next.take(sender.tag) else { return }
        commit(next)
    }
}

// MARK: - Pig

final class PigViewController: BaseGameViewController {

    private let scoreLabel = UILabel()
    private let dieLabel = UILabel()
    private let turnLabel = UILabel()
    private var rollButton: UIButton!
    private var holdButton: UIButton!

    private var turnTotal = 0
    private var lastRoll = 0

    override func buildUI() {
        scoreLabel.font = .systemFont(ofSize: 20, weight: .semibold)
        scoreLabel.textColor = green
        scoreLabel.textAlignment = .center

        dieLabel.font = .systemFont(ofSize: 90)
        dieLabel.textAlignment = .center

        turnLabel.font = .systemFont(ofSize: 18)
        turnLabel.textColor = UIColor(white: 0.8, alpha: 1)
        turnLabel.textAlignment = .center
        turnLabel.numberOfLines = 0

        rollButton = makeButton("Roll 🎲", size: 24)
        holdButton = makeButton("Hold", size: 24)
        rollButton.addTarget(self, action: #selector(roll), for: .touchUpInside)
        holdButton.addTarget(self, action: #selector(hold), for: .touchUpInside)
        rollButton.heightAnchor.constraint(equalToConstant: 64).isActive = true

        let buttonRow = UIStackView(arrangedSubviews: [rollButton, holdButton])
        buttonRow.axis = .horizontal
        buttonRow.distribution = .fillEqually
        buttonRow.spacing = 12

        let rule = UILabel()
        rule.text = "Roll as many times as you like and the points add up. Roll a 1 and you lose them. Hold to bank them. First to 50 wins."
        rule.font = .systemFont(ofSize: 15)
        rule.textColor = UIColor(white: 0.65, alpha: 1)
        rule.textAlignment = .center
        rule.numberOfLines = 0

        let stack = UIStackView(arrangedSubviews: [scoreLabel, dieLabel, turnLabel, buttonRow, rule])
        stack.axis = .vertical
        stack.spacing = 18
        stack.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 8),
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor)
        ])
    }

    override func refresh() {
        let mine = state.aux[myNumber - 1]
        let theirs = state.aux[2 - myNumber]
        scoreLabel.text = "You \(mine)   -   Friend \(theirs)"

        let faces = ["🎲", "⚀", "⚁", "⚂", "⚃", "⚄", "⚅"]
        dieLabel.text = faces[lastRoll]

        if isMyTurn {
            turnLabel.text = "This turn: \(turnTotal) points"
        } else {
            turnLabel.text = ""
        }
        rollButton.isEnabled = isMyTurn
        holdButton.isEnabled = isMyTurn && turnTotal > 0
        rollButton.alpha = rollButton.isEnabled ? 1 : 0.4
        holdButton.alpha = holdButton.isEnabled ? 1 : 0.4
        super.refresh()
    }

    @objc private func roll() {
        guard isMyTurn else { return }
        lastRoll = Int.random(in: 1...6)
        if lastRoll == 1 {
            // Bust: lose this turn's points and pass.
            turnTotal = 0
            var next = state
            next.endPigTurn(points: 0)
            commit(next)
            turnLabel.text = "You rolled a 1! Turn over."
        } else {
            turnTotal += lastRoll
            refresh()
        }
    }

    @objc private func hold() {
        guard isMyTurn, turnTotal > 0 else { return }
        var next = state
        next.endPigTurn(points: turnTotal)
        turnTotal = 0
        commit(next)
    }
}

// MARK: - Memory Match

final class MemoryViewController: BaseGameViewController {

    private let symbols = ["🐧", "🦒", "🐶", "🐱", "🦊", "🐸", "🐼", "🦁"]
    private let scoreLabel = UILabel()
    private let grid = UIStackView()
    private var buttons: [UIButton] = []
    private var flipped: [Int] = []

    override func buildUI() {
        scoreLabel.font = .systemFont(ofSize: 18, weight: .medium)
        scoreLabel.textColor = green
        scoreLabel.textAlignment = .center
        scoreLabel.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(scoreLabel)

        grid.axis = .vertical
        grid.distribution = .fillEqually
        grid.spacing = 8
        grid.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(grid)

        for row in 0..<4 {
            let rowStack = UIStackView()
            rowStack.axis = .horizontal
            rowStack.distribution = .fillEqually
            rowStack.spacing = 8
            for col in 0..<4 {
                let button = UIButton(type: .system)
                button.tag = row * 4 + col
                button.titleLabel?.font = .systemFont(ofSize: 38)
                button.layer.cornerRadius = 12
                button.addTarget(self, action: #selector(cardTapped(_:)), for: .touchUpInside)
                buttons.append(button)
                rowStack.addArrangedSubview(button)
            }
            grid.addArrangedSubview(rowStack)
        }

        let fillWidth = grid.widthAnchor.constraint(equalTo: content.widthAnchor)
        fillWidth.priority = .defaultHigh
        NSLayoutConstraint.activate([
            scoreLabel.topAnchor.constraint(equalTo: content.topAnchor),
            scoreLabel.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            scoreLabel.trailingAnchor.constraint(equalTo: content.trailingAnchor),

            grid.topAnchor.constraint(equalTo: scoreLabel.bottomAnchor, constant: 16),
            grid.centerXAnchor.constraint(equalTo: content.centerXAnchor),
            grid.widthAnchor.constraint(lessThanOrEqualToConstant: 480),
            grid.widthAnchor.constraint(equalTo: grid.heightAnchor),
            grid.bottomAnchor.constraint(lessThanOrEqualTo: content.bottomAnchor),
            fillWidth
        ])
    }

    override func refresh() {
        scoreLabel.text = "Pairs: You \(state.memoryPairs(for: myNumber))  -  Friend \(state.memoryPairs(for: 3 - myNumber))"

        for (index, button) in buttons.enumerated() {
            let owner = state.aux[index]
            let faceUp = owner != 0 || flipped.contains(index)
            button.setTitle(faceUp ? symbols[state.board[index] - 1] : "❓", for: .normal)
            if owner == 0 {
                button.backgroundColor = flipped.contains(index) ? UIColor(white: 0.3, alpha: 1) : darkCell
            } else {
                let color: UIColor = owner == myNumber ? green : .systemOrange
                button.backgroundColor = color.withAlphaComponent(0.35)
            }
        }
        super.refresh()
    }

    override func statusText() -> String {
        if state.winner == 0 && !moveSent && state.turn == myNumber {
            return "Your turn. Flip two cards."
        }
        return super.statusText()
    }

    @objc private func cardTapped(_ sender: UIButton) {
        let index = sender.tag
        guard isMyTurn, flipped.count < 2, !flipped.contains(index), state.aux[index] == 0 else { return }
        flipped.append(index)
        refresh()

        if flipped.count == 2 {
            let first = flipped[0]
            let second = flipped[1]
            // Let both cards stay face up for a moment, then send the turn.
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
                guard let self = self else { return }
                var next = self.state
                _ = next.memoryFlip(first, second)
                self.flipped = []
                self.commit(next)
            }
        }
    }
}

// MARK: - Mancala

final class MancalaViewController: BaseGameViewController {

    private var pitButtons: [Int: UIButton] = [:]
    private let myStoreLabel = UILabel()
    private let theirStoreLabel = UILabel()

    private var bottomPits: [Int] { return myNumber == 1 ? [0, 1, 2, 3, 4, 5] : [7, 8, 9, 10, 11, 12] }
    private var topPits: [Int] { return myNumber == 1 ? [12, 11, 10, 9, 8, 7] : [5, 4, 3, 2, 1, 0] }
    private var myStore: Int { return myNumber == 1 ? 6 : 13 }
    private var theirStore: Int { return myNumber == 1 ? 13 : 6 }

    override func buildUI() {
        func styleStore(_ label: UILabel) {
            label.font = .systemFont(ofSize: 28, weight: .bold)
            label.textColor = .white
            label.textAlignment = .center
            label.backgroundColor = UIColor(white: 0.12, alpha: 1)
            label.layer.cornerRadius = 14
            label.clipsToBounds = true
            label.widthAnchor.constraint(equalToConstant: 56).isActive = true
        }
        styleStore(myStoreLabel)
        styleStore(theirStoreLabel)

        func makeRow(_ pits: [Int]) -> UIStackView {
            let row = UIStackView()
            row.axis = .horizontal
            row.distribution = .fillEqually
            row.spacing = 6
            for pit in pits {
                let button = UIButton(type: .system)
                button.tag = pit
                button.titleLabel?.font = .systemFont(ofSize: 24, weight: .bold)
                button.layer.cornerRadius = 12
                button.addTarget(self, action: #selector(pitTapped(_:)), for: .touchUpInside)
                pitButtons[pit] = button
                row.addArrangedSubview(button)
            }
            return row
        }

        let pitsStack = UIStackView(arrangedSubviews: [makeRow(topPits), makeRow(bottomPits)])
        pitsStack.axis = .vertical
        pitsStack.distribution = .fillEqually
        pitsStack.spacing = 6

        let board = UIStackView(arrangedSubviews: [theirStoreLabel, pitsStack, myStoreLabel])
        board.axis = .horizontal
        board.spacing = 8
        board.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(board)

        let hint = UILabel()
        hint.text = "Tap one of your pits (bottom row) to sow its seeds. Land the last seed in your store (right) to go again. Land in an empty pit of yours to capture the seeds across."
        hint.font = .systemFont(ofSize: 14)
        hint.textColor = UIColor(white: 0.65, alpha: 1)
        hint.numberOfLines = 0
        hint.textAlignment = .center
        hint.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(hint)

        NSLayoutConstraint.activate([
            board.topAnchor.constraint(equalTo: content.topAnchor, constant: 8),
            board.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            board.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            board.heightAnchor.constraint(equalToConstant: 170),

            hint.topAnchor.constraint(equalTo: board.bottomAnchor, constant: 20),
            hint.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            hint.trailingAnchor.constraint(equalTo: content.trailingAnchor)
        ])
    }

    override func refresh() {
        for (pit, button) in pitButtons {
            let seeds = state.board[pit]
            button.setTitle("\(seeds)", for: .normal)
            let mine = bottomPits.contains(pit)
            let playable = isMyTurn && mine && seeds > 0
            button.setTitleColor(mine ? .white : UIColor(white: 0.75, alpha: 1), for: .normal)
            button.backgroundColor = mine ? green.withAlphaComponent(playable ? 0.55 : 0.2) : darkCell
        }
        myStoreLabel.text = "\(state.board[myStore])"
        theirStoreLabel.text = "\(state.board[theirStore])"
        super.refresh()
    }

    override func statusText() -> String {
        if state.winner != 0 {
            let mine = state.board[myStore]
            let theirs = state.board[theirStore]
            return super.statusText() + "\n\(mine) to \(theirs)"
        }
        return super.statusText()
    }

    @objc private func pitTapped(_ sender: UIButton) {
        guard isMyTurn, bottomPits.contains(sender.tag) else { return }
        var next = state
        guard next.sow(pit: sender.tag) else { return }
        commit(next)
    }
}
