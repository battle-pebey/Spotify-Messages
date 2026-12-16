import UIKit
import Messages

// MARK: - 8 Ball

struct PoolBall {
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat = 0
    var vy: CGFloat = 0
    var pocketed = false
}

/// The pool table. Everything is measured in table units: 2000 across and 1000 up and down.
final class PoolTableView: UIView {

    static let width: CGFloat = 2000
    static let height: CGFloat = 1000
    static let ballRadius: CGFloat = 25
    static let pockets: [CGPoint] = [
        CGPoint(x: 0, y: 0), CGPoint(x: 1000, y: 0), CGPoint(x: 2000, y: 0),
        CGPoint(x: 0, y: 1000), CGPoint(x: 1000, y: 1000), CGPoint(x: 2000, y: 1000)
    ]
    static let colors: [UIColor] = [
        .systemYellow, .systemBlue, .systemRed, .systemPurple,
        .systemOrange, .systemGreen, UIColor(red: 0.5, green: 0.1, blue: 0.1, alpha: 1), UIColor(white: 0.08, alpha: 1)
    ]

    static func pocketRadius(_ index: Int) -> CGFloat {
        return (index == 1 || index == 4) ? 50 : 62
    }

    var balls: [PoolBall] = []
    var interactive = false
    var cueInHand = false
    var onShoot: ((CGVector, CGFloat) -> Void)?
    var onMoveCue: ((CGPoint) -> Void)?

    private var aimPull: CGPoint?
    private var mode = 0                // 0 nothing, 1 aiming, 2 moving the cue ball

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: Touches

    private func tablePoint(_ touch: UITouch) -> CGPoint {
        let point = touch.location(in: self)
        let factor = PoolTableView.width / max(bounds.width, 1)
        return CGPoint(x: point.x * factor, y: point.y * factor)
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard interactive, let touch = touches.first, let cue = balls.first, !cue.pocketed else { return }
        let point = tablePoint(touch)
        if cueInHand && hypot(point.x - cue.x, point.y - cue.y) < 100 {
            mode = 2
            onMoveCue?(point)
        } else {
            mode = 1
            aimPull = point
            setNeedsDisplay()
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let point = tablePoint(touch)
        if mode == 2 {
            onMoveCue?(point)
        } else if mode == 1 {
            aimPull = point
            setNeedsDisplay()
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        if mode == 1, let pull = aimPull, let cue = balls.first {
            let dx = cue.x - pull.x
            let dy = cue.y - pull.y
            let length = hypot(dx, dy)
            if length > 30 {
                onShoot?(CGVector(dx: dx / length, dy: dy / length), min(length / 500, 1))
            }
        }
        mode = 0
        aimPull = nil
        setNeedsDisplay()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        mode = 0
        aimPull = nil
        setNeedsDisplay()
    }

    // MARK: Drawing

    override func draw(_ rect: CGRect) {
        let scale = bounds.width / PoolTableView.width

        UIColor(red: 0.05, green: 0.45, blue: 0.3, alpha: 1).setFill()
        UIRectFill(bounds)

        let rail = UIBezierPath(rect: bounds.insetBy(dx: 4, dy: 4))
        rail.lineWidth = 8
        UIColor(red: 0.4, green: 0.22, blue: 0.1, alpha: 1).setStroke()
        rail.stroke()

        UIColor.black.setFill()
        for (index, pocket) in PoolTableView.pockets.enumerated() {
            let radius = PoolTableView.pocketRadius(index) * scale * 0.95
            UIBezierPath(ovalIn: CGRect(x: pocket.x * scale - radius, y: pocket.y * scale - radius,
                                        width: radius * 2, height: radius * 2)).fill()
        }

        if let cue = balls.first, !cue.pocketed, let pull = aimPull {
            let dx = cue.x - pull.x
            let dy = cue.y - pull.y
            let length = max(hypot(dx, dy), 1)

            let guide = UIBezierPath()
            guide.move(to: CGPoint(x: cue.x * scale, y: cue.y * scale))
            guide.addLine(to: CGPoint(x: (cue.x + dx / length * 700) * scale, y: (cue.y + dy / length * 700) * scale))
            guide.lineWidth = 2
            guide.setLineDash([6, 6], count: 2, phase: 0)
            UIColor(white: 1, alpha: 0.8).setStroke()
            guide.stroke()

            let stick = UIBezierPath()
            stick.move(to: CGPoint(x: cue.x * scale, y: cue.y * scale))
            stick.addLine(to: CGPoint(x: pull.x * scale, y: pull.y * scale))
            stick.lineWidth = 4
            UIColor(red: 0.85, green: 0.65, blue: 0.35, alpha: 0.9).setStroke()
            stick.stroke()
        }

        for (index, ball) in balls.enumerated() where !ball.pocketed {
            drawBall(index: index, ball: ball, scale: scale)
        }
    }

    private func drawBall(index: Int, ball: PoolBall, scale: CGFloat) {
        let radius = PoolTableView.ballRadius * scale
        let rect = CGRect(x: ball.x * scale - radius, y: ball.y * scale - radius,
                          width: radius * 2, height: radius * 2)
        let path = UIBezierPath(ovalIn: rect)

        if index == 0 {
            UIColor.white.setFill()
            path.fill()
        } else {
            let color = PoolTableView.colors[(index - 1) % 8]
            if index > 8 {
                UIColor.white.setFill()
                path.fill()
                if let context = UIGraphicsGetCurrentContext() {
                    context.saveGState()
                    path.addClip()
                    color.setFill()
                    UIRectFill(CGRect(x: rect.minX, y: rect.midY - radius * 0.55, width: rect.width, height: radius * 1.1))
                    context.restoreGState()
                }
            } else {
                color.setFill()
                path.fill()
            }
            if radius > 6 {
                let attributes: [NSAttributedString.Key: Any] = [
                    .font: UIFont.boldSystemFont(ofSize: radius * 0.9),
                    .foregroundColor: index > 8 ? UIColor.black : UIColor.white
                ]
                let text = "\(index)" as NSString
                let size = text.size(withAttributes: attributes)
                text.draw(at: CGPoint(x: rect.midX - size.width / 2, y: rect.midY - size.height / 2),
                          withAttributes: attributes)
            }
        }
        UIColor(white: 0, alpha: 0.35).setStroke()
        path.lineWidth = 1
        path.stroke()
    }
}

final class PoolViewController: SkillGameViewController {

    private let legendLabel = UILabel()
    private let tableArea = UIView()
    private let table = PoolTableView()
    private let hintLabel = UILabel()

    private var balls: [PoolBall] = []
    private var simulating = false
    private var firstContact: Int?
    private var pocketedThisShot: [Int] = []

    override func buildUI() {
        legendLabel.font = .systemFont(ofSize: 15, weight: .medium)
        legendLabel.textColor = .white
        legendLabel.textAlignment = .center
        legendLabel.numberOfLines = 0
        legendLabel.translatesAutoresizingMaskIntoConstraints = false

        hintLabel.text = "Drag back from anywhere like a slingshot, then let go to shoot. Pull farther for more power. Pot your group (solids or stripes), then the 8 ball."
        hintLabel.font = .systemFont(ofSize: 13)
        hintLabel.textColor = UIColor(white: 1, alpha: 0.75)
        hintLabel.numberOfLines = 0
        hintLabel.textAlignment = .center
        hintLabel.translatesAutoresizingMaskIntoConstraints = false

        tableArea.translatesAutoresizingMaskIntoConstraints = false
        tableArea.addSubview(table)
        table.onShoot = { [weak self] direction, power in self?.shoot(direction: direction, power: power) }
        table.onMoveCue = { [weak self] point in self?.moveCue(to: point) }

        content.addSubview(legendLabel)
        content.addSubview(tableArea)
        content.addSubview(hintLabel)

        NSLayoutConstraint.activate([
            legendLabel.topAnchor.constraint(equalTo: content.topAnchor),
            legendLabel.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            legendLabel.trailingAnchor.constraint(equalTo: content.trailingAnchor),

            tableArea.topAnchor.constraint(equalTo: legendLabel.bottomAnchor, constant: 8),
            tableArea.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            tableArea.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            tableArea.bottomAnchor.constraint(equalTo: hintLabel.topAnchor, constant: -8),

            hintLabel.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            hintLabel.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            hintLabel.bottomAnchor.constraint(equalTo: content.bottomAnchor)
        ])
        loadBalls()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        layoutTable()
    }

    /// The table is turned on its side so it fits a phone held upright.
    private func layoutTable() {
        let area = tableArea.bounds
        guard area.width > 0, area.height > 0 else { return }
        let long = min(area.height, area.width * 2)
        table.transform = .identity
        table.bounds = CGRect(x: 0, y: 0, width: long, height: long / 2)
        table.center = CGPoint(x: area.midX, y: area.midY)
        table.transform = CGAffineTransform(rotationAngle: -.pi / 2)
        table.setNeedsDisplay()
    }

    private func loadBalls() {
        balls = (0..<16).map { index in
            let x = state.board[index * 2]
            let y = state.board[index * 2 + 1]
            return PoolBall(x: CGFloat(x), y: CGFloat(y), pocketed: x < 0)
        }
        table.balls = balls
        table.setNeedsDisplay()
    }

    // MARK: Groups

    private func group(of player: Int, in snapshot: GameState) -> Int {
        let first = snapshot.aux[0]
        if first == 0 { return 0 }
        return player == 1 ? first : 3 - first
    }

    private func remaining(group: Int, in snapshot: GameState) -> Int {
        let numbers = group == 1 ? Array(1...7) : Array(9...15)
        return numbers.filter { snapshot.board[$0 * 2] >= 0 }.count
    }

    // MARK: Playing

    private func moveCue(to point: CGPoint) {
        guard isMyTurn, !simulating, state.aux[1] == 1 else { return }
        let radius = PoolTableView.ballRadius
        let x = min(max(point.x, radius), PoolTableView.width - radius)
        let y = min(max(point.y, radius), PoolTableView.height - radius)
        for index in 1..<16 where !balls[index].pocketed {
            if hypot(balls[index].x - x, balls[index].y - y) < radius * 2 { return }
        }
        balls[0].x = x
        balls[0].y = y
        table.balls = balls
        table.setNeedsDisplay()
    }

    private func shoot(direction: CGVector, power: CGFloat) {
        guard isMyTurn, !simulating else { return }
        let speed = 8 + power * 34
        balls[0].vx = direction.dx * speed
        balls[0].vy = direction.dy * speed
        simulating = true
        firstContact = nil
        pocketedThisShot = []
        table.interactive = false
        table.cueInHand = false
    }

    override func tick(_ time: CFTimeInterval) {
        guard simulating else { return }
        stepFrame()
        table.balls = balls
        table.setNeedsDisplay()
        if balls.allSatisfy({ $0.pocketed || (abs($0.vx) < 0.0001 && abs($0.vy) < 0.0001) }) {
            finishShot()
        }
    }

    private func stepFrame() {
        let sub = 4
        let radius = PoolTableView.ballRadius
        let tableWidth = PoolTableView.width
        let tableHeight = PoolTableView.height

        for _ in 0..<sub {
            for i in balls.indices where !balls[i].pocketed {
                balls[i].x += balls[i].vx / CGFloat(sub)
                balls[i].y += balls[i].vy / CGFloat(sub)
                if balls[i].x < radius { balls[i].x = radius; balls[i].vx = abs(balls[i].vx) * 0.85 }
                if balls[i].x > tableWidth - radius { balls[i].x = tableWidth - radius; balls[i].vx = -abs(balls[i].vx) * 0.85 }
                if balls[i].y < radius { balls[i].y = radius; balls[i].vy = abs(balls[i].vy) * 0.85 }
                if balls[i].y > tableHeight - radius { balls[i].y = tableHeight - radius; balls[i].vy = -abs(balls[i].vy) * 0.85 }
            }

            for i in 0..<16 where !balls[i].pocketed {
                for j in (i + 1)..<16 where !balls[j].pocketed {
                    let dx = balls[j].x - balls[i].x
                    let dy = balls[j].y - balls[i].y
                    let distance = hypot(dx, dy)
                    guard distance < radius * 2 && distance > 0.001 else { continue }

                    let nx = dx / distance
                    let ny = dy / distance
                    let overlap = (radius * 2 - distance) / 2
                    balls[i].x -= nx * overlap
                    balls[i].y -= ny * overlap
                    balls[j].x += nx * overlap
                    balls[j].y += ny * overlap

                    let closing = (balls[i].vx - balls[j].vx) * nx + (balls[i].vy - balls[j].vy) * ny
                    if closing > 0 {
                        balls[i].vx -= closing * nx
                        balls[i].vy -= closing * ny
                        balls[j].vx += closing * nx
                        balls[j].vy += closing * ny
                        if firstContact == nil {
                            if i == 0 { firstContact = j } else if j == 0 { firstContact = i }
                        }
                    }
                }
            }

            for i in balls.indices where !balls[i].pocketed {
                for (index, pocket) in PoolTableView.pockets.enumerated() {
                    if hypot(balls[i].x - pocket.x, balls[i].y - pocket.y) < PoolTableView.pocketRadius(index) {
                        balls[i].pocketed = true
                        balls[i].vx = 0
                        balls[i].vy = 0
                        pocketedThisShot.append(i)
                        break
                    }
                }
            }
        }

        for i in balls.indices where !balls[i].pocketed {
            balls[i].vx *= 0.988
            balls[i].vy *= 0.988
            if hypot(balls[i].vx, balls[i].vy) < 0.15 {
                balls[i].vx = 0
                balls[i].vy = 0
            }
        }
    }

    private func finishShot() {
        simulating = false
        var next = state
        for i in 0..<16 {
            next.board[i * 2] = balls[i].pocketed ? -1 : Int(balls[i].x.rounded())
            next.board[i * 2 + 1] = balls[i].pocketed ? -1 : Int(balls[i].y.rounded())
        }

        let me = myNumber
        var myGroup = group(of: me, in: state)
        let cuePotted = pocketedThisShot.contains(0)
        let potted = pocketedThisShot.filter { $0 != 0 }
        var foul = cuePotted || firstContact == nil

        // The first ball you touch has to be one of yours (or the 8 once yours are gone).
        if let first = firstContact, !foul {
            if myGroup != 0 {
                let ownBall = myGroup == 1 ? (1...7).contains(first) : (9...15).contains(first)
                let onlyEightLeft = remaining(group: myGroup, in: state) == 0
                if !(ownBall || (first == 8 && onlyEightLeft)) { foul = true }
            } else if first == 8 {
                foul = true
            }
        }

        // The first ball potted on a clean shot decides your group.
        if myGroup == 0 && !foul, let firstPotted = potted.first(where: { $0 != 8 }) {
            let type = firstPotted < 8 ? 1 : 2
            myGroup = type
            next.aux[0] = me == 1 ? type : 3 - type
        }

        if potted.contains(8) {
            let cleared = myGroup != 0 && remaining(group: myGroup, in: state) == 0
            next.winner = (cleared && !foul) ? me : 3 - me
            next.aux[1] = 0
            commit(next)
            return
        }

        if cuePotted {
            next.board[0] = 500
            next.board[1] = 500
        }

        let pottedOwn = potted.contains { ball in
            myGroup == 0 ? true : (myGroup == 1 ? ball < 8 : ball > 8)
        }

        if foul {
            next.turn = 3 - me
            next.aux[1] = 1                 // your friend can place the cue ball anywhere
        } else if pottedOwn {
            next.aux[1] = 0                 // you keep shooting
        } else {
            next.turn = 3 - me
            next.aux[1] = 0
        }
        commit(next)
    }

    override func refresh() {
        if !simulating { loadBalls() }
        table.interactive = isMyTurn && !simulating
        table.cueInHand = isMyTurn && !simulating && state.aux[1] == 1

        let mine = group(of: myNumber, in: state)
        var text: String
        if mine == 0 {
            text = "Open table. Pot a ball to choose solids or stripes."
        } else {
            let name = mine == 1 ? "Solids" : "Stripes"
            let left = remaining(group: mine, in: state)
            text = left == 0 ? "You're \(name). Now sink the 8 ball!" : "You're \(name). \(left) left."
        }
        if table.cueInHand { text += "\nCue ball in hand: drag the white ball to place it." }
        legendLabel.text = text
        hintLabel.isHidden = !isMyTurn
        super.refresh()
    }
}

// MARK: - Mini Golf

struct GolfHole {
    let tee: CGPoint
    let cup: CGPoint
    let walls: [CGRect]
}

/// The course is 1 unit wide and 1.5 units tall.
final class GolfCourseView: UIView {

    var hole = GolfHole(tee: CGPoint(x: 0.5, y: 1.35), cup: CGPoint(x: 0.5, y: 0.2), walls: [])
    var ball = CGPoint(x: 0.5, y: 1.35)
    var showBall = true
    var interactive = false
    var onShoot: ((CGVector, CGFloat) -> Void)?

    private var pull: CGPoint?

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func coursePoint(_ touch: UITouch) -> CGPoint {
        let point = touch.location(in: self)
        let scale = max(bounds.width, 1)
        return CGPoint(x: point.x / scale, y: point.y / scale)
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard interactive, let touch = touches.first else { return }
        pull = coursePoint(touch)
        setNeedsDisplay()
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard pull != nil, let touch = touches.first else { return }
        pull = coursePoint(touch)
        setNeedsDisplay()
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let point = pull {
            let dx = ball.x - point.x
            let dy = ball.y - point.y
            let length = hypot(dx, dy)
            if length > 0.03 {
                onShoot?(CGVector(dx: dx / length, dy: dy / length), min(length / 0.4, 1))
            }
        }
        pull = nil
        setNeedsDisplay()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        pull = nil
        setNeedsDisplay()
    }

    override func draw(_ rect: CGRect) {
        let scale = bounds.width

        UIColor(red: 0.25, green: 0.65, blue: 0.3, alpha: 1).setFill()
        UIRectFill(bounds)

        let border = UIBezierPath(rect: bounds.insetBy(dx: 3, dy: 3))
        border.lineWidth = 6
        UIColor(red: 0.4, green: 0.25, blue: 0.1, alpha: 1).setStroke()
        border.stroke()

        UIColor(red: 0.45, green: 0.3, blue: 0.15, alpha: 1).setFill()
        for wall in hole.walls {
            UIBezierPath(roundedRect: CGRect(x: wall.minX * scale, y: wall.minY * scale,
                                             width: wall.width * scale, height: wall.height * scale),
                         cornerRadius: 4).fill()
        }

        let cupRadius = 0.045 * scale
        UIColor.black.setFill()
        UIBezierPath(ovalIn: CGRect(x: hole.cup.x * scale - cupRadius, y: hole.cup.y * scale - cupRadius,
                                    width: cupRadius * 2, height: cupRadius * 2)).fill()

        // A little flag so the cup is easy to see.
        let pole = UIBezierPath()
        pole.move(to: CGPoint(x: hole.cup.x * scale, y: hole.cup.y * scale))
        pole.addLine(to: CGPoint(x: hole.cup.x * scale, y: hole.cup.y * scale - 0.16 * scale))
        pole.lineWidth = 2
        UIColor.white.setStroke()
        pole.stroke()
        UIColor.systemRed.setFill()
        let flag = UIBezierPath()
        flag.move(to: CGPoint(x: hole.cup.x * scale, y: hole.cup.y * scale - 0.16 * scale))
        flag.addLine(to: CGPoint(x: hole.cup.x * scale + 0.07 * scale, y: hole.cup.y * scale - 0.13 * scale))
        flag.addLine(to: CGPoint(x: hole.cup.x * scale, y: hole.cup.y * scale - 0.10 * scale))
        flag.close()
        flag.fill()

        guard showBall else { return }

        if let point = pull {
            let dx = ball.x - point.x
            let dy = ball.y - point.y
            let length = max(hypot(dx, dy), 0.001)
            let guide = UIBezierPath()
            guide.move(to: CGPoint(x: ball.x * scale, y: ball.y * scale))
            guide.addLine(to: CGPoint(x: (ball.x + dx / length * 0.5) * scale, y: (ball.y + dy / length * 0.5) * scale))
            guide.lineWidth = 2
            guide.setLineDash([6, 6], count: 2, phase: 0)
            UIColor(white: 1, alpha: 0.85).setStroke()
            guide.stroke()

            let stick = UIBezierPath()
            stick.move(to: CGPoint(x: ball.x * scale, y: ball.y * scale))
            stick.addLine(to: CGPoint(x: point.x * scale, y: point.y * scale))
            stick.lineWidth = 4
            UIColor(red: 0.95, green: 0.8, blue: 0.4, alpha: 0.9).setStroke()
            stick.stroke()
        }

        let ballRadius = 0.03 * scale
        let ballPath = UIBezierPath(ovalIn: CGRect(x: ball.x * scale - ballRadius, y: ball.y * scale - ballRadius,
                                                   width: ballRadius * 2, height: ballRadius * 2))
        UIColor.white.setFill()
        ballPath.fill()
        UIColor(white: 0, alpha: 0.4).setStroke()
        ballPath.lineWidth = 1
        ballPath.stroke()
    }
}

final class MiniGolfViewController: SkillGameViewController {

    private static let holes: [GolfHole] = [
        GolfHole(tee: CGPoint(x: 0.5, y: 1.35), cup: CGPoint(x: 0.5, y: 0.2), walls: []),
        GolfHole(tee: CGPoint(x: 0.5, y: 1.35), cup: CGPoint(x: 0.5, y: 0.2),
                 walls: [CGRect(x: 0.2, y: 0.72, width: 0.6, height: 0.1)]),
        GolfHole(tee: CGPoint(x: 0.2, y: 1.35), cup: CGPoint(x: 0.8, y: 0.2),
                 walls: [CGRect(x: 0.0, y: 0.98, width: 0.65, height: 0.08),
                         CGRect(x: 0.35, y: 0.52, width: 0.65, height: 0.08)])
    ]

    private let infoLabel = UILabel()
    private let resultLabel = UILabel()
    private let course = GolfCourseView()
    private let hintLabel = UILabel()

    private var holeIndex = 0
    private var strokes = 0
    private var total = 0
    private var ball = CGPoint.zero
    private var velocity = CGVector.zero
    private var rolling = false
    private let ballRadius: CGFloat = 0.03

    override func buildUI() {
        infoLabel.font = .systemFont(ofSize: 18, weight: .medium)
        infoLabel.textColor = .white
        infoLabel.textAlignment = .center
        infoLabel.numberOfLines = 0

        resultLabel.font = .systemFont(ofSize: 22, weight: .bold)
        resultLabel.textColor = .white
        resultLabel.textAlignment = .center
        resultLabel.text = " "

        hintLabel.text = "Drag back from anywhere like a slingshot, then let go to putt. Pull farther for more power. 3 holes, fewest strokes wins. 6 strokes max per hole."
        hintLabel.font = .systemFont(ofSize: 13)
        hintLabel.textColor = UIColor(white: 1, alpha: 0.75)
        hintLabel.numberOfLines = 0
        hintLabel.textAlignment = .center

        course.onShoot = { [weak self] direction, power in self?.putt(direction: direction, power: power) }

        let labels = UIStackView(arrangedSubviews: [infoLabel, resultLabel])
        labels.axis = .vertical
        labels.spacing = 4
        [labels, course, hintLabel].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            content.addSubview($0)
        }

        let fillWidth = course.widthAnchor.constraint(equalTo: content.widthAnchor)
        fillWidth.priority = .defaultHigh
        NSLayoutConstraint.activate([
            labels.topAnchor.constraint(equalTo: content.topAnchor),
            labels.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            labels.trailingAnchor.constraint(equalTo: content.trailingAnchor),

            course.topAnchor.constraint(equalTo: labels.bottomAnchor, constant: 8),
            course.centerXAnchor.constraint(equalTo: content.centerXAnchor),
            course.widthAnchor.constraint(lessThanOrEqualToConstant: 340),
            course.heightAnchor.constraint(equalTo: course.widthAnchor, multiplier: 1.5),
            course.bottomAnchor.constraint(lessThanOrEqualTo: hintLabel.topAnchor, constant: -8),
            fillWidth,

            hintLabel.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            hintLabel.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            hintLabel.bottomAnchor.constraint(equalTo: content.bottomAnchor)
        ])
        loadHole()
    }

    private func loadHole() {
        let hole = MiniGolfViewController.holes[holeIndex]
        course.hole = hole
        ball = hole.tee
        velocity = .zero
        rolling = false
        strokes = 0
        course.ball = ball
        course.setNeedsDisplay()
    }

    private func putt(direction: CGVector, power: CGFloat) {
        guard isMyTurn, !rolling else { return }
        let speed = 0.008 + power * 0.04
        velocity = CGVector(dx: direction.dx * speed, dy: direction.dy * speed)
        rolling = true
        strokes += 1
        resultLabel.text = " "
        course.interactive = false
        refresh()
    }

    override func tick(_ time: CFTimeInterval) {
        guard rolling else { return }
        stepFrame()
        course.ball = ball
        course.setNeedsDisplay()
    }

    private func stepFrame() {
        let hole = MiniGolfViewController.holes[holeIndex]
        let sub = 4
        let r = ballRadius

        for _ in 0..<sub {
            ball.x += velocity.dx / CGFloat(sub)
            ball.y += velocity.dy / CGFloat(sub)

            if ball.x < r { ball.x = r; velocity.dx = abs(velocity.dx) * 0.8 }
            if ball.x > 1 - r { ball.x = 1 - r; velocity.dx = -abs(velocity.dx) * 0.8 }
            if ball.y < r { ball.y = r; velocity.dy = abs(velocity.dy) * 0.8 }
            if ball.y > 1.5 - r { ball.y = 1.5 - r; velocity.dy = -abs(velocity.dy) * 0.8 }

            for wall in hole.walls {
                let nearestX = min(max(ball.x, wall.minX), wall.maxX)
                let nearestY = min(max(ball.y, wall.minY), wall.maxY)
                let dx = ball.x - nearestX
                let dy = ball.y - nearestY
                let distance = hypot(dx, dy)
                guard distance < r else { continue }

                var nx: CGFloat
                var ny: CGFloat
                if distance > 0.0001 {
                    nx = dx / distance
                    ny = dy / distance
                } else {
                    let speed = max(hypot(velocity.dx, velocity.dy), 0.0001)
                    nx = -velocity.dx / speed
                    ny = -velocity.dy / speed
                }
                ball.x += nx * (r - distance)
                ball.y += ny * (r - distance)
                let along = velocity.dx * nx + velocity.dy * ny
                if along < 0 {
                    velocity.dx -= 1.8 * along * nx
                    velocity.dy -= 1.8 * along * ny
                }
            }
        }

        velocity.dx *= 0.985
        velocity.dy *= 0.985
        let speed = hypot(velocity.dx, velocity.dy)

        let toCup = hypot(ball.x - hole.cup.x, ball.y - hole.cup.y)
        if toCup < 0.05 && speed < 0.03 {
            sunk()
            return
        }
        if toCup < 0.09 && speed < 0.04 {
            velocity.dx += (hole.cup.x - ball.x) * 0.02
            velocity.dy += (hole.cup.y - ball.y) * 0.02
        }

        if speed < 0.0005 {
            velocity = .zero
            rolling = false
            if strokes >= 6 {
                resultLabel.text = "Out of strokes! +1"
                holeFinished(strokes: 7)
            } else {
                refresh()
            }
        }
    }

    private func sunk() {
        rolling = false
        velocity = .zero
        let names = [1: "Hole in one! ⛳️", 2: "Birdie!", 3: "Par"]
        resultLabel.text = names[strokes] ?? "In the hole!"
        holeFinished(strokes: strokes)
    }

    private func holeFinished(strokes count: Int) {
        total += count
        holeIndex += 1
        if holeIndex >= MiniGolfViewController.holes.count {
            course.showBall = false
            course.setNeedsDisplay()
            finish(score: total)
        } else {
            loadHole()
            refresh()
        }
    }

    override func refresh() {
        let playing = isMyTurn
        course.interactive = playing && !rolling
        course.showBall = playing
        hintLabel.isHidden = !playing

        if playing {
            let beat = myNumber == 2 ? "  •  To beat: \(state.aux[0])" : ""
            infoLabel.text = "Hole \(min(holeIndex + 1, 3)) of 3  •  Strokes \(strokes)  •  Total \(total)\(beat)"
        } else if state.winner != 0 || moveSent {
            infoLabel.text = scoreSummary(mine: state.aux[myNumber - 1]) + " strokes"
        } else {
            infoLabel.text = "Your friend is playing…"
        }
        super.refresh()
    }
}
