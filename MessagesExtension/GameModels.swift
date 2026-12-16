import UIKit
import Messages

enum GameKind: String, CaseIterable {
    case ticTacToe = "ttt"
    case connectFour = "c4"

    var title: String {
        switch self {
        case .ticTacToe: return "Tic-Tac-Toe"
        case .connectFour: return "Connect Four"
        }
    }

    var subtitle: String {
        switch self {
        case .ticTacToe: return "Get three in a row"
        case .connectFour: return "Drop discs and line up four"
        }
    }

    var symbolName: String {
        switch self {
        case .ticTacToe: return "xmark.circle"
        case .connectFour: return "circle.grid.3x3.fill"
        }
    }

    var rows: Int { return self == .ticTacToe ? 3 : 6 }
    var cols: Int { return self == .ticTacToe ? 3 : 7 }
    var needed: Int { return self == .ticTacToe ? 3 : 4 }
}

/// The whole game, small enough to travel inside a message's link.
/// Cells: 0 empty, 1 = the person who started the game, 2 = their friend.
struct GameState {
    var kind: GameKind
    var board: [Int]
    var creator: String
    var turn: Int       // whose move is next: 1 or 2
    var winner: Int     // 0 playing, 1 or 2 won, 3 draw

    var rows: Int { return kind.rows }
    var cols: Int { return kind.cols }

    init(kind: GameKind, board: [Int], creator: String, turn: Int, winner: Int) {
        self.kind = kind
        self.board = board
        self.creator = creator
        self.turn = turn
        self.winner = winner
    }

    static func new(kind: GameKind, creator: String) -> GameState {
        return GameState(kind: kind,
                         board: Array(repeating: 0, count: kind.rows * kind.cols),
                         creator: creator, turn: 1, winner: 0)
    }

    // MARK: Moves

    /// Tic-Tac-Toe move. Returns false if the move isn't allowed.
    mutating func play(index: Int) -> Bool {
        guard kind == .ticTacToe, winner == 0, board.indices.contains(index), board[index] == 0 else { return false }
        board[index] = turn
        finishTurn()
        return true
    }

    /// Connect Four move: the disc falls to the lowest empty spot. Returns false if the column is full.
    mutating func drop(column: Int) -> Bool {
        guard kind == .connectFour, winner == 0, (0..<cols).contains(column) else { return false }
        var row = rows - 1
        while row >= 0 {
            if board[row * cols + column] == 0 {
                board[row * cols + column] = turn
                finishTurn()
                return true
            }
            row -= 1
        }
        return false
    }

    private mutating func finishTurn() {
        winner = computeWinner()
        if winner == 0 { turn = (turn == 1) ? 2 : 1 }
    }

    private func cell(_ row: Int, _ col: Int) -> Int {
        return board[row * cols + col]
    }

    private func computeWinner() -> Int {
        let directions: [(Int, Int)] = [(0, 1), (1, 0), (1, 1), (1, -1)]
        for row in 0..<rows {
            for col in 0..<cols {
                let player = cell(row, col)
                if player == 0 { continue }
                for (dr, dc) in directions {
                    var count = 1
                    while count < kind.needed {
                        let r = row + dr * count
                        let c = col + dc * count
                        if r < 0 || r >= rows || c < 0 || c >= cols || cell(r, c) != player { break }
                        count += 1
                    }
                    if count == kind.needed { return player }
                }
            }
        }
        return board.contains(0) ? 0 : 3
    }

    // MARK: Message encoding

    var url: URL {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "messages.game"
        components.path = "/play"
        components.queryItems = [
            URLQueryItem(name: "g", value: kind.rawValue),
            URLQueryItem(name: "b", value: board.map { String($0) }.joined()),
            URLQueryItem(name: "c", value: creator),
            URLQueryItem(name: "t", value: String(turn)),
            URLQueryItem(name: "w", value: String(winner))
        ]
        return components.url!
    }

    init?(url: URL) {
        guard let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems else { return nil }
        func value(_ name: String) -> String? {
            return items.first(where: { $0.name == name })?.value
        }
        guard let g = value("g"), let kind = GameKind(rawValue: g),
              let b = value("b"), let creator = value("c"),
              let turn = Int(value("t") ?? ""), let winner = Int(value("w") ?? "") else { return nil }

        let cells = b.compactMap { Int(String($0)) }
        guard cells.count == kind.rows * kind.cols, (1...2).contains(turn), (0...3).contains(winner) else { return nil }

        self.init(kind: kind, board: cells, creator: creator, turn: turn, winner: winner)
    }

    /// The bubble that shows up in the chat. Reuses the session so the old bubble updates.
    func makeMessage(session: MSSession?) -> MSMessage {
        let message = MSMessage(session: session ?? MSSession())

        let layout = MSMessageTemplateLayout()
        layout.caption = kind.title
        switch winner {
        case 0: layout.subcaption = "Your turn! Tap to play"
        case 3: layout.subcaption = "It's a draw! Tap to see"
        default: layout.subcaption = "Game over! Tap to see"
        }
        layout.image = renderImage()
        message.layout = layout
        message.url = url
        message.summaryText = "\(kind.title) move"
        return message
    }

    func renderImage() -> UIImage {
        let width: CGFloat = 300
        let size = CGSize(width: width, height: width * CGFloat(rows) / CGFloat(cols))
        let cellWidth = size.width / CGFloat(cols)
        let cellHeight = size.height / CGFloat(rows)

        return UIGraphicsImageRenderer(size: size).image { context in
            UIColor(white: 0.1, alpha: 1).setFill()
            context.fill(CGRect(origin: .zero, size: size))

            for row in 0..<rows {
                for col in 0..<cols {
                    let value = board[row * cols + col]
                    let rect = CGRect(x: CGFloat(col) * cellWidth, y: CGFloat(row) * cellHeight,
                                      width: cellWidth, height: cellHeight).insetBy(dx: 4, dy: 4)

                    switch kind {
                    case .connectFour:
                        let color: UIColor = value == 1 ? .systemRed : (value == 2 ? .systemYellow : UIColor(white: 0.22, alpha: 1))
                        color.setFill()
                        UIBezierPath(ovalIn: rect).fill()

                    case .ticTacToe:
                        UIColor(white: 0.2, alpha: 1).setFill()
                        UIBezierPath(roundedRect: rect, cornerRadius: 10).fill()
                        if value != 0 {
                            let text = value == 1 ? "X" : "O"
                            let attributes: [NSAttributedString.Key: Any] = [
                                .font: UIFont.systemFont(ofSize: rect.height * 0.65, weight: .bold),
                                .foregroundColor: value == 1 ? UIColor.systemRed : UIColor.systemCyan
                            ]
                            let textSize = (text as NSString).size(withAttributes: attributes)
                            let point = CGPoint(x: rect.midX - textSize.width / 2, y: rect.midY - textSize.height / 2)
                            (text as NSString).draw(at: point, withAttributes: attributes)
                        }
                    }
                }
            }
        }
    }
}
