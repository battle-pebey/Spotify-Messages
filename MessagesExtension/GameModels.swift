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
    case checkers = "chk"
    case dotsBoxes = "dab"
    case darts = "drt"
    case basketball = "bsk"
    case filler = "fil"
    case archery = "arc"
    case eightBall = "8bl"
    case miniGolf = "mgf"
    case cupPong = "cpg"
    case chess = "chs"
    case seaBattle = "sea"
    case wordHunt = "wdh"
    case anagrams = "ana"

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
        case .checkers: return "Checkers"
        case .dotsBoxes: return "Dots and Boxes"
        case .darts: return "Darts"
        case .basketball: return "Basketball"
        case .filler: return "Filler"
        case .archery: return "Archery"
        case .eightBall: return "8 Ball"
        case .miniGolf: return "Mini Golf"
        case .cupPong: return "Cup Pong"
        case .chess: return "Chess"
        case .seaBattle: return "Sea Battle"
        case .wordHunt: return "Word Hunt"
        case .anagrams: return "Anagrams"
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
        case .checkers: return "Jump your friend's pieces"
        case .dotsBoxes: return "Draw lines and close the most boxes"
        case .darts: return "Aim and throw 3 darts on a real dartboard"
        case .basketball: return "Flick the ball, score as many as you can in 30 seconds"
        case .filler: return "Grow your color and take over the board"
        case .archery: return "Aim through the wind, 5 arrows"
        case .eightBall: return "Pot your group, then sink the 8"
        case .miniGolf: return "3 holes, fewest strokes wins"
        case .cupPong: return "Flick balls into your friend's cups"
        case .chess: return "Checkmate your friend's king"
        case .seaBattle: return "Find and sink their fleet"
        case .wordHunt: return "Swipe letters to make words"
        case .anagrams: return "Make words from 6 letters"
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
        case .checkers: return "checkerboard.rectangle"
        case .dotsBoxes: return "square.grid.3x3"
        case .darts: return "target"
        case .basketball: return "basketball.fill"
        case .filler: return "paintpalette.fill"
        case .archery: return "scope"
        case .eightBall: return "8.circle.fill"
        case .miniGolf: return "flag.fill"
        case .cupPong: return "cup.and.saucer.fill"
        case .chess: return "crown.fill"
        case .seaBattle: return "water.waves"
        case .wordHunt: return "textformat.abc"
        case .anagrams: return "textformat"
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
        case .checkers: return "👑"
        case .dotsBoxes: return "🔲"
        case .darts: return "🎯"
        case .basketball: return "🏀"
        case .filler: return "🎨"
        case .archery: return "🏹"
        case .eightBall: return "🎱"
        case .miniGolf: return "⛳️"
        case .cupPong: return "🥤"
        case .chess: return "♟️"
        case .seaBattle: return "🚢"
        case .wordHunt: return "🔤"
        case .anagrams: return "🔠"
        }
    }

    /// Each game has its own color, like the tiles in a game picker.
    var themeColor: UIColor {
        func c(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> UIColor {
            return UIColor(red: r, green: g, blue: b, alpha: 1)
        }
        switch self {
        case .ticTacToe: return c(0.13, 0.45, 0.5)
        case .connectFour: return c(0.12, 0.25, 0.6)
        case .gomoku: return c(0.5, 0.35, 0.2)
        case .reversi: return c(0.08, 0.4, 0.22)
        case .rockPaperScissors: return c(0.45, 0.22, 0.6)
        case .sticks: return c(0.45, 0.3, 0.18)
        case .pig: return c(0.8, 0.35, 0.5)
        case .memory: return c(0.85, 0.45, 0.1)
        case .mancala: return c(0.5, 0.25, 0.15)
        case .checkers: return c(0.6, 0.15, 0.15)
        case .dotsBoxes: return c(0.15, 0.2, 0.45)
        case .darts: return c(0.1, 0.35, 0.2)
        case .basketball: return c(0.85, 0.4, 0.1)
        case .filler: return c(0.25, 0.25, 0.6)
        case .archery: return c(0.2, 0.45, 0.15)
        case .eightBall: return c(0.05, 0.35, 0.25)
        case .miniGolf: return c(0.2, 0.55, 0.25)
        case .cupPong: return c(0.7, 0.15, 0.15)
        case .chess: return c(0.35, 0.25, 0.15)
        case .seaBattle: return c(0.1, 0.3, 0.55)
        case .wordHunt: return c(0.8, 0.55, 0.1)
        case .anagrams: return c(0.55, 0.3, 0.65)
        }
    }

    /// Games where each person plays alone and the scores are compared at the end.
    var isScoreAttack: Bool {
        switch self {
        case .darts, .basketball, .archery, .miniGolf, .wordHunt, .anagrams: return true
        default: return false
        }
    }

    /// Games played by tapping squares on a board.
    var isGrid: Bool {
        switch self {
        case .ticTacToe, .connectFour, .gomoku, .reversi, .checkers, .filler: return true
        default: return false
        }
    }

    var rows: Int {
        switch self {
        case .ticTacToe: return 3
        case .connectFour: return 6
        case .gomoku: return 9
        case .reversi: return 8
        case .checkers: return 8
        case .filler: return 8
        default: return 0
        }
    }

    var cols: Int {
        switch self {
        case .ticTacToe: return 3
        case .connectFour: return 7
        case .gomoku: return 9
        case .reversi: return 8
        case .checkers: return 8
        case .filler: return 7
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
        case .dotsBoxes: return 40
        case .eightBall: return 32
        case .chess: return 64
        case .seaBattle: return 128
        case .wordHunt: return 16
        case .anagrams: return 6
        case .cupPong: return 20
        default: return rows * cols
        }
    }

    var auxCount: Int {
        switch self {
        case .memory: return 16
        case .checkers: return 1
        case .dotsBoxes: return 16
        case .darts, .basketball, .archery, .miniGolf, .wordHunt, .anagrams: return 2
        case .eightBall: return 2
        case .chess: return 7
        case .seaBattle: return 128
        case .filler: return 56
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
        case .checkers:
            for row in 0..<8 {
                for col in 0..<8 where (row + col) % 2 == 1 {
                    if row < 3 { board[row * 8 + col] = 2 }
                    if row > 4 { board[row * 8 + col] = 1 }
                }
            }
        case .filler:
            repeat {
                board = (0..<56).map { _ in Int.random(in: 1...6) }
            } while board[49] == board[6]
            aux[49] = 1                     // player 1 starts bottom left
            aux[6] = 2                      // player 2 starts top right
        case .eightBall:
            board = GameState.newPoolBoard()
        case .chess:
            board = GameState.chessStartBoard()
        case .seaBattle:
            board = GameState.randomFleet() + GameState.randomFleet()
        case .wordHunt:
            board = GameState.randomLetters()
        case .anagrams:
            board = GameState.randomAnagramLetters()
        case .cupPong:
            board = Array(repeating: 1, count: 20)
        default:
            break
        }

        var state = GameState(kind: kind, board: board, aux: aux, creator: creator, turn: 1, winner: 0)
        if kind == .filler {
            state.absorb(1)
            state.absorb(2)
        }
        return state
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

    // MARK: Checkers
    // board: 0 empty, 1 and 2 are men, 3 and 4 are kings. aux[0]: a piece that has to keep jumping.

    struct CheckersMove {
        let from: Int
        let to: Int
        let captured: Int?
    }

    static func checkersOwner(_ value: Int) -> Int {
        if value == 1 || value == 3 { return 1 }
        if value == 2 || value == 4 { return 2 }
        return 0
    }

    private func checkersDirections(for value: Int) -> [(Int, Int)] {
        var directions: [(Int, Int)] = []
        let king = value > 2
        let player = GameState.checkersOwner(value)
        if king || player == 1 { directions += [(-1, -1), (-1, 1)] }
        if king || player == 2 { directions += [(1, -1), (1, 1)] }
        return directions
    }

    func checkersSteps(from index: Int) -> [CheckersMove] {
        guard board.indices.contains(index), board[index] != 0 else { return [] }
        let row = index / 8
        let col = index % 8
        var moves: [CheckersMove] = []
        for (dr, dc) in checkersDirections(for: board[index]) {
            let r = row + dr
            let c = col + dc
            if r >= 0 && r < 8 && c >= 0 && c < 8 && board[r * 8 + c] == 0 {
                moves.append(CheckersMove(from: index, to: r * 8 + c, captured: nil))
            }
        }
        return moves
    }

    func checkersJumps(from index: Int) -> [CheckersMove] {
        guard board.indices.contains(index), board[index] != 0 else { return [] }
        let player = GameState.checkersOwner(board[index])
        let row = index / 8
        let col = index % 8
        var moves: [CheckersMove] = []
        for (dr, dc) in checkersDirections(for: board[index]) {
            let r1 = row + dr
            let c1 = col + dc
            let r2 = row + dr * 2
            let c2 = col + dc * 2
            guard r2 >= 0 && r2 < 8 && c2 >= 0 && c2 < 8 else { continue }
            let middle = board[r1 * 8 + c1]
            if middle != 0 && GameState.checkersOwner(middle) != player && board[r2 * 8 + c2] == 0 {
                moves.append(CheckersMove(from: index, to: r2 * 8 + c2, captured: r1 * 8 + c1))
            }
        }
        return moves
    }

    /// Every move the current player may make. Jumps are required when there are any.
    func checkersLegalMoves() -> [CheckersMove] {
        let chain = aux[0]
        let pieces: [Int] = chain != 0 ? [chain] : board.indices.filter { GameState.checkersOwner(board[$0]) == turn }
        var jumps: [CheckersMove] = []
        var steps: [CheckersMove] = []
        for piece in pieces {
            jumps += checkersJumps(from: piece)
            steps += checkersSteps(from: piece)
        }
        if !jumps.isEmpty { return jumps }
        return chain != 0 ? [] : steps
    }

    mutating func checkersMove(from: Int, to: Int) -> Bool {
        guard kind == .checkers, winner == 0,
              let move = checkersLegalMoves().first(where: { $0.from == from && $0.to == to }) else { return false }

        let value = board[from]
        board[from] = 0
        board[to] = value
        if let captured = move.captured { board[captured] = 0 }

        var promoted = false
        if value == 1 && to / 8 == 0 { board[to] = 3; promoted = true }
        if value == 2 && to / 8 == 7 { board[to] = 4; promoted = true }

        if move.captured != nil && !promoted && !checkersJumps(from: to).isEmpty {
            aux[0] = to                     // the same piece must keep jumping
            return true
        }

        aux[0] = 0
        turn = other
        if checkersLegalMoves().isEmpty {
            winner = other                  // the other player can't move, so the one who just moved wins
        }
        return true
    }

    // MARK: Dots and Boxes
    // board: 40 lines (0...19 across, 20...39 down) with who drew them. aux: who closed each of the 16 boxes.

    static func boxEdges(_ box: Int) -> [Int] {
        let row = box / 4
        let col = box % 4
        return [row * 4 + col, (row + 1) * 4 + col, 20 + row * 5 + col, 20 + row * 5 + col + 1]
    }

    mutating func drawEdge(_ edge: Int) -> Bool {
        guard kind == .dotsBoxes, winner == 0, board.indices.contains(edge), board[edge] == 0 else { return false }
        board[edge] = turn

        var claimed = 0
        for box in 0..<16 where aux[box] == 0 {
            if GameState.boxEdges(box).allSatisfy({ board[$0] != 0 }) {
                aux[box] = turn
                claimed += 1
            }
        }

        if !aux.contains(0) {
            let ones = aux.filter { $0 == 1 }.count
            let twos = aux.filter { $0 == 2 }.count
            winner = ones == twos ? 3 : (ones > twos ? 1 : 2)
        } else if claimed == 0 {
            turn = other                    // closing a box means you go again
        }
        return true
    }

    // MARK: Darts and Basketball (each person plays alone, then the scores are compared)
    // aux: [score 1, score 2]

    mutating func submitScore(_ score: Int) -> Bool {
        guard kind.isScoreAttack, winner == 0 else { return false }
        if turn == 1 {
            aux[0] = score
            turn = 2
        } else {
            aux[1] = score
            let firstIsBetter = kind == .miniGolf ? aux[0] < aux[1] : aux[0] > aux[1]
            winner = aux[0] == aux[1] ? 3 : (firstIsBetter ? 1 : 2)
        }
        return true
    }

    // MARK: Filler
    // board: a color 1...6 in each of 56 cells (7 across, 8 down). aux: who owns each cell.

    static let fillerColors: [UIColor] = [.systemRed, .systemOrange, .systemYellow, .systemGreen, .systemBlue, .systemPurple]

    func fillerColor(of player: Int) -> Int {
        if let index = aux.firstIndex(of: player) { return board[index] }
        return 0
    }

    /// Claims every cell touching the player's area that already has the same color.
    mutating func absorb(_ player: Int) {
        var changed = true
        while changed {
            changed = false
            for index in board.indices where aux[index] == player {
                let row = index / 7
                let col = index % 7
                for (dr, dc) in [(-1, 0), (1, 0), (0, -1), (0, 1)] {
                    let r = row + dr
                    let c = col + dc
                    guard r >= 0 && r < 8 && c >= 0 && c < 7 else { continue }
                    let neighbor = r * 7 + c
                    if aux[neighbor] == 0 && board[neighbor] == board[index] {
                        aux[neighbor] = player
                        changed = true
                    }
                }
            }
        }
    }

    mutating func fill(color: Int) -> Bool {
        guard kind == .filler, winner == 0, (1...6).contains(color),
              color != fillerColor(of: 1), color != fillerColor(of: 2) else { return false }

        for index in board.indices where aux[index] == turn { board[index] = color }
        absorb(turn)

        let mine = aux.filter { $0 == turn }.count
        let free = aux.filter { $0 == 0 }.count
        let theirs = 56 - mine - free
        if mine > 28 {
            winner = turn
        } else if theirs > 28 {
            winner = other
        } else if free == 0 {
            winner = 3
        } else {
            turn = other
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
            case .checkers: UIColor(red: 0.93, green: 0.85, blue: 0.7, alpha: 1).setFill()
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

                    case .checkers:
                        if (row + col) % 2 == 1 {
                            UIColor(red: 0.45, green: 0.3, blue: 0.2, alpha: 1).setFill()
                            UIBezierPath(rect: rect.insetBy(dx: -3, dy: -3)).fill()
                        }
                        if value != 0 {
                            (GameState.checkersOwner(value) == 1 ? UIColor.systemRed : UIColor.white).setFill()
                            UIBezierPath(ovalIn: rect.insetBy(dx: 2, dy: 2)).fill()
                            if value > 2 {
                                UIColor.systemYellow.setFill()
                                UIBezierPath(ovalIn: rect.insetBy(dx: rect.width * 0.3, dy: rect.height * 0.3)).fill()
                            }
                        }

                    case .filler:
                        GameState.fillerColors[max(value, 1) - 1].setFill()
                        UIBezierPath(rect: rect.insetBy(dx: -2, dy: -2)).fill()
                        if aux[row * cols + col] != 0 {
                            (aux[row * cols + col] == 1 ? UIColor.white : UIColor.black).setFill()
                            UIBezierPath(ovalIn: rect.insetBy(dx: rect.width * 0.35, dy: rect.height * 0.35)).fill()
                        }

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
        case .dotsBoxes: return "Boxes \(aux.filter { $0 == 1 }.count) - \(aux.filter { $0 == 2 }.count)"
        case .darts, .basketball, .archery, .miniGolf, .wordHunt, .anagrams: return winner == 0 ? "Beat the score!" : "Score \(aux[0]) - \(aux[1])"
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
