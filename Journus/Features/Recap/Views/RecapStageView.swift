import UIKit

// Vẽ bản đồ, đường đi và ảnh tại một thời điểm. Tính theo khung rộng 390 rồi phóng cho vừa máy
final class RecapStageView: UIView {

    private struct Card {
        let photoID: UUID
        let view: RecapCardView
        let center: CGPoint
        let stop: Int
        let order: Int
    }

    private let designWidth: CGFloat = 390
    // Chỗ dành cho phần số liệu và nút chạy ở dưới
    var barHeight: CGFloat = 256
    // Mép dưới của tên chuyến, không đặt thì tính theo vùng an toàn
    var titleBottom: CGFloat?
    private let anchorY: CGFloat = 588
    private let pinSize = CGSize(width: 58, height: 70)
    private let pinLift: CGFloat = 62

    private let canvas = UIView()
    private let mapBox = UIView()
    private let mapLayer = CALayer()
    private let caseLayer = CAShapeLayer()
    private let dashCaseLayer = CAShapeLayer()
    private let lineLayer = CAShapeLayer()
    private let dashLayer = CAShapeLayer()
    private let stemLayer = CAShapeLayer()
    private let headView = UIView()
    private let ringLayer = CAShapeLayer()
    private let topShade = GradientView()
    private let skyShade = GradientView()
    private let bottomShade = GradientView()
    private let pinsView = UIView()
    private let cardsView = UIView()

    private var path: RecapPath?
    private var pins: [UIImageView] = []
    private var pinOffsets: [CGPoint] = []
    private var cards: [Card] = []
    private var stopCount = 0
    private var shown: (frame: RecapFrame, isPlaying: Bool)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        setUp()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setUp()
    }

    // MARK: - Setup

    private func setUp() {
        clipsToBounds = true
        addSubview(canvas)
        // Bản đồ nằm riêng một khung để phần nghiêng ra trước không đè lên đường và ảnh
        mapLayer.anchorPoint = .zero
        mapLayer.bounds = CGRect(origin: .zero, size: RecapMap.size)
        mapBox.layer.addSublayer(mapLayer)
        canvas.addSubview(mapBox)
        setUpLine(caseLayer, color: .background)
        setUpLine(dashCaseLayer, color: .background)
        setUpLine(lineLayer, color: .brand)
        setUpLine(dashLayer, color: .brand)
        dashLayer.lineDashPattern = [2, 12]
        setUpHead()
        topShade.configure([(.background, 0.34), (.background.withAlphaComponent(0), 1)])
        skyShade.configure([(.background, 0.52), (.background.withAlphaComponent(0), 1)])
        bottomShade.configure([(.background.withAlphaComponent(0), 0), (.background, 0.24)])
        stemLayer.strokeColor = UIColor.ink.cgColor
        stemLayer.lineWidth = 1.6
        pinsView.layer.addSublayer(stemLayer)
        [topShade, skyShade, pinsView, bottomShade, cardsView].forEach(canvas.addSubview)
        isAccessibilityElement = false
    }

    private func setUpLine(_ line: CAShapeLayer, color: UIColor) {
        line.strokeColor = color.cgColor
        line.fillColor = nil
        line.lineCap = .round
        line.lineJoin = .round
        canvas.layer.addSublayer(line)
    }

    private func setUpHead() {
        ringLayer.fillColor = nil
        ringLayer.strokeColor = UIColor.brand.cgColor
        ringLayer.lineWidth = 3
        headView.layer.addSublayer(ringLayer)
        for (radius, color) in [(11, UIColor.white), (7.5, .brand)] {
            let dot = CALayer()
            dot.frame = CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2)
            dot.cornerRadius = radius
            dot.backgroundColor = color.cgColor
            headView.layer.addSublayer(dot)
        }
        canvas.addSubview(headView)
    }

    // MARK: - Content

    func configure(with scene: RecapScene) {
        path = scene.path
        stopCount = scene.recap.stops.count
        mapLayer.contents = scene.map
        let hasRoute = scene.path != nil
        backgroundColor = hasRoute ? .background : .clear
        [mapBox, headView, topShade, skyShade, pinsView].forEach { $0.isHidden = !hasRoute }
        pins.forEach { $0.removeFromSuperview() }
        cards.forEach { $0.view.removeFromSuperview() }
        pins = hasRoute ? scene.recap.stops.enumerated().map { makePin($1.shots.first.flatMap { scene.images[$0.id] }, index: $0) } : []
        cards = scene.recap.stops.enumerated().flatMap { index, stop in makeCards(of: stop, index: index, scene: scene) }
        // Ảnh phụ nằm dưới ảnh chính
        cards.sorted { $0.order > $1.order }.forEach { cardsView.addSubview($0.view) }
        shown = nil
        setNeedsLayout()
    }

    private func makePin(_ image: UIImage?, index: Int) -> UIImageView {
        let pin = UIImageView(image: image)
        pin.contentMode = .scaleAspectFill
        pin.clipsToBounds = true
        pin.backgroundColor = .chip
        pin.bounds = CGRect(origin: .zero, size: pinSize)
        pin.layer.cornerRadius = 16
        pin.layer.borderWidth = 3
        pin.layer.borderColor = UIColor.white.cgColor
        pinsView.addSubview(pin)
        return pin
    }

    private func makeCards(of stop: Recap.Stop, index: Int, scene: RecapScene) -> [Card] {
        zip(stop.shots, Self.frames(count: stop.shots.count, isRoute: stop.place != nil, isMirrored: index % 2 == 1))
            .enumerated()
            .map { order, item in
                let (photo, frame) = item
                let view = RecapCardView(size: frame.size, content: RecapCardView.Content(
                    image: scene.images[photo.id],
                    videoURL: scene.videos[photo.id],
                    caption: photo.caption.isEmpty && order == 0 ? stop.place?.name ?? "" : photo.caption,
                    time: order == 0 ? Place.timeText(photo.takenAt.minuteOfDay(in: scene.recap.trip.timeZone)) : nil
                ))
                view.isHidden = true
                return Card(photoID: photo.id, view: view, center: CGPoint(x: frame.midX, y: frame.midY), stop: index, order: order)
            }
    }

    // Vị trí thẻ ảnh trên khung rộng 390, ảnh chính đứng đầu
    private static func frames(count: Int, isRoute: Bool, isMirrored: Bool) -> [CGRect] {
        func frame(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) -> CGRect {
            CGRect(x: (isMirrored ? 390 - x : x) - width / 2, y: y - height / 2, width: width, height: height)
        }
        guard isRoute else { return [frame(195, 350, 322, 420)] }
        switch count {
        case 1: return [frame(195, 316, 262, 330)]
        case 2: return [frame(236, 314, 246, 330), frame(88, 442, 146, 176)]
        default: return [frame(240, 318, 236, 316), frame(86, 250, 142, 150), frame(92, 424, 150, 176)]
        }
    }

    // MARK: - Layout

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.width > 0, bounds.height > barHeight else { return }
        let scale = min(bounds.width / designWidth, (bounds.height - barHeight) / anchorY)
        let size = CGSize(width: bounds.width / scale, height: bounds.height / scale)
        canvas.bounds = CGRect(origin: .zero, size: size)
        canvas.center = CGPoint(x: bounds.midX, y: bounds.midY)
        canvas.transform = CGAffineTransform(scaleX: scale, y: scale)
        [mapBox, pinsView, cardsView].forEach { $0.frame = canvas.bounds }
        topShade.frame = CGRect(x: 0, y: 0, width: size.width, height: 250)
        skyShade.frame = CGRect(x: 0, y: 0, width: size.width, height: 340)
        let shadeHeight = (barHeight + 6) / scale
        bottomShade.frame = CGRect(x: 0, y: size.height - shadeHeight, width: size.width, height: shadeHeight)
        pinOffsets = []
        if let shown { show(shown.frame, isPlaying: shown.isPlaying) }
    }

    // MARK: - Draw

    func show(_ frame: RecapFrame, isPlaying: Bool) {
        shown = (frame, isPlaying)
        guard canvas.bounds.width > 0 else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let ending = frame.step == .end ? frame.progress.eased : 0
        var origin = CGPoint(x: canvas.bounds.midX, y: anchorY)
        if let path, let camera = frame.camera {
            showMap(camera)
            let position = path.position(at: frame.distance)
            showLine(frame, path: path, head: position, ending: ending)
            origin = camera.project(position.point, centerX: canvas.bounds.midX).point
            showHead(frame, at: origin, isHidden: path.nodes[position.next].isHidden, ending: ending)
            showPins(frame, path: path, ending: ending)
        }
        showCards(frame, from: origin, isPlaying: isPlaying)
        CATransaction.commit()
    }

    private func showMap(_ camera: RecapCamera) {
        var perspective = CATransform3DIdentity
        perspective.m34 = -1 / RecapCamera.depth
        var transform = CATransform3DMakeTranslation(-camera.target.x, -camera.target.y, 0)
        transform = CATransform3DConcat(transform, CATransform3DMakeScale(camera.zoom, camera.zoom, 1))
        transform = CATransform3DConcat(transform, CATransform3DMakeRotation(camera.rotation * .pi / 180, 0, 0, 1))
        transform = CATransform3DConcat(transform, CATransform3DMakeRotation(camera.tilt * .pi / 180, 1, 0, 0))
        transform = CATransform3DConcat(transform, perspective)
        transform = CATransform3DConcat(transform, CATransform3DMakeTranslation(canvas.bounds.midX, camera.anchorY, 0))
        mapLayer.position = .zero
        mapLayer.transform = transform
        skyShade.alpha = (camera.tilt / 45).clamped
    }

    private func showLine(_ frame: RecapFrame, path: RecapPath, head: (point: CGPoint, next: Int), ending: CGFloat) {
        guard let camera = frame.camera else { return }
        let solid = CGMutablePath()
        let dashed = CGMutablePath()
        let count = head.next
        for index in 1...max(1, count) where path.nodes.indices.contains(index) {
            let node = path.nodes[index]
            guard !node.isHidden else { continue }
            let from = camera.project(path.nodes[index - 1].position, centerX: canvas.bounds.midX)
            let to = camera.project(index == count ? head.point : node.position, centerX: canvas.bounds.midX)
            // Bỏ phần nằm sau máy quay
            guard from.scale < 6, to.scale < 6 else { continue }
            let target = node.isDashed ? dashed : solid
            if target.isEmpty || target.currentPoint != from.point { target.move(to: from.point) }
            target.addLine(to: to.point)
        }
        caseLayer.path = solid
        lineLayer.path = solid
        dashCaseLayer.path = dashed
        dashLayer.path = dashed
        caseLayer.lineWidth = CGFloat(11).mixed(with: 7.5, ending)
        dashCaseLayer.lineWidth = caseLayer.lineWidth
        lineLayer.lineWidth = CGFloat(6).mixed(with: 4, ending)
        dashLayer.lineWidth = lineLayer.lineWidth
    }

    private func showHead(_ frame: RecapFrame, at point: CGPoint, isHidden: Bool, ending: CGFloat) {
        headView.center = point
        headView.alpha = isHidden ? 0 : 1 - ending
        var pulse: CGFloat = 0
        if case .hold = frame.step { pulse = (frame.elapsed * 1.1).truncatingRemainder(dividingBy: 1) }
        let radius = 10 + 26 * pulse
        ringLayer.path = CGPath(ellipseIn: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2), transform: nil)
        ringLayer.opacity = pulse > 0 ? Float((1 - pulse) * 0.8) : 0
    }

    // MARK: - Pins

    private func showPins(_ frame: RecapFrame, path: RecapPath, ending: CGFloat) {
        guard let camera = frame.camera else { return }
        let stems = CGMutablePath()
        for (index, pin) in pins.enumerated() {
            let spot = camera.project(path.position(at: path.stopDistances[index]).point, centerX: canvas.bounds.midX)
            let size = max(0.3, min(1.05, spot.scale * camera.zoom / 1.5)).mixed(with: 0.98, ending)
            let offset = ending > 0 ? endOffset(ofPin: index, path: path) : .zero
            let center = CGPoint(x: spot.point.x + offset.x * ending, y: spot.point.y - pinLift * size + offset.y * ending)
            var alpha: CGFloat = isPinned(index, in: frame) ? 1 : 0
            alpha *= ((center.y - 120) / 60).clamped * ((canvas.bounds.height - (barHeight - 72) - spot.point.y) / 60).clamped
            pin.alpha = alpha
            pin.center = center
            pin.layer.zPosition = spot.point.y / 1_000
            pin.transform = CGAffineTransform(degrees: index.isMultiple(of: 2) ? -4 : 4).scaledBy(x: size, y: size)
            guard alpha > 0.02 else { continue }
            stems.move(to: spot.point)
            stems.addLine(to: CGPoint(x: center.x, y: center.y + 30 * size))
        }
        stemLayer.path = stems
    }

    // Ảnh nhỏ chỉ cắm xuống sau khi thẻ ảnh đã thu lại
    private func isPinned(_ index: Int, in frame: RecapFrame) -> Bool {
        switch frame.step {
        case .intro: false
        case .hold(let stop): index < stop || (index == stop && frame.elapsed > frame.stepDuration - 0.06)
        case .leg(let stop): index <= stop
        case .end: true
        }
    }

    // Đẩy các ảnh nhỏ ra cho khỏi chồng lên nhau ở khung cuối
    private func endOffset(ofPin index: Int, path: RecapPath) -> CGPoint {
        if pinOffsets.count != pins.count {
            let spots = path.stopDistances.map { distance in
                RecapDirector.overview.project(path.position(at: distance).point, centerX: canvas.bounds.midX).point
            }
            // Chừa chỗ cho tên chuyến ở trên
            let titleBottom = (titleBottom ?? safeAreaInsets.top + 125) / canvas.transform.a
            let highest = titleBottom + pinSize.height / 2 + pinLift
            pinOffsets = Self.spread(spots, size: pinSize, width: canvas.bounds.width, highest: highest)
        }
        return pinOffsets[index]
    }

    private static func spread(_ spots: [CGPoint], size: CGSize, width: CGFloat, highest: CGFloat) -> [CGPoint] {
        var points = spots
        for _ in 0..<60 {
            for a in points.indices {
                for b in points.indices where b > a {
                    let dx = points[b].x - points[a].x, dy = points[b].y - points[a].y
                    let overlapX = size.width + 4 - abs(dx), overlapY = size.height + 4 - abs(dy)
                    guard overlapX > 0, overlapY > 0 else { continue }
                    if overlapX < overlapY {
                        let push = overlapX / 4 * (dx < 0 ? -1 : 1)
                        points[a].x -= push
                        points[b].x += push
                    } else {
                        let push = overlapY / 4 * (dy < 0 ? -1 : 1)
                        points[a].y -= push
                        points[b].y += push
                    }
                }
                points[a].x = min(width - 40, max(40, points[a].x))
                points[a].y = max(highest, points[a].y)
            }
        }
        return zip(points, spots).map { CGPoint(x: $0.x - $1.x, y: $0.y - $1.y) }
    }

    // MARK: - Cards

    private func showCards(_ frame: RecapFrame, from origin: CGPoint, isPlaying: Bool) {
        var stop: Int?
        if case .hold(let index) = frame.step { stop = index }
        // Không có bản đồ thì giữ tấm cuối lại cho khung kết
        if frame.step == .end, path == nil { stop = stopCount - 1 }
        let shift = canvas.bounds.midX - designWidth / 2
        for card in cards {
            guard card.stop == stop else {
                if !card.view.isHidden { card.view.unloadVideo() }
                card.view.isHidden = true
                continue
            }
            let center = CGPoint(x: card.center.x + shift, y: card.center.y)
            path == nil ? placeSlide(card, center: center, frame: frame) : place(card, center: center, from: origin, frame: frame)
            card.view.isHidden = card.view.alpha < 0.01
            card.view.setPlaying(isPlaying)
        }
    }

    // Bung ra từ điểm đang đứng, lúc rời đi thì thu về thành ảnh nhỏ
    private func place(_ card: Card, center: CGPoint, from origin: CGPoint, frame: RecapFrame) {
        let order = CGFloat(card.order)
        let opening = ((frame.elapsed - 0.05 - order * 0.2) / 0.55).clamped
        let closing = ((frame.elapsed - (frame.stepDuration - 0.55) - (2 - order) * 0.04) / 0.45).eased
        let pin = CGPoint(x: origin.x, y: origin.y - pinLift)
        let size = CGFloat(0.06).mixed(with: 1 + 0.012 * frame.elapsed, opening.popped)
            .mixed(with: pinSize.width / card.view.bounds.width, closing)
        card.view.alpha = (opening * 6).clamped * (card.order > 0 ? 1 - ((closing - 0.6) / 0.35).clamped : 1)
        card.view.center = origin.mixed(with: center, opening.popped).mixed(with: pin, closing)
        card.view.transform = CGAffineTransform(scaleX: size, y: size)
    }

    private func placeSlide(_ card: Card, center: CGPoint, frame: RecapFrame) {
        if frame.step == .end {
            let size = CGFloat(1).mixed(with: 0.76, frame.progress.eased)
            card.view.alpha = 1
            card.view.center = CGPoint(x: center.x, y: center.y.mixed(with: 390, frame.progress.eased))
            card.view.transform = CGAffineTransform(scaleX: size, y: size)
            return
        }
        let opening = (frame.elapsed / 0.5).eased
        let closing = card.stop == stopCount - 1 ? 0 : ((frame.elapsed - (frame.stepDuration - 0.35)) / 0.35).eased
        let size = CGFloat(0.94).mixed(with: 1, opening)
        card.view.alpha = opening * (1 - closing)
        card.view.center = CGPoint(x: center.x, y: center.y + 24 * (1 - opening))
        card.view.transform = CGAffineTransform(scaleX: size, y: size)
    }

    func showVideoFrame(_ image: CGImage, of photoID: UUID) {
        cards.first { $0.photoID == photoID }?.view.showVideoFrame(image)
    }

    func stopVideos() {
        cards.forEach { $0.view.unloadVideo() }
    }
}
