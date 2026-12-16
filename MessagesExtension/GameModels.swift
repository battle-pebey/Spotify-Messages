import UIKit
import Messages

enum GameKind: String, CaseIterable {
    case ticTacToe = "ttt"
    case connectFour = "c4"
    case gomoku = "gmk"
    case reversi = "rev"
    case rockPaperScissors = "rps"
    case sticks = "stk"
    case pig = "pig"
    case memory = "mem"
    case mancala = "man"

    var title: String {
        switch self {
        case .ticTacToe: return "Tic-Tac-Toe"
        case .connectFour: return "Connect Four"
        case .gomoku: return "Five in a Row"
        case .reversi: return "Reversi"
        case .rockPaperScissors: return "Rock Paper Scissors"
        case .sticks: return "Sticks"
        case .pig: return "Pig"
        case .memory: return "Memory Match"
        case .mancala: return "Mancala"
        }
    }

    var subtitle: String {
        switch self {
        case .ticTacToe: return "Get three in a row"
        case .connectFour: return "Drop discs and line up four"
        case .gomoku: return "Line up five stones on a 9x9 board"
        case .reversi: return "Flip your friend's discs to your color"
        case .rockPaperScissors: return "First to win 2 rounds"
        case .sticks: return "Take 1 to 3 sticks. Don't take the last one!"
        case .pig: return "Roll the dice, race to 50 points"
        case .memory: return "Find the most matching pairs"
        case .mancala: return "Sow seeds and fill your store"
        }
    }

    var symbolName: String {
        switch self {
        case .ticTacToe: return "xmark.circle"
        case .connectFour: return "circle.grid.3x3.fill"
        case .gomoku: return "circle.grid.cross"
        case .reversi: return "circle.lefthalf.filled"
        case .rockPaperScissors: return "hand.raised.fill"
        case .sticks: return "line.3.horizontal"
        case .pig: return "die.face.5.fill"
        case .memory: return "square.grid.2x2.fill"
        case .mancala: return "circle.hexagongrid.fill"
        }
    }

    var emoji: String {
        switch self {
        case .ticTacToe: return "❌"
        case .connectFour: return "🔴"
        case .gomoku: return "⚫️"
        case .reversi: return "⚪️"
        case .rockPaperScissors: return "✊"
        case .sticks: return "🥢"
        case .pig: return "🎲"
        case .memory: return "🧠"
        case .mancala: return "🟤"
        }
    }

    /// Games played by tapping squares on a board.
    var isGrid: Bool {
        switch self {
        case .ticTacToe, .connectFour, .gomoku, .reversi: return true
        default: return false
        }
    }

    var rows: Int {
        switch self {
        case .ticTacToe: return 3
        case .connectFour: return 6
        case .gomoku: return 9
        case .reversi: return 8
        default: return 0
        }
    }

    var cols: Int {
        switch self {
        case .ticTacToe: return 3
        case .connectFour: return 7
        case .gomoku: return 9
        case .reversi: return 8
        default: return 0
        }
    }

    var needed: Int {
        switch self {
        case .ticTacToe: return 3
        case .connectFour: return 4
        case .gomoku: return 5
        default: return 0
        }
    }

    var boardCount: Int {
        switch self {
        case .memory: return 16
        case .mancala: return 14
        default: return rows * cols
        }
    }

    var auxCount: Int {
        switch self {
        case .memory: return 16
        case .rockPaperScissors: return 6
        case .sticks: return 1
        case .pig: return 2
        default: return 0
        }
    }
}

/// The whole game, small enough to travel inside a message's link.
/// Players: 1 = the person who started the game, 2 = their friend.
struct GameState {
    var kind: GameKind
    var board: [Int]
    var aux: [Int]
    var creator: String
    var turn: Int       // whose move is next: 1 or 2
    var winner: Int     // 0 playing, 1 or 2 won, 3 draw

    var rows: Int { return kind.rows }
    var cols: Int { return kind.cols }

    init(kind: GameKind, board: [Int], aux: [Int], creator: String, turn: Int, winner: Int) {
        self.kind = kind
        self.board = board
        self.aux = aux
        self.creator = creator
        self.turn = turn
        self.winner = winner
    }

    static func new(kind: GameKind, creator: String) -> GameState {
        var board = Array(repeating: 0, count: kind.boardCount)
        var aux = Array(repeating: 0, count: kind.auxCount)

        switch kind {
        case .reversi:
            board[27] = 2
            board[28] = 1
            board[35] = 1
            board[36] = 2
        case .rockPaperScissors:
            aux[5] = 1                      // round number
        case .sticks:
            aux[0] = 15
        case .memory:
            var cards = Array(1...8) + Array(1...8)
            cards.shuffle()
            board = cards
        case .mancala:
            board = [4, 4, 4, 4, 4, 4, 0, 4, 4, 4, 4, 4, 4, 0]
        default:
            break
        }
        return GameState(kind: kind, board: board, aux: aux, creator: creator, turn: 1, winner: 0)
    }

    var other: Int { return turn == 1 ? 2 : 1 }

    // MARK: Board games (Tic-Tac-Toe, Five in a Row, Reversi)

    /// Place a piece. Returns false if the move isn't allowed.
    mutating func play(index: Int) -> Bool {
        guard winner == 0, board.indices.contains(index), board[index] == 0 else { return false }

        switch kind {
        case .ticTacToe, .gomoku:
            board[index] = turn
            winner = lineWinner()
            if winner == 0 { turn = other }
            return true

        case .reversi:
            let flips = reversiFlips(index: index, player: turn)
            guard !flips.isEmpty else { return false }
            board[index] = turn
            for flip in flips { board[flip] = turn }
            finishReversiTurn()
            return true

        default:
            return false
        }
    }

    /// Connect Four: the disc falls to the lowest empty spot. Returns false if the column is full.
    mutating func drop(column: Int) -> Bool {
        guard kind == .connectFour, winner == 0, (0..<cols).contains(column) else { return false }
        var row = rows - 1
        while row >= 0 {
            if board[row * cols + column] == 0 {
                board[row * cols + column] = turn
                winner = lineWinner()
                if winner == 0 { turn = other }
                return true
            }
            row -= 1
        }
        return false
    }

    private func cell(_ row: Int, _ col: Int) -> Int {
        return board[row * cols + col]
    }

    private func lineWinner() -> Int {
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

    // MARK: Reversi

    /// The discs that would flip if `player` put a disc at `index`.
    func reversiFlips(index: Int, player: Int) -> [Int] {
        guard board[index] == 0 else { return [] }
        let row = index / 8
        let col = index % 8
        var result: [Int] = []

        for dr in -1...1 {
            for dc in -1...1 {
                if dr == 0 && dc == 0 { continue }
                var line: [Int] = []
                var r = row + dr
                var c = col + dc
                while r >= 0 && r < 8 && c >= 0 && c < 8 {
                    let value = board[r * 8 + c]
                    if value == 0 { break }
                    if value == player {
                        result += line
                        break
                    }
                    line.append(r * 8 + c)
                    r += dr
                    c += dc
                }
            }
        }
        return result
    }

    func reversiMoves(for player: Int) -> [Int] {
        return board.indices.filter { !reversiFlips(index: $0, player: player).isEmpty }
    }

    private mutating func finishReversiTurn() {
        let next = other
        if !reversiMoves(for: next).isEmpty {
            turn = next
        } else if reversiMoves(for: turn).isEmpty {
            let ones = board.filter { $0 == 1 }.count
            let twos = board.filter { $0 == 2 }.count
            winner = ones == twos ? 3 : (ones > twos ? 1 : 2)
        }
        // Otherwise the other player has no moves, so the same player goes again.
    }

    // MARK: Rock Paper Scissors
    // aux: [pending pick, score 1, score 2, last pick 1, last pick 2, round]

    static func beats(_ a: Int, _ b: Int) -> Bool {
        return (a == 1 && b == 3) || (a == 2 && b == 1) || (a == 3 && b == 2)
    }

    /// choice: 1 rock, 2 paper, 3 scissors.
    mutating func pick(_ choice: Int) -> Bool {
        guard kind == .rockPaperScissors, winner == 0, (1...3).contains(choice) else { return false }

        if turn == 1 {
            guard aux[0] == 0 else { return false }
            aux[0] = choice
            turn = 2
            return true
        }

        let first = aux[0]
        guard first != 0 else { return false }
        if GameState.beats(first, choice) {
            aux[1] += 1
        } else if GameState.beats(choice, first) {
            aux[2] += 1
        }
        aux[3] = first
        aux[4] = choice
        aux[0] = 0
        aux[5] += 1
        if aux[1] >= 2 {
            winner = 1
        } else if aux[2] >= 2 {
            winner = 2
        } else {
            turn = 1
        }
        return true
    }

    // MARK: Sticks (whoever takes the last stick loses)

    mutating func take(_ count: Int) -> Bool {
        guard kind == .sticks, winner == 0, (1...3).contains(count), count <= aux[0] else { return false }
        aux[0] -= count
        if aux[0] == 0 {
            winner = other
        } else {
            turn = other
        }
        return true
    }

    // MARK: Pig (first to 50)
    // aux: [score 1, score 2]

    mutating func endPigTurn(points: Int) {
        guard kind == .pig, winner == 0 else { return }
        aux[turn - 1] += points
        if aux[turn - 1] >= 50 {
            winner = turn
        } else {
            turn = other
        }
    }

    // MARK: Memory Match
    // board: card values 1...8 (two of each). aux: who matched each card (0 = not yet).

    mutating func memoryFlip(_ a: Int, _ b: Int) -> Bool {
        guard kind == .memory, winner == 0, a != b,
              board.indices.contains(a), board.indices.contains(b),
              aux[a] == 0, aux[b] == 0 else { return false }

        if board[a] == board[b] {
            aux[a] = turn
            aux[b] = turn
        }
        if !aux.contains(0) {
            let ones = aux.filter { $0 == 1 }.count
            let twos = aux.filter { $0 == 2 }.count
            winner = ones == twos ? 3 : (ones > twos ? 1 : 2)
        } else {
            turn = other
        }
        return true
    }

    func memoryPairs(for player: Int) -> Int {
        return aux.filter { $0 == player }.count / 2
    }

    // MARK: Mancala
    // board: 0...5 player 1 pits, 6 player 1 store, 7...12 player 2 pits, 13 player 2 store.

    mutating func sow(pit: Int) -> Bool {
        guard kind == .mancala, winner == 0 else { return false }
        let mine = turn == 1 ? 0...5 : 7...12
        guard mine.contains(pit), board[pit] > 0 else { return false }

        let myStore = turn == 1 ? 6 : 13
        let theirStore = turn == 1 ? 13 : 6

        var seeds = board[pit]
        board[pit] = 0
        var index = pit
        while seeds > 0 {
            index = (index + 1) % 14
            if index == theirStore { continue }
            board[index] += 1
            seeds -= 1
        }

        if index != myStore {
            // Landing in an empty pit on your side captures the seeds opposite.
            if mine.contains(index) && board[index] == 1 && board[12 - index] > 0 {
                board[myStore] += board[12 - index] + 1
                board[index] = 0
                board[12 - index] = 0
            }
            turn = other
        }
        // Landing in your own store means you go again.

        let sideOneEmpty = board[0...5].allSatisfy { $0 == 0 }
        let sideTwoEmpty = board[7...12].allSatisfy { $0 == 0 }
        if sideOneEmpty || sideTwoEmpty {
            board[6] += board[0...5].reduce(0, +)
            board[13] += board[7...12].reduce(0, +)
            for k in 0...5 { board[k] = 0 }
            for k in 7...12 { board[k] = 0 }
            winner = board[6] == board[13] ? 3 : (board[6] > board[13] ? 1 : 2)
        }
        return true
    }

    // MARK: Message encoding

    var url: URL {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "messages.game"
        components.path = "/play"
        components.queryItems = [
            URLQueryItem(name: "g", value: kind.rawValue),
            URLQueryItem(name: "b", value: board.map { String($0) }.joined(separator: ",")),
            URLQueryItem(name: "a", value: aux.map { String($0) }.joined(separator: ",")),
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
        func numbers(_ text: String?) -> [Int] {
            return (text ?? "").split(separator: ",").compactMap { Int($0) }
        }
        guard let g = value("g"), let kind = GameKind(rawValue: g),
              let creator = value("c"),
              let turn = Int(value("t") ?? ""), let winner = Int(value("w") ?? "") else { return nil }

        let board = numbers(value("b"))
        let aux = numbers(value("a"))
        guard board.count == kind.boardCount, aux.count == kind.auxCount,
              (1...2).contains(turn), (0...3).contains(winner) else { return nil }

        self.init(kind: kind, board: board, aux: aux, creator: creator, turn: turn, winner: winner)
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

    // MARK: Bubble pictures

    func renderImage() -> UIImage {
        return kind.isGrid ? renderBoardImage() : renderCardImage()
    }

    private func renderBoardImage() -> UIImage {
        let width: CGFloat = 300
        let size = CGSize(width: width, height: width * CGFloat(rows) / CGFloat(cols))
        let cellWidth = size.width / CGFloat(cols)
        let cellHeight = size.height / CGFloat(rows)

        return UIGraphicsImageRenderer(size: size).image { context in
            switch kind {
            case .gomoku: UIColor(red: 0.76, green: 0.6, blue: 0.42, alpha: 1).setFill()
            case .reversi: UIColor(red: 0.08, green: 0.4, blue: 0.2, alpha: 1).setFill()
            default: UIColor(white: 0.1, alpha: 1).setFill()
            }
            context.fill(CGRect(origin: .zero, size: size))

            for row in 0..<rows {
                for col in 0..<cols {
                    let value = board[row * cols + col]
                    let rect = CGRect(x: CGFloat(col) * cellWidth, y: CGFloat(row) * cellHeight,
                                      width: cellWidth, height: cellHeight).insetBy(dx: 3, dy: 3)

                    switch kind {
                    case .connectFour:
                        let color: UIColor = value == 1 ? .systemRed : (value == 2 ? .systemYellow : UIColor(white: 0.22, alpha: 1))
                        color.setFill()
                        UIBezierPath(ovalIn: rect).fill()

                    case .gomoku, .reversi:
                        UIColor(white: 0, alpha: 0.18).setFill()
                        UIBezierPath(rect: rect).fill()
                        if value != 0 {
                            (value == 1 ? UIColor.black : UIColor.white).setFill()
                            UIBezierPath(ovalIn: rect.insetBy(dx: 2, dy: 2)).fill()
                        }

                    default:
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

    private var cardSummary: String {
        switch kind {
        case .rockPaperScissors: return "Round \(aux[5])  •  \(aux[1]) - \(aux[2])"
        case .sticks: return "\(aux[0]) sticks left"
        case .pig: return "Score \(aux[0]) - \(aux[1])"
        case .memory: return "Pairs \(memoryPairs(for: 1)) - \(memoryPairs(for: 2))"
        case .mancala: return "Stores \(board[6]) - \(board[13])"
        default: return ""
        }
    }

    private func renderCardImage() -> UIImage {
        let size = CGSize(width: 300, height: 200)
        return UIGraphicsImageRenderer(size: size).image { context in
            UIColor(red: 0.07, green: 0.07, blue: 0.07, alpha: 1).setFill()
            context.fill(CGRect(origin: .zero, size: size))

            let emojiAttributes: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 80)]
            let emojiSize = (kind.emoji as NSString).size(withAttributes: emojiAttributes)
            (kind.emoji as NSString).draw(at: CGPoint(x: (size.width - emojiSize.width) / 2, y: 14),
                                          withAttributes: emojiAttributes)

            let titleAttributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 24, weight: .bold),
                .foregroundColor: UIColor.white
            ]
            let titleSize = (kind.title as NSString).size(withAttributes: titleAttributes)
            (kind.title as NSString).draw(at: CGPoint(x: (size.width - titleSize.width) / 2, y: 118),
                                          withAttributes: titleAttributes)

            let summary = cardSummary
            if !summary.isEmpty {
                let summaryAttributes: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: 18, weight: .medium),
                    .foregroundColor: UIColor(red: 0.12, green: 0.84, blue: 0.38, alpha: 1)
                ]
                let summarySize = (summary as NSString).size(withAttributes: summaryAttributes)
                (summary as NSString).draw(at: CGPoint(x: (size.width - summarySize.width) / 2, y: 154),
                                           withAttributes: summaryAttributes)
            }
        }
    }
}
