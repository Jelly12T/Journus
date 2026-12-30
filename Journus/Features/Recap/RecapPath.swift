import MapKit

// MARK: - RecapMap

// Đổi vị trí thật sang vị trí trên tấm bản đồ
struct RecapMap {

    static let size = CGSize(width: 1800, height: 2200)
    // Cả đường đi nằm gọn trong ô vuông ở giữa bản đồ
    private static let routeSide: Double = 700
    // Các nơi quá gần nhau thì vẫn giữ khung rộng chừng này, đơn vị mét
    private static let minSpan: Double = 1_500

    let mapRect: MKMapRect
    private let scale: Double

    init(points: [GeoPoint]) {
        let spots = points.map { MKMapPoint($0.coordinate) }
        let box = spots.reduce(MKMapRect.null) { $0.union(MKMapRect(origin: $1, size: MKMapSize(width: 0, height: 0))) }
        let minSide = Self.minSpan * MKMapPointsPerMeterAtLatitude(points.first?.latitude ?? 0)
        scale = Self.routeSide / max(box.width, box.height, minSide)
        let size = MKMapSize(width: Self.size.width / scale, height: Self.size.height / scale)
        mapRect = MKMapRect(x: box.midX - size.width / 2, y: box.midY - size.height / 2, width: size.width, height: size.height)
    }

    func position(of point: GeoPoint) -> CGPoint {
        let spot = MKMapPoint(point.coordinate)
        return CGPoint(x: (spot.x - mapRect.minX) * scale, y: (spot.y - mapRect.minY) * scale)
    }
}

// MARK: - RecapPath

struct RecapPath {

    struct Node {
        let position: CGPoint
        // Quãng đường từ đầu, tính trên bản đồ
        let distance: CGFloat
        // Nói về đoạn nối từ điểm trước tới điểm này
        let isHidden: Bool
        let isDashed: Bool
    }

    private static let nodesPerLeg = 80

    let nodes: [Node]
    let stopDistances: [CGFloat]
    let kilometers: Double

    var length: CGFloat { nodes.last?.distance ?? 0 }

    init(legs: [RecapLeg], stays: [GeoPoint], map: RecapMap) {
        var nodes: [Node] = []
        var stopDistances: [CGFloat] = [0]
        for leg in legs {
            let points = Self.evenPoints(of: leg.points)
            for (index, point) in points.enumerated() where nodes.isEmpty || index > 0 {
                let position = map.position(of: point)
                let last = nodes.last
                let isHidden = index > 0 && Self.isNearStay(from: points[index - 1], to: point, stays: stays)
                nodes.append(Node(
                    position: position,
                    distance: last.map { $0.distance + hypot(position.x - $0.position.x, position.y - $0.position.y) } ?? 0,
                    isHidden: isHidden,
                    isDashed: leg.isDashed
                ))
            }
            stopDistances.append(nodes.last?.distance ?? 0)
        }
        self.nodes = nodes
        self.stopDistances = stopDistances
        kilometers = legs.map(\.length).reduce(0, +) / 1_000
    }

    func position(at distance: CGFloat) -> (point: CGPoint, next: Int) {
        guard let first = nodes.first, let last = nodes.last else { return (.zero, 0) }
        guard distance > 0 else { return (first.position, min(1, nodes.count - 1)) }
        guard distance < last.distance else { return (last.position, nodes.count - 1) }
        var low = 0
        var high = nodes.count - 1
        while high - low > 1 {
            let middle = (low + high) / 2
            if nodes[middle].distance <= distance { low = middle } else { high = middle }
        }
        let from = nodes[low], to = nodes[high]
        let ratio = (distance - from.distance) / max(to.distance - from.distance, .ulpOfOne)
        return (from.position.mixed(with: to.position, ratio), high)
    }

    // MARK: - Helpers

    // Rải điểm đều nhau để đường chạy với tốc độ đều
    private static func evenPoints(of points: [GeoPoint]) -> [GeoPoint] {
        let lengths = zip(points, points.dropFirst()).map { $0.distance(to: $1) }
        let total = lengths.reduce(0, +)
        guard total > 0, let last = points.last else { return points }
        var result: [GeoPoint] = []
        var index = 0
        var passed = 0.0
        for step in 0..<nodesPerLeg {
            let target = total * Double(step) / Double(nodesPerLeg)
            while index < lengths.count - 1, passed + lengths[index] < target {
                passed += lengths[index]
                index += 1
            }
            let ratio = lengths[index] > 0 ? (target - passed) / lengths[index] : 0
            let from = points[index], to = points[index + 1]
            result.append(GeoPoint(
                latitude: from.latitude + (to.latitude - from.latitude) * ratio,
                longitude: from.longitude + (to.longitude - from.longitude) * ratio
            ))
        }
        return result + [last]
    }

    // Đo tới cả đoạn chứ không chỉ hai đầu, vì đoạn dài có thể cắt ngang chỗ ở
    private static func isNearStay(from: GeoPoint, to: GeoPoint, stays: [GeoPoint]) -> Bool {
        let a = MKMapPoint(from.coordinate), b = MKMapPoint(to.coordinate)
        let dx = b.x - a.x, dy = b.y - a.y
        let square = dx * dx + dy * dy
        return stays.contains { stay in
            let spot = MKMapPoint(stay.coordinate)
            let ratio = square > 0 ? min(1, max(0, ((spot.x - a.x) * dx + (spot.y - a.y) * dy) / square)) : 0
            return MKMapPoint(x: a.x + dx * ratio, y: a.y + dy * ratio).distance(to: spot) <= AppDefaults.stayHiddenRadius
        }
    }
}

// MARK: - Math

extension CGFloat {
    var clamped: CGFloat { Swift.min(1, Swift.max(0, self)) }
    // Chậm ở hai đầu, nhanh ở giữa
    var eased: CGFloat { clamped * clamped * (3 - 2 * clamped) }
    // Vọt qua đích một chút rồi lùi lại
    var popped: CGFloat {
        let value = clamped - 1
        return 1 + 2.2 * value * value * value + 1.2 * value * value
    }

    func mixed(with other: CGFloat, _ ratio: CGFloat) -> CGFloat { self + (other - self) * ratio }
}

extension CGPoint {
    func mixed(with other: CGPoint, _ ratio: CGFloat) -> CGPoint {
        CGPoint(x: x.mixed(with: other.x, ratio), y: y.mixed(with: other.y, ratio))
    }
}
