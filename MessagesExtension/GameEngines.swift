import UIKit

// MARK: - Setup helpers (8 Ball, Sea Battle, word games)

extension GameState {

    /// 8 Ball: 16 balls, x and y for each. The table is 2000 wide and 1000 tall. A ball with x = -1 is in a pocket.
    /// Ball 0 is the white cue ball, 1-7 are solids, 8 is the black ball, 9-15 are stripes.
    static func newPoolBoard() -> [Int] {
        var numbers = [1, 2, 3, 4, 5, 6, 7, 9, 10, 11, 12, 13, 14, 15].shuffled()
        var board = Array(repeating: 0, count: 32)
        board[0] = 500
        board[1] = 500
        for row in 0..<5 {
            for col in 0...row {
                let ball = (row == 2 && col == 1) ? 8 : numbers.removeLast()
                board[ball * 2] = 1450 + row * 44
                board[ball * 2 + 1] = 500 + col * 50 - row * 25
            }
        }
        return board
    }

    /// Sea Battle: an 8 by 8 grid with five ships (4, 3, 3, 2 and 2 squares). 1 is a ship square.
    static func randomFleet() -> [Int] {
        var grid = Array(repeating: 0, count: 64)
        for length in [4, 3, 3, 2, 2] {
            var placed = false
            while !placed {
                let horizontal = Bool.random()
                let row = Int.random(in: 0..<(horizontal ? 8 : 8 - length + 1))
                let col = Int.random(in: 0..<(horizontal ? 8 - length + 1 : 8))
                let cells = (0..<length).map { horizontal ? row * 8 + col + $0 : (row + $0) * 8 + col }
                if cells.allSatisfy({ grid[$0] == 0 }) {
                    for cell in cells { grid[cell] = 1 }
                    placed = true
                }
            }
        }
        return grid
    }

    /// Letters are stored as 1 (A) to 26 (Z).
    static func letter(_ value: Int) -> String {
        guard (1...26).contains(value) else { return "" }
        return String(UnicodeScalar(UInt8(value + 64)))
    }

    /// Word Hunt: 16 letters with enough vowels to make words.
    static func randomLetters() -> [Int] {
        let pool = Array("EEEEEEEEEEEEAAAAAAAAAIIIIIIIIIOOOOOOOONNNNNNRRRRRRTTTTTTLLLLSSSSUUUUDDDDGGGBBCCMMPPFFHHVVWWYYKJXZ")
        var letters: [Int] = []
        repeat {
            letters = (0..<16).map { _ in Int((pool.randomElement() ?? "E").asciiValue ?? 69) - 64 }
        } while letters.filter({ [1, 5, 9, 15, 21].contains($0) }).count < 4
        return letters
    }

    private static let anagramWords = [
        "planet", "garden", "silent", "orange", "candle", "winter", "castle", "flower", "market", "bridge",
        "monkey", "purple", "rocket", "pirate", "dragon", "animal", "button", "jungle", "puzzle", "school",
        "family", "friend", "summer", "yellow", "pocket", "guitar", "tunnel", "valley", "window", "wizard",
        "island", "mirror", "basket", "carpet", "kitten", "magnet", "helmet", "turkey", "cookie", "pepper"
    ]

    /// Anagrams: the letters of a real six-letter word, mixed up, so there is always at least one big answer.
    static func randomAnagramLetters() -> [Int] {
        let word = anagramWords.randomElement() ?? "planet"
        return word.uppercased().compactMap { $0.asciiValue }.map { Int($0) - 64 }.shuffled()
    }
}

// MARK: - Word rules

enum WordRules {

    static func isRealWord(_ word: String) -> Bool {
        guard word.count >= 3 else { return false }
        let checker = UITextChecker()
        let range = NSRange(location: 0, length: word.utf16.count)
        let misspelled = checker.rangeOfMisspelledWord(in: word.lowercased(), range: range,
                                                       startingAt: 0, wrap: false, language: "en_US")
        return misspelled.location == NSNotFound
    }

    static func points(forLength length: Int) -> Int {
        switch length {
        case ..<3: return 0
        case 3: return 100
        case 4: return 400
        case 5: return 800
        case 6: return 1400
        case 7: return 1800
        default: return 2200
        }
    }
}

// MARK: - Chess

extension GameState {

    /// Kinds: 0 normal, 1 castle short, 2 castle long, 3 en passant, 4 pawn double step.
    struct ChessMove {
        let from: Int
        let to: Int
        let kind: Int
    }

    // Pieces: 1 pawn, 2 knight, 3 bishop, 4 rook, 5 queen, 6 king for white. Black is the same plus 6 (7 to 12).
    // Player 1 is white and starts at the bottom. aux: [white king moved, black king moved, white rook a moved,
    // white rook h moved, black rook a moved, black rook h moved, en passant square + 1].

    static func chessColor(_ piece: Int) -> Int {
        return piece == 0 ? 0 : (piece <= 6 ? 1 : 2)
    }

    static func chessType(_ piece: Int) -> Int {
        return piece == 0 ? 0 : ((piece - 1) % 6) + 1
    }

    static func chessStartBoard() -> [Int] {
        var board = Array(repeating: 0, count: 64)
        let back = [4, 2, 3, 5, 6, 3, 2, 4]
        for col in 0..<8 {
            board[col] = back[col] + 6
            board[8 + col] = 7
            board[48 + col] = 1
            board[56 + col] = back[col]
        }
        return board
    }

    static func chessAttacked(_ square: Int, by color: Int, board: [Int]) -> Bool {
        let row = square / 8
        let col = square % 8

        // Pawns: a white pawn that attacks this square sits one row below it.
        let pawnRow = color == 1 ? row + 1 : row - 1
        for dc in [-1, 1] {
            let c = col + dc
            if pawnRow >= 0 && pawnRow < 8 && c >= 0 && c < 8 {
                let piece = board[pawnRow * 8 + c]
                if piece != 0 && chessColor(piece) == color && chessType(piece) == 1 { return true }
            }
        }

        let knightJumps = [(-2, -1), (-2, 1), (-1, -2), (-1, 2), (1, -2), (1, 2), (2, -1), (2, 1)]
        for (dr, dc) in knightJumps {
            let r = row + dr
            let c = col + dc
            if r >= 0 && r < 8 && c >= 0 && c < 8 {
                let piece = board[r * 8 + c]
                if piece != 0 && chessColor(piece) == color && chessType(piece) == 2 { return true }
            }
        }

        for dr in -1...1 {
            for dc in -1...1 where !(dr == 0 && dc == 0) {
                let r = row + dr
                let c = col + dc
                if r >= 0 && r < 8 && c >= 0 && c < 8 {
                    let piece = board[r * 8 + c]
                    if piece != 0 && chessColor(piece) == color && chessType(piece) == 6 { return true }
                }
            }
        }

        let straight = [(-1, 0), (1, 0), (0, -1), (0, 1)]
        let diagonal = [(-1, -1), (-1, 1), (1, -1), (1, 1)]
        let sliders: [([(Int, Int)], [Int])] = [(straight, [4, 5]), (diagonal, [3, 5])]
        for (directions, types) in sliders {
            for (dr, dc) in directions {
                var r = row + dr
                var c = col + dc
                while r >= 0 && r < 8 && c >= 0 && c < 8 {
                    let piece = board[r * 8 + c]
                    if piece != 0 {
                        if chessColor(piece) == color && types.contains(chessType(piece)) { return true }
                        break
                    }
                    r += dr
                    c += dc
                }
            }
        }
        return false
    }

    static func chessInCheck(_ color: Int, board: [Int]) -> Bool {
        guard let king = board.firstIndex(of: color == 1 ? 6 : 12) else { return false }
        return chessAttacked(king, by: 3 - color, board: board)
    }

    /// Every move the pieces can make, before checking whether the king is left in danger.
    func chessPseudoMoves(for color: Int) -> [ChessMove] {
        var moves: [ChessMove] = []

        for from in 0..<64 {
            let piece = board[from]
            guard piece != 0, GameState.chessColor(piece) == color else { continue }
            let row = from / 8
            let col = from % 8

            switch GameState.chessType(piece) {
            case 1:
                let direction = color == 1 ? -1 : 1
                let startRow = color == 1 ? 6 : 1
                let nextRow = row + direction
                guard nextRow >= 0 && nextRow < 8 else { break }
                if board[nextRow * 8 + col] == 0 {
                    moves.append(ChessMove(from: from, to: nextRow * 8 + col, kind: 0))
                    let twoRow = row + 2 * direction
                    if row == startRow && board[twoRow * 8 + col] == 0 {
                        moves.append(ChessMove(from: from, to: twoRow * 8 + col, kind: 4))
                    }
                }
                for dc in [-1, 1] {
                    let c = col + dc
                    guard c >= 0 && c < 8 else { continue }
                    let target = nextRow * 8 + c
                    let occupant = board[target]
                    if occupant != 0 && GameState.chessColor(occupant) != color {
                        moves.append(ChessMove(from: from, to: target, kind: 0))
                    } else if occupant == 0 && aux[6] == target + 1 {
                        moves.append(ChessMove(from: from, to: target, kind: 3))
                    }
                }

            case 2:
                let jumps = [(-2, -1), (-2, 1), (-1, -2), (-1, 2), (1, -2), (1, 2), (2, -1), (2, 1)]
                for (dr, dc) in jumps {
                    let r = row + dr
                    let c = col + dc
                    guard r >= 0 && r < 8 && c >= 0 && c < 8 else { continue }
                    let occupant = board[r * 8 + c]
                    if occupant == 0 || GameState.chessColor(occupant) != color {
                        moves.append(ChessMove(from: from, to: r * 8 + c, kind: 0))
                    }
                }

            case 3, 4, 5:
                let type = GameState.chessType(piece)
                var directions: [(Int, Int)] = []
                if type != 3 { directions += [(-1, 0), (1, 0), (0, -1), (0, 1)] }
                if type != 4 { directions += [(-1, -1), (-1, 1), (1, -1), (1, 1)] }
                for (dr, dc) in directions {
                    var r = row + dr
                    var c = col + dc
                    while r >= 0 && r < 8 && c >= 0 && c < 8 {
                        let occupant = board[r * 8 + c]
                        if occupant == 0 {
                            moves.append(ChessMove(from: from, to: r * 8 + c, kind: 0))
                        } else {
                            if GameState.chessColor(occupant) != color {
                                moves.append(ChessMove(from: from, to: r * 8 + c, kind: 0))
                            }
                            break
                        }
                        r += dr
                        c += dc
                    }
                }

            case 6:
                for dr in -1...1 {
                    for dc in -1...1 where !(dr == 0 && dc == 0) {
                        let r = row + dr
                        let c = col + dc
                        guard r >= 0 && r < 8 && c >= 0 && c < 8 else { continue }
                        let occupant = board[r * 8 + c]
                        if occupant == 0 || GameState.chessColor(occupant) != color {
                            moves.append(ChessMove(from: from, to: r * 8 + c, kind: 0))
                        }
                    }
                }
                moves += chessCastlingMoves(for: color, from: from)

            default:
                break
            }
        }
        return moves
    }

    private func chessCastlingMoves(for color: Int, from: Int) -> [ChessMove] {
        let home = color == 1 ? 7 : 0
        let kingSquare = home * 8 + 4
        let enemy = 3 - color
        guard from == kingSquare, aux[color - 1] == 0,
              !GameState.chessAttacked(kingSquare, by: enemy, board: board) else { return [] }

        let rook = color == 1 ? 4 : 10
        var moves: [ChessMove] = []

        let shortFlag = color == 1 ? 3 : 5
        if aux[shortFlag] == 0 && board[home * 8 + 7] == rook
            && board[kingSquare + 1] == 0 && board[kingSquare + 2] == 0
            && !GameState.chessAttacked(kingSquare + 1, by: enemy, board: board)
            && !GameState.chessAttacked(kingSquare + 2, by: enemy, board: board) {
            moves.append(ChessMove(from: from, to: kingSquare + 2, kind: 1))
        }

        let longFlag = color == 1 ? 2 : 4
        if aux[longFlag] == 0 && board[home * 8] == rook
            && board[kingSquare - 1] == 0 && board[kingSquare - 2] == 0 && board[kingSquare - 3] == 0
            && !GameState.chessAttacked(kingSquare - 1, by: enemy, board: board)
            && !GameState.chessAttacked(kingSquare - 2, by: enemy, board: board) {
            moves.append(ChessMove(from: from, to: kingSquare - 2, kind: 2))
        }
        return moves
    }

    static func chessApply(_ move: ChessMove, to board: [Int]) -> [Int] {
        var result = board
        let piece = result[move.from]
        result[move.from] = 0
        result[move.to] = piece

        switch move.kind {
        case 1:
            result[move.to - 1] = result[move.to + 1]
            result[move.to + 1] = 0
        case 2:
            result[move.to + 1] = result[move.to - 2]
            result[move.to - 2] = 0
        case 3:
            result[(move.from / 8) * 8 + move.to % 8] = 0
        default:
            break
        }

        // A pawn that reaches the far side becomes a queen.
        if chessType(piece) == 1 {
            let lastRow = chessColor(piece) == 1 ? 0 : 7
            if move.to / 8 == lastRow { result[move.to] = chessColor(piece) == 1 ? 5 : 11 }
        }
        return result
    }

    /// Moves that don't leave your own king in check.
    func chessLegalMoves(for color: Int) -> [ChessMove] {
        return chessPseudoMoves(for: color).filter { move in
            let after = GameState.chessApply(move, to: board)
            return !GameState.chessInCheck(color, board: after)
        }
    }

    var chessInCheckNow: Bool {
        return kind == .chess && GameState.chessInCheck(turn, board: board)
    }

    mutating func chessMove(from: Int, to: Int) -> Bool {
        guard kind == .chess, winner == 0,
              let move = chessLegalMoves(for: turn).first(where: { $0.from == from && $0.to == to }) else { return false }

        let piece = board[from]
        board = GameState.chessApply(move, to: board)

        if GameState.chessType(piece) == 6 { aux[turn - 1] = 1 }
        let corners: [(Int, Int)] = [(56, 2), (63, 3), (0, 4), (7, 5)]
        for (square, flag) in corners where from == square || to == square { aux[flag] = 1 }
        aux[6] = move.kind == 4 ? (from + to) / 2 + 1 : 0

        let next = other
        if chessLegalMoves(for: next).isEmpty {
            winner = GameState.chessInCheck(next, board: board) ? turn : 3
        } else {
            turn = next
        }
        return true
    }
}

// MARK: - Sea Battle and Cup Pong

extension GameState {

    /// Fire at a square of your friend's fleet. A hit lets you fire again; a miss passes the turn.
    /// board: your fleet (0-63) then theirs (64-127). aux: shots at each square (0 none, 1 miss, 2 hit).
    mutating func fire(at cell: Int) -> Bool {
        guard kind == .seaBattle, winner == 0, (0..<64).contains(cell) else { return false }
        let offset = (other - 1) * 64
        guard aux[offset + cell] == 0 else { return false }

        let hit = board[offset + cell] == 1
        aux[offset + cell] = hit ? 2 : 1

        let remaining = (0..<64).filter { board[offset + $0] == 1 && aux[offset + $0] != 2 }.count
        if remaining == 0 {
            winner = turn
        } else if !hit {
            turn = other
        }
        return true
    }

    /// Cup Pong: removes the cups that were hit this turn and passes the turn, or wins if all their cups are gone.
    /// board: player 1's cups (0-9) then player 2's (10-19). 1 means the cup is still standing.
    mutating func endCupTurn(hitCups: [Int]) {
        guard kind == .cupPong, winner == 0 else { return }
        let offset = (other - 1) * 10
        for cup in hitCups where (0..<10).contains(cup) { board[offset + cup] = 0 }
        if (0..<10).allSatisfy({ board[offset + $0] == 0 }) {
            winner = turn
        } else {
            turn = other
        }
    }
}
