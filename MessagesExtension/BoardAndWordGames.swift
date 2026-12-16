import UIKit
import Messages

// MARK: - Cup Pong

final class CupPongViewController: BaseGameViewController {

    private let court = FlickView()
    private let ball = UILabel()
    private let infoLabel = UILabel()
    private let resultLabel = UILabel()
    private let hintLabel = UILabel()
    private var cupViews: [UIView] = []

    private var throwsTaken = 0
    private var hits: [Int] = []
    private var flying = false

    /// Their cups are the ones you aim at.
    private var targetOffset: Int { return (2 - myNumber) * 10 }
    private var ownOffset: Int { return (myNumber - 1) * 10 }

    private var ballStart: CGPoint {
        return CGPoint(x: court.bounds.midX, y: court.bounds.height - 55)
    }

    override func buildUI() {
        infoLabel.font = .systemFont(ofSize: 18, weight: .medium)
        infoLabel.textColor = .white
        infoLabel.textAlignment = .center
        infoLabel.numberOfLines = 0

        resultLabel.font = .systemFont(ofSize: 24, weight: .bold)
        resultLabel.textColor = .white
        resultLabel.textAlignment = .center
        resultLabel.text = " "

        hintLabel.text = "Flick the ball up the table to land it in a cup. A harder flick goes farther, and a sideways flick curves it. 2 throws a turn. Clear all their cups to win."
        hintLabel.font = .systemFont(ofSize: 13)
        hintLabel.textColor = UIColor(white: 1, alpha: 0.75)
        hintLabel.numberOfLines = 0
        hintLabel.textAlignment = .center

        court.backgroundColor = UIColor(red: 0.45, green: 0.28, blue: 0.15, alpha: 1)
        court.layer.cornerRadius = 20
        court.clipsToBounds = true
        court.onFlick = { [weak self] start, end, time in self?.flicked(from: start, to: end, time: time) }

        for _ in 0..<10 {
            let cup = UIView(frame: CGRect(x: 0, y: 0, width: 46, height: 46))
            cup.backgroundColor = .systemRed
            cup.layer.cornerRadius = 23
            cup.layer.borderWidth = 4
            cup.layer.borderColor = UIColor.white.cgColor
            cup.isUserInteractionEnabled = false
            court.addSubview(cup)
            cupViews.append(cup)
        }

        ball.text = "⚪️"
        ball.font = .systemFont(ofSize: 44)
        ball.textAlignment = .center
        ball.isUserInteractionEnabled = false
        court.addSubview(ball)

        let labels = UIStackView(arrangedSubviews: [infoLabel, resultLabel])
        labels.axis = .vertical
        labels.spacing = 4
        [labels, court, hintLabel].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            content.addSubview($0)
        }

        NSLayoutConstraint.activate([
            labels.topAnchor.constraint(equalTo: content.topAnchor),
            labels.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            labels.trailingAnchor.constraint(equalTo: content.trailingAnchor),

            court.topAnchor.constraint(equalTo: labels.bottomAnchor, constant: 8),
            court.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            court.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            court.bottomAnchor.constraint(equalTo: hintLabel.topAnchor, constant: -8),

            hintLabel.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            hintLabel.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            hintLabel.bottomAnchor.constraint(equalTo: content.bottomAnchor)
        ])
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard court.bounds.width > 0 else { return }
        for (index, cup) in cupViews.enumerated() { cup.center = cupCenter(index) }
        if !flying {
            ball.bounds = CGRect(x: 0, y: 0, width: 60, height: 60)
            ball.center = ballStart
        }
    }

    /// Ten cups in a triangle: 4, 3, 2 and then 1.
    private func cupCenter(_ index: Int) -> CGPoint {
        let counts = [4, 3, 2, 1]
        var remaining = index
        var row = 0
        while row < counts.count - 1 && remaining >= counts[row] {
            remaining -= counts[row]
            row += 1
        }
        let count = counts[row]
        let x = court.bounds.midX + (CGFloat(remaining) - CGFloat(count - 1) / 2) * 58
        let y = 50 + CGFloat(row) * 52
        return CGPoint(x: x, y: y)
    }

    private func standing(_ index: Int) -> Bool {
        return state.board[targetOffset + index] == 1 && !hits.contains(index)
    }

    override func refresh() {
        let playing = isMyTurn
        ball.isHidden = !playing
        hintLabel.isHidden = !playing
        for (index, cup) in cupViews.enumerated() { cup.isHidden = !standing(index) }

        let theirs = (0..<10).filter { standing($0) }.count
        let mine = (0..<10).filter { state.board[ownOffset + $0] == 1 }.count
        if playing {
            infoLabel.text = "Throw \(min(throwsTaken + 1, 2)) of 2  •  Their cups \(theirs)  •  Yours \(mine)"
        } else if state.winner != 0 || moveSent {
            infoLabel.text = "Their cups \(theirs)  •  Yours \(mine)"
        } else {
            infoLabel.text = "Your friend is throwing…"
        }
        super.refresh()
    }

    private func flicked(from start: CGPoint, to end: CGPoint, time: TimeInterval) {
        guard isMyTurn, !flying, throwsTaken < 2 else { return }
        let dx = end.x - start.x
        let dy = end.y - start.y
        guard dy < -40 else { return }

        let height = court.bounds.height
        let origin = ballStart
        let ratio = dx / -dy
        let speed = (-dy / CGFloat(time)) / height
        let landingY = max(origin.y - speed * height * 0.22, 10)
        let landingX = origin.x + ratio * (origin.y - landingY)
        let landing = CGPoint(x: min(max(landingX, 10), court.bounds.width - 10), y: landingY)

        var hitCup: Int?
        for index in 0..<10 where standing(index) {
            let center = cupCenter(index)
            if hypot(landing.x - center.x, landing.y - center.y) < 27 {
                hitCup = index
                break
            }
        }

        throwsTaken += 1
        animateThrow(to: landing) { [weak self] in
            guard let self = self else { return }
            if let cup = hitCup {
                self.hits.append(cup)
                self.resultLabel.text = "Splash! 🥤"
            } else {
                self.resultLabel.text = "Miss"
            }
            let allGone = (0..<10).allSatisfy { !self.standing($0) }
            if self.throwsTaken >= 2 || allGone {
                var next = self.state
                next.endCupTurn(hitCups: self.hits)
                self.commit(next)
            } else {
                self.refresh()
            }
        }
    }

    private func animateThrow(to target: CGPoint, completion: @escaping () -> Void) {
        flying = true
        let start = ball.center
        let steps = 12

        UIView.animateKeyframes(withDuration: 0.7, delay: 0, options: [.calculationModeLinear], animations: {
            for step in 1...steps {
                let t = CGFloat(step) / CGFloat(steps)
                let x = start.x + (target.x - start.x) * t
                let y = start.y + (target.y - start.y) * t - sin(t * .pi) * 80
                let scale = 1 - 0.4 * t
                UIView.addKeyframe(withRelativeStartTime: Double(step - 1) / Double(steps),
                                   relativeDuration: 1.0 / Double(steps)) {
                    self.ball.center = CGPoint(x: x, y: y)
                    self.ball.transform = CGAffineTransform(scaleX: scale, y: scale)
                }
            }
        }, completion: { [weak self] _ in
            guard let self = self else { return }
            self.ball.transform = .identity
            self.ball.center = self.ballStart
            self.flying = false
            completion()
        })
    }
}

// MARK: - Chess

final class ChessViewController: BaseGameViewController {

    private let grid = UIStackView()
    private var buttons: [UIButton] = []
    private var selected: Int?

    private let lightSquare = UIColor(red: 0.93, green: 0.85, blue: 0.7, alpha: 1)
    private let darkSquare = UIColor(red: 0.55, green: 0.4, blue: 0.28, alpha: 1)
    private let glyphs = ["", "♟\u{FE0E}", "♞\u{FE0E}", "♝\u{FE0E}", "♜\u{FE0E}", "♛\u{FE0E}", "♚\u{FE0E}"]

    /// Black plays from the top, so black sees the board turned around.
    private func stateIndex(_ display: Int) -> Int {
        return myNumber == 2 ? 63 - display : display
    }

    override func buildUI() {
        grid.axis = .vertical
        grid.distribution = .fillEqually
        grid.spacing = 0
        grid.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(grid)

        for row in 0..<8 {
            let rowStack = UIStackView()
            rowStack.axis = .horizontal
            rowStack.distribution = .fillEqually
            rowStack.spacing = 0
            for col in 0..<8 {
                let button = UIButton(type: .system)
                button.tag = row * 8 + col
                button.titleLabel?.font = .systemFont(ofSize: 34, weight: .regular)
                button.titleLabel?.layer.shadowColor = UIColor.black.cgColor
                button.titleLabel?.layer.shadowOpacity = 0.9
                button.titleLabel?.layer.shadowRadius = 1.5
                button.titleLabel?.layer.shadowOffset = .zero
                button.titleLabel?.layer.masksToBounds = false
                button.addTarget(self, action: #selector(squareTapped(_:)), for: .touchUpInside)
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
            grid.widthAnchor.constraint(equalTo: grid.heightAnchor),
            grid.bottomAnchor.constraint(lessThanOrEqualTo: content.bottomAnchor),
            fillWidth
        ])
    }

    override func refresh() {
        let legal = isMyTurn ? state.chessLegalMoves(for: state.turn) : []
        let targets = Set(legal.filter { $0.from == selected }.map { $0.to })

        for (displayIndex, button) in buttons.enumerated() {
            let index = stateIndex(displayIndex)
            let row = displayIndex / 8
            let col = displayIndex % 8
            var color = (row + col) % 2 == 1 ? darkSquare : lightSquare
            if index == selected {
                color = green.withAlphaComponent(0.8)
            } else if targets.contains(index) {
                color = UIColor.systemGreen.withAlphaComponent(0.6)
            }
            button.backgroundColor = color

            let piece = state.board[index]
            if piece == 0 {
                button.setTitle(targets.contains(index) ? "•" : "", for: .normal)
                button.setTitleColor(UIColor(white: 0, alpha: 0.5), for: .normal)
            } else {
                button.setTitle(glyphs[GameState.chessType(piece)], for: .normal)
                button.setTitleColor(GameState.chessColor(piece) == 1 ? .white : UIColor(white: 0.08, alpha: 1),
                                     for: .normal)
            }
        }
        super.refresh()
    }

    override func statusText() -> String {
        if state.winner == 0 && !moveSent && state.turn == myNumber {
            let side = myNumber == 1 ? "white" : "black"
            return state.chessInCheckNow ? "Check! You're \(side)." : "Your turn. You're \(side)."
        }
        if state.winner == 3 { return "Stalemate. It's a draw!" }
        if state.winner != 0 {
            return state.winner == myNumber ? "Checkmate! You win! 🎉" : "Checkmate. Your friend won."
        }
        return super.statusText()
    }

    @objc private func squareTapped(_ sender: UIButton) {
        guard isMyTurn else { return }
        let index = stateIndex(sender.tag)
        let legal = state.chessLegalMoves(for: state.turn)

        if let from = selected, legal.contains(where: { $0.from == from && $0.to == index }) {
            var next = state
            guard next.chessMove(from: from, to: index) else { return }
            selected = nil
            commit(next)
            return
        }

        selected = legal.contains(where: { $0.from == index }) ? index : nil
        refresh()
    }
}

// MARK: - Sea Battle

final class SeaGridView: UIView {

    var fleet: [Int] = []           // 1 where there is a ship
    var shots: [Int] = []           // 0 not fired at, 1 miss, 2 hit
    var showShips = false
    var onTap: ((Int) -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func draw(_ rect: CGRect) {
        let cell = bounds.width / 8
        guard fleet.count == 64, shots.count == 64 else { return }

        for index in 0..<64 {
            let row = index / 8
            let col = index % 8
            let square = CGRect(x: CGFloat(col) * cell, y: CGFloat(row) * cell, width: cell, height: cell).insetBy(dx: 1, dy: 1)

            let ship = fleet[index] == 1
            if ship && showShips {
                UIColor(white: 0.6, alpha: 1).setFill()
            } else {
                UIColor(red: 0.15, green: 0.45, blue: 0.75, alpha: 1).setFill()
            }
            UIBezierPath(roundedRect: square, cornerRadius: 4).fill()

            switch shots[index] {
            case 1:
                UIColor.white.setFill()
                UIBezierPath(ovalIn: square.insetBy(dx: cell * 0.35, dy: cell * 0.35)).fill()
            case 2:
                UIColor.systemRed.setFill()
                UIBezierPath(ovalIn: square.insetBy(dx: cell * 0.2, dy: cell * 0.2)).fill()
                UIColor.systemOrange.setFill()
                UIBezierPath(ovalIn: square.insetBy(dx: cell * 0.33, dy: cell * 0.33)).fill()
            default:
                break
            }
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let onTap = onTap, let touch = touches.first else { return }
        let point = touch.location(in: self)
        let cell = bounds.width / 8
        let col = Int(point.x / cell)
        let row = Int(point.y / cell)
        guard (0..<8).contains(col), (0..<8).contains(row) else { return }
        onTap(row * 8 + col)
    }
}

final class SeaBattleViewController: BaseGameViewController {

    private let enemyGrid = SeaGridView()
    private let ownGrid = SeaGridView()
    private let enemyTitle = UILabel()
    private let ownTitle = UILabel()

    private var enemyOffset: Int { return (2 - myNumber) * 64 }
    private var ownOffset: Int { return (myNumber - 1) * 64 }

    override func buildUI() {
        for label in [enemyTitle, ownTitle] {
            label.font = .systemFont(ofSize: 15, weight: .semibold)
            label.textColor = .white
            label.textAlignment = .center
        }
        enemyTitle.text = "Enemy waters"
        ownTitle.text = "Your fleet"

        enemyGrid.onTap = { [weak self] cell in self?.fireTapped(cell) }
        [enemyGrid, ownGrid].forEach { $0.translatesAutoresizingMaskIntoConstraints = false }
        ownGrid.showShips = true

        let stack = UIStackView(arrangedSubviews: [enemyTitle, enemyGrid, ownTitle, ownGrid])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(stack)

        let enemyWidth = enemyGrid.widthAnchor.constraint(equalTo: content.widthAnchor)
        enemyWidth.priority = .defaultHigh
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: content.topAnchor),
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor),

            enemyGrid.widthAnchor.constraint(lessThanOrEqualToConstant: 330),
            enemyGrid.heightAnchor.constraint(equalTo: enemyGrid.widthAnchor),
            enemyWidth,
            ownGrid.widthAnchor.constraint(equalToConstant: 140),
            ownGrid.heightAnchor.constraint(equalTo: ownGrid.widthAnchor)
        ])
    }

    override func refresh() {
        let enemyRange = enemyOffset..<(enemyOffset + 64)
        let ownRange = ownOffset..<(ownOffset + 64)
        enemyGrid.fleet = Array(state.board[enemyRange])
        enemyGrid.shots = Array(state.aux[enemyRange])
        enemyGrid.showShips = state.winner != 0
        ownGrid.fleet = Array(state.board[ownRange])
        ownGrid.shots = Array(state.aux[ownRange])
        enemyGrid.setNeedsDisplay()
        ownGrid.setNeedsDisplay()
        super.refresh()
    }

    override func statusText() -> String {
        if state.winner == 0 && !moveSent && state.turn == myNumber {
            return "Your turn. Tap a square to fire. A hit lets you fire again!"
        }
        if state.winner != 0 {
            return state.winner == myNumber ? "You sank their whole fleet! 🎉" : "Your fleet was sunk."
        }
        return super.statusText()
    }

    private func fireTapped(_ cell: Int) {
        guard isMyTurn else { return }
        var next = state
        guard next.fire(at: cell) else { return }
        commit(next)
    }
}

// MARK: - Word Hunt

final class WordGridView: UIView {

    var letters: [Int] = [] { didSet { setNeedsDisplay() } }
    var path: [Int] = [] { didSet { setNeedsDisplay() } }
    var enabled = false
    var onStart: (() -> Void)?
    var onPathChanged: (([Int]) -> Void)?
    var onWord: (([Int]) -> Void)?

    private var cell: CGFloat { return bounds.width / 4 }

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func draw(_ rect: CGRect) {
        guard letters.count == 16 else { return }
        let size = cell

        for index in 0..<16 {
            let row = index / 4
            let col = index % 4
            let square = CGRect(x: CGFloat(col) * size, y: CGFloat(row) * size, width: size, height: size).insetBy(dx: 4, dy: 4)
            let active = path.contains(index)
            (active ? UIColor(red: 0.35, green: 0.8, blue: 0.4, alpha: 1) : UIColor(red: 0.95, green: 0.88, blue: 0.72, alpha: 1)).setFill()
            UIBezierPath(roundedRect: square, cornerRadius: 12).fill()

            let attributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: size * 0.5, weight: .heavy),
                .foregroundColor: UIColor(white: 0.15, alpha: 1)
            ]
            let text = GameState.letter(letters[index]) as NSString
            let textSize = text.size(withAttributes: attributes)
            text.draw(at: CGPoint(x: square.midX - textSize.width / 2, y: square.midY - textSize.height / 2),
                      withAttributes: attributes)
        }

        if path.count > 1 {
            let line = UIBezierPath()
            for (position, index) in path.enumerated() {
                let point = CGPoint(x: (CGFloat(index % 4) + 0.5) * size, y: (CGFloat(index / 4) + 0.5) * size)
                if position == 0 { line.move(to: point) } else { line.addLine(to: point) }
            }
            line.lineWidth = 10
            line.lineCapStyle = .round
            line.lineJoinStyle = .round
            UIColor(red: 0.1, green: 0.5, blue: 0.2, alpha: 0.6).setStroke()
            line.stroke()
        }
    }

    private func handle(_ touch: UITouch) {
        let point = touch.location(in: self)
        let size = cell
        let col = Int(point.x / size)
        let row = Int(point.y / size)
        guard (0..<4).contains(col), (0..<4).contains(row) else { return }

        // Only count the middle of a tile so diagonal swipes don't clip the corners.
        let centerX = (CGFloat(col) + 0.5) * size
        let centerY = (CGFloat(row) + 0.5) * size
        guard hypot(point.x - centerX, point.y - centerY) < size * 0.38 else { return }

        let index = row * 4 + col
        if let last = path.last {
            if index == last { return }
            if path.count >= 2 && index == path[path.count - 2] {
                path.removeLast()
                onPathChanged?(path)
                return
            }
            let lastRow = last / 4
            let lastCol = last % 4
            guard abs(lastRow - row) <= 1, abs(lastCol - col) <= 1, !path.contains(index) else { return }
        }
        path.append(index)
        onPathChanged?(path)
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard enabled, let touch = touches.first else { return }
        onStart?()
        path = []
        handle(touch)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard enabled, let touch = touches.first else { return }
        handle(touch)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard enabled else { return }
        let finished = path
        path = []
        onPathChanged?([])
        onWord?(finished)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        path = []
        onPathChanged?([])
    }
}

final class WordHuntViewController: SkillGameViewController {

    private let infoLabel = UILabel()
    private let wordLabel = UILabel()
    private let resultLabel = UILabel()
    private let grid = WordGridView()
    private let foundLabel = UILabel()

    private let gameLength: Double = 80
    private var playStart: CFTimeInterval?
    private var found: [String] = []
    private var total = 0
    private var ended = false

    override func buildUI() {
        infoLabel.font = .systemFont(ofSize: 18, weight: .medium)
        infoLabel.textColor = .white
        infoLabel.textAlignment = .center
        infoLabel.numberOfLines = 0

        wordLabel.font = .systemFont(ofSize: 28, weight: .heavy)
        wordLabel.textColor = .white
        wordLabel.textAlignment = .center
        wordLabel.text = " "

        resultLabel.font = .systemFont(ofSize: 16, weight: .semibold)
        resultLabel.textColor = UIColor(white: 1, alpha: 0.85)
        resultLabel.textAlignment = .center
        resultLabel.text = "Swipe through touching letters to spell a word"

        foundLabel.font = .systemFont(ofSize: 14)
        foundLabel.textColor = UIColor(white: 1, alpha: 0.8)
        foundLabel.numberOfLines = 0
        foundLabel.textAlignment = .center

        grid.letters = state.board
        grid.onStart = { [weak self] in self?.startIfNeeded() }
        grid.onPathChanged = { [weak self] path in
            guard let self = self else { return }
            self.wordLabel.text = path.isEmpty ? " " : self.word(for: path)
        }
        grid.onWord = { [weak self] path in self?.submit(path) }

        let labels = UIStackView(arrangedSubviews: [infoLabel, wordLabel, resultLabel])
        labels.axis = .vertical
        labels.spacing = 4
        [labels, grid, foundLabel].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            content.addSubview($0)
        }

        let fillWidth = grid.widthAnchor.constraint(equalTo: content.widthAnchor)
        fillWidth.priority = .defaultHigh
        NSLayoutConstraint.activate([
            labels.topAnchor.constraint(equalTo: content.topAnchor),
            labels.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            labels.trailingAnchor.constraint(equalTo: content.trailingAnchor),

            grid.topAnchor.constraint(equalTo: labels.bottomAnchor, constant: 12),
            grid.centerXAnchor.constraint(equalTo: content.centerXAnchor),
            grid.widthAnchor.constraint(lessThanOrEqualToConstant: 380),
            grid.heightAnchor.constraint(equalTo: grid.widthAnchor),
            fillWidth,

            foundLabel.topAnchor.constraint(equalTo: grid.bottomAnchor, constant: 12),
            foundLabel.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            foundLabel.trailingAnchor.constraint(equalTo: content.trailingAnchor)
        ])
    }

    private func word(for path: [Int]) -> String {
        return path.map { GameState.letter(state.board[$0]) }.joined()
    }

    private func startIfNeeded() {
        if playStart == nil { playStart = CACurrentMediaTime() }
    }

    private func submit(_ path: [Int]) {
        let word = self.word(for: path)
        guard !ended, word.count >= 3 else { return }

        if found.contains(word) {
            resultLabel.text = "\(word) was already found"
        } else if WordRules.isRealWord(word) {
            let points = WordRules.points(forLength: word.count)
            found.append(word)
            total += points
            resultLabel.text = "\(word)  +\(points)"
            foundLabel.text = found.joined(separator: "  ")
        } else {
            resultLabel.text = "\(word) isn't a word"
        }
    }

    override func tick(_ time: CFTimeInterval) {
        guard let start = playStart, !ended else { return }
        let left = gameLength - (CACurrentMediaTime() - start)
        let beat = myNumber == 2 ? "  •  Beat \(state.aux[0])!" : ""
        infoLabel.text = "⏱ \(Int(ceil(max(left, 0))))s  •  Score \(total)\(beat)"
        if left <= 0 {
            ended = true
            grid.enabled = false
            finish(score: total)
        }
    }

    override func refresh() {
        let playing = isMyTurn && !ended
        grid.enabled = playing

        if !isMyTurn {
            if state.winner != 0 || moveSent {
                infoLabel.text = scoreSummary(mine: state.aux[myNumber - 1])
            } else {
                infoLabel.text = "Your friend is playing…"
            }
        } else if playStart == nil {
            let beat = myNumber == 2 ? "  •  Beat \(state.aux[0])!" : ""
            infoLabel.text = "\(Int(gameLength))s  •  Swipe to start!\(beat)"
        }
        super.refresh()
    }
}

// MARK: - Anagrams

final class AnagramsViewController: SkillGameViewController {

    private let infoLabel = UILabel()
    private let wordLabel = UILabel()
    private let resultLabel = UILabel()
    private let foundLabel = UILabel()
    private var tiles: [UIButton] = []
    private var controls: [UIButton] = []

    private let gameLength: Double = 80
    private var playStart: CFTimeInterval?
    private var order = [0, 1, 2, 3, 4, 5]      // which letter sits in each tile
    private var current: [Int] = []             // letters picked so far
    private var found: [String] = []
    private var total = 0
    private var ended = false

    override func buildUI() {
        infoLabel.font = .systemFont(ofSize: 18, weight: .medium)
        infoLabel.textColor = .white
        infoLabel.textAlignment = .center
        infoLabel.numberOfLines = 0

        wordLabel.font = .systemFont(ofSize: 34, weight: .heavy)
        wordLabel.textColor = .white
        wordLabel.textAlignment = .center
        wordLabel.text = " "

        resultLabel.font = .systemFont(ofSize: 16, weight: .semibold)
        resultLabel.textColor = UIColor(white: 1, alpha: 0.85)
        resultLabel.textAlignment = .center
        resultLabel.text = "Tap letters to spell words of 3 or more letters"

        foundLabel.font = .systemFont(ofSize: 14)
        foundLabel.textColor = UIColor(white: 1, alpha: 0.8)
        foundLabel.numberOfLines = 0
        foundLabel.textAlignment = .center

        let tileRow = UIStackView()
        tileRow.axis = .horizontal
        tileRow.distribution = .fillEqually
        tileRow.spacing = 8
        for position in 0..<6 {
            let button = makeButton("", size: 30)
            button.tag = position
            button.backgroundColor = UIColor(red: 0.95, green: 0.88, blue: 0.72, alpha: 1)
            button.setTitleColor(UIColor(white: 0.15, alpha: 1), for: .normal)
            button.heightAnchor.constraint(equalToConstant: 56).isActive = true
            button.addTarget(self, action: #selector(tileTapped(_:)), for: .touchUpInside)
            tiles.append(button)
            tileRow.addArrangedSubview(button)
        }

        let controlRow = UIStackView()
        controlRow.axis = .horizontal
        controlRow.distribution = .fillEqually
        controlRow.spacing = 8
        let actions: [(String, Selector)] = [("Shuffle", #selector(shuffleTapped)),
                                             ("Delete", #selector(deleteTapped)),
                                             ("Enter", #selector(enterTapped))]
        for (title, action) in actions {
            let button = makeButton(title, size: 18)
            button.heightAnchor.constraint(equalToConstant: 48).isActive = true
            button.addTarget(self, action: action, for: .touchUpInside)
            controls.append(button)
            controlRow.addArrangedSubview(button)
        }

        let stack = UIStackView(arrangedSubviews: [infoLabel, wordLabel, resultLabel, tileRow, controlRow, foundLabel])
        stack.axis = .vertical
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: content.topAnchor),
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor)
        ])
    }

    private func letter(at position: Int) -> String {
        return GameState.letter(state.board[order[position]])
    }

    private func updateTiles() {
        for (position, button) in tiles.enumerated() {
            button.setTitle(letter(at: position), for: .normal)
            button.alpha = (isMyTurn && !ended && !current.contains(order[position])) ? 1 : 0.35
        }
        let playing = isMyTurn && !ended
        for button in controls { button.alpha = playing ? 1 : 0.35 }
        wordLabel.text = current.isEmpty ? " " : current.map { GameState.letter(state.board[$0]) }.joined()
    }

    private func startIfNeeded() {
        if playStart == nil { playStart = CACurrentMediaTime() }
    }

    @objc private func tileTapped(_ sender: UIButton) {
        guard isMyTurn, !ended else { return }
        let letterIndex = order[sender.tag]
        guard !current.contains(letterIndex) else { return }
        startIfNeeded()
        current.append(letterIndex)
        updateTiles()
    }

    @objc private func shuffleTapped() {
        guard isMyTurn, !ended else { return }
        order.shuffle()
        current = []
        updateTiles()
    }

    @objc private func deleteTapped() {
        guard isMyTurn, !ended, !current.isEmpty else { return }
        current.removeLast()
        updateTiles()
    }

    @objc private func enterTapped() {
        guard isMyTurn, !ended else { return }
        let word = current.map { GameState.letter(state.board[$0]) }.joined()
        current = []
        updateTiles()
        guard word.count >= 3 else {
            resultLabel.text = "Words need at least 3 letters"
            return
        }
        if found.contains(word) {
            resultLabel.text = "\(word) was already found"
        } else if WordRules.isRealWord(word) {
            let points = WordRules.points(forLength: word.count)
            found.append(word)
            total += points
            resultLabel.text = "\(word)  +\(points)"
            foundLabel.text = found.joined(separator: "  ")
        } else {
            resultLabel.text = "\(word) isn't a word"
        }
    }

    override func tick(_ time: CFTimeInterval) {
        guard let start = playStart, !ended else { return }
        let left = gameLength - (CACurrentMediaTime() - start)
        let beat = myNumber == 2 ? "  •  Beat \(state.aux[0])!" : ""
        infoLabel.text = "⏱ \(Int(ceil(max(left, 0))))s  •  Score \(total)\(beat)"
        if left <= 0 {
            ended = true
            current = []
            updateTiles()
            finish(score: total)
        }
    }

    override func refresh() {
        if !isMyTurn {
            if state.winner != 0 || moveSent {
                infoLabel.text = scoreSummary(mine: state.aux[myNumber - 1])
            } else {
                infoLabel.text = "Your friend is playing…"
            }
        } else if playStart == nil {
            let beat = myNumber == 2 ? "  •  Beat \(state.aux[0])!" : ""
            infoLabel.text = "\(Int(gameLength))s  •  Tap a letter to start!\(beat)"
        }
        updateTiles()
        super.refresh()
    }
}
