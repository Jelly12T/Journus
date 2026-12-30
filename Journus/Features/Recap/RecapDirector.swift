import Foundation

// MARK: - RecapCamera

struct RecapCamera {
    var target: CGPoint
    var zoom: CGFloat
    // Đơn vị độ
    var rotation: CGFloat
    var tilt: CGFloat
    // Điểm đang nhìn nằm cách mép trên màn chừng này
    var anchorY: CGFloat

    static let depth: CGFloat = 900

    func mixed(with other: RecapCamera, _ ratio: CGFloat) -> RecapCamera {
        RecapCamera(
            target: target.mixed(with: other.target, ratio),
            zoom: zoom.mixed(with: other.zoom, ratio),
            rotation: rotation.mixed(with: other.rotation, ratio),
            tilt: tilt.mixed(with: other.tilt, ratio),
            anchorY: anchorY.mixed(with: other.anchorY, ratio)
        )
    }

    // Vị trí trên màn của một điểm trên bản đồ, kèm tỉ lệ to nhỏ do xa gần
    func project(_ point: CGPoint, centerX: CGFloat) -> (point: CGPoint, scale: CGFloat) {
        let turn = rotation * .pi / 180
        let lean = tilt * .pi / 180
        let x = (point.x - target.x) * zoom
        let y = (point.y - target.y) * zoom
        let turnedX = x * cos(turn) - y * sin(turn)
        let turnedY = x * sin(turn) + y * cos(turn)
        let scale = Self.depth / max(40, Self.depth - turnedY * sin(lean))
        return (CGPoint(x: centerX + turnedX * scale, y: anchorY + turnedY * cos(lean) * scale), scale)
    }
}

// MARK: - RecapFrame

struct RecapFrame {

    enum Step: Equatable {
        case intro
        case hold(Int)
        case leg(Int)
        case end
    }

    let step: Step
    // Từ 0 tới 1 trong bước này
    let progress: CGFloat
    let elapsed: CGFloat
    let stepDuration: CGFloat
    let camera: RecapCamera?
    let distance: CGFloat
    let date: Date
    let photoCount: Int
}

// MARK: - RecapOverlay

// Độ rõ của phần chữ nằm trên phim
struct RecapOverlay {
    var title: CGFloat = 0
    // Tên chuyến đã viết ra được bao nhiêu
    var written: CGFloat = 1
    var bar: CGFloat = 1
    var finish: CGFloat = 0
}

extension RecapFrame {
    // Đầu và cuối hiện tên chuyến, ở giữa hiện thanh thời gian
    var overlay: RecapOverlay {
        switch step {
        case .intro:
            RecapOverlay(title: 1 - ((elapsed - 1.35) / 0.6).eased, written: elapsed.clamped, bar: ((elapsed - 1.3) / 0.7).eased)
        case .end:
            RecapOverlay(
                title: ((progress - 0.45) / 0.4).eased,
                written: ((progress - 0.45) / 0.5).clamped,
                bar: 1 - (progress / 0.35).eased,
                finish: ((progress - 0.5) / 0.4).eased
            )
        case .hold, .leg:
            RecapOverlay()
        }
    }
}

// MARK: - RecapDirector

// Cho biết ở giây thứ mấy thì màn hình trông ra sao
struct RecapDirector {

    private struct Segment {
        let step: RecapFrame.Step
        let start: TimeInterval
        let end: TimeInterval
    }

    let duration = AppDefaults.recapDuration
    private let recap: Recap
    private let path: RecapPath?
    private let segments: [Segment]
    private let rotations: [CGFloat]

    init(recap: Recap, path: RecapPath?, legs: [RecapLeg]) {
        self.recap = recap
        self.path = path
        segments = Self.segments(stopCount: recap.stops.count, legs: path == nil ? [] : legs)
        rotations = Self.rotations(of: path)
    }

    // Lúc tới từng nơi, tính theo phần của cả đoạn phim
    var stopMarks: [CGFloat] {
        segments.compactMap { segment in
            guard case .hold = segment.step else { return nil }
            return CGFloat(segment.start / duration)
        }
    }

    func frame(at time: TimeInterval) -> RecapFrame {
        let segment = segments.first { time < $0.end } ?? segments[segments.count - 1]
        let length = segment.end - segment.start
        let progress = CGFloat((time - segment.start) / length).clamped
        let (distance, date) = travel(at: segment.step, progress)
        return RecapFrame(
            step: segment.step,
            progress: progress,
            elapsed: progress * length,
            stepDuration: length,
            camera: path.map { camera(at: segment.step, progress, distance: distance, path: $0) },
            distance: distance,
            date: date,
            photoCount: photoCount(at: segment.step, elapsed: progress * length)
        )
    }

    // MARK: - Timing

    private static func segments(stopCount: Int, legs: [RecapLeg]) -> [Segment] {
        let intro = 2.4, end = 2.2
        let longest = legs.filter { !$0.isFar }.map(\.length).max() ?? 0
        var steps: [(step: RecapFrame.Step, weight: Double)] = []
        for index in 0..<stopCount {
            steps.append((.hold(index), 3.1))
            guard legs.indices.contains(index) else { continue }
            let leg = legs[index]
            steps.append((.leg(index), leg.isFar || longest == 0 ? 1.3 : 1.3 + 1.3 * leg.length / longest))
        }
        // Co giãn cho vừa đúng 35 giây
        let scale = (AppDefaults.recapDuration - intro - end) / steps.map(\.weight).reduce(0, +)
        var time = intro
        var segments = [Segment(step: .intro, start: 0, end: intro)]
        for item in steps {
            segments.append(Segment(step: item.step, start: time, end: time + item.weight * scale))
            time += item.weight * scale
        }
        return segments + [Segment(step: .end, start: time, end: AppDefaults.recapDuration)]
    }

    private func travel(at step: RecapFrame.Step, _ progress: CGFloat) -> (CGFloat, Date) {
        let stops = recap.stops
        switch step {
        case .intro:
            return (0, stops[0].arrival)
        case .hold(let index):
            let stop = stops[index]
            return (path?.stopDistances[index] ?? 0, Self.mix(stop.arrival, stop.departure, progress))
        case .leg(let index):
            let marks = path?.stopDistances ?? []
            let ratio = progress.eased
            // Hai nơi chụp xen giờ nhau thì đồng hồ đứng yên chứ không chạy lùi
            let arrival = max(stops[index].departure, stops[index + 1].arrival)
            return (marks[index].mixed(with: marks[index + 1], ratio), Self.mix(stops[index].departure, arrival, ratio))
        case .end:
            return (path?.length ?? 0, stops[stops.count - 1].departure)
        }
    }

    private static func mix(_ from: Date, _ to: Date, _ ratio: CGFloat) -> Date {
        from.addingTimeInterval(to.timeIntervalSince(from) * ratio)
    }

    private func photoCount(at step: RecapFrame.Step, elapsed: CGFloat) -> Int {
        let counts = recap.stops.map(\.photoCount)
        switch step {
        case .intro: return 0
        case .leg(let index): return counts[index]
        case .end: return recap.photoCount
        case .hold(let index):
            let before = CGFloat(index > 0 ? counts[index - 1] : 0)
            return Int(before.mixed(with: CGFloat(counts[index]), (elapsed / 1.1).eased).rounded())
        }
    }

    // MARK: - Camera

    static let overview = RecapCamera(
        target: CGPoint(x: RecapMap.size.width / 2, y: RecapMap.size.height / 2),
        zoom: 0.4, rotation: 0, tilt: 0, anchorY: 420
    )

    // Xoay nhẹ để đoạn sắp đi hướng lên trên
    private static func rotations(of path: RecapPath?) -> [CGFloat] {
        guard let path else { return [] }
        let points = path.stopDistances.map { path.position(at: $0).point }
        return points.indices.map { index in
            guard index + 1 < points.count else { return 0 }
            let angle = -atan2(points[index + 1].x - points[index].x, points[index].y - points[index + 1].y) * 180 / .pi
            return min(40, max(-40, angle / 2))
        }
    }

    private func camera(atStop index: Int, path: RecapPath, held: CGFloat) -> RecapCamera {
        RecapCamera(
            target: path.position(at: path.stopDistances[index]).point,
            zoom: 1.5, rotation: rotations[index] + 5 * held, tilt: 52, anchorY: 588
        )
    }

    private func camera(at step: RecapFrame.Step, _ progress: CGFloat, distance: CGFloat, path: RecapPath) -> RecapCamera {
        switch step {
        case .intro:
            return Self.overview.mixed(with: camera(atStop: 0, path: path, held: 0), ((progress - 0.4) / 0.6).eased)
        case .hold(let index):
            return camera(atStop: index, path: path, held: progress)
        case .leg(let index):
            return legCamera(index, progress, distance: distance, path: path)
        case .end:
            return camera(atStop: recap.stops.count - 1, path: path, held: 1).mixed(with: Self.overview, progress.eased)
        }
    }

    private func legCamera(_ index: Int, _ progress: CGFloat, distance: CGFloat, path: RecapPath) -> RecapCamera {
        let bump = sin(.pi * progress)
        var camera = camera(atStop: index, path: path, held: 1)
            .mixed(with: camera(atStop: index + 1, path: path, held: 0), progress.eased)
        // Nhìn vào khoảng giữa đoạn trước và sau để máy quay không giật theo từng khúc cua
        let around = (-4...6).map { path.position(at: distance + CGFloat($0) * 14).point }
        let average = CGPoint(
            x: around.map(\.x).reduce(0, +) / CGFloat(around.count),
            y: around.map(\.y).reduce(0, +) / CGFloat(around.count)
        )
        camera.target = path.position(at: distance).point.mixed(with: average, bump * 0.9)
        // Đoạn càng dài thì lùi ra càng xa
        camera.zoom -= min(0.8, (path.stopDistances[index + 1] - path.stopDistances[index]) / 1_000) * bump
        camera.tilt += 3 * bump
        camera.anchorY -= 98 * min((progress / 0.4).eased, 1 - ((progress - 0.62) / 0.38).eased)
        return camera
    }
}
