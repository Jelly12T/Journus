import Combine
import UIKit

final class RecapViewModel {

    enum State {
        case loading
        case ready(RecapScene)
        case failed
    }

    struct Stat {
        let value: String
        let title: String
    }

    @Published private(set) var state = State.loading
    @Published private(set) var isPlaying = false
    @Published private(set) var time: TimeInterval = 0

    private let dependency: Dependency<RecapData>
    private let router: RecapRouting
    private var loadTask: Task<Void, Never>?
    private var resumesAfterSeek = false

    private var services: AppServices { dependency.services }
    private var trip: Trip? { services.trips.trips.first { $0.id == dependency.data.tripID } }

    init(dependency: Dependency<RecapData>, router: RecapRouting) {
        self.dependency = dependency
        self.router = router
    }

    // MARK: - Load

    // Người bật Giảm chuyển động thì vào thẳng khung cuối, muốn xem thì bấm chạy
    func load(autoplays: Bool) {
        guard loadTask == nil else { return }
        let loader = RecapSceneLoader(services: services)
        guard let recap = loader.recap(ofTrip: dependency.data.tripID) else { return state = .failed }
        loadTask = Task { [weak self] in
            let scene = await loader.scene(of: recap)
            guard !Task.isCancelled, let self else { return }
            state = .ready(scene)
            time = autoplays ? 0 : scene.director.duration
            isPlaying = autoplays
        }
    }

    // MARK: - Content

    var cover: UIImage? { services.cover(ofTrip: dependency.data.tripID) }
    var tripName: String { trip?.name ?? "" }

    private var duration: TimeInterval { AppDefaults.recapDuration }
    var progress: CGFloat { CGFloat(time / duration) }

    func clockText(of date: Date) -> String {
        let parts = Calendar.gregorian(in: trip?.timeZone ?? .current).dateComponents([.day, .month, .year, .hour, .minute], from: date)
        return String(
            format: "%02d %02d '%02d  %02d:%02d",
            parts.day ?? 0, parts.month ?? 0, (parts.year ?? 0) % 100, parts.hour ?? 0, parts.minute ?? 0
        )
    }

    func kilometersText(at distance: CGFloat, of path: RecapPath) -> String {
        let done = path.length > 0 ? Double(distance / path.length) : 0
        return String(format: "%.1f", path.kilometers * done).replacingOccurrences(of: ".", with: ",")
    }

    func stats(of scene: RecapScene) -> [Stat] {
        let recap = scene.recap
        var stats = [Stat(value: "\(recap.dayCount)", title: "ngày")]
        if recap.placeCount > 0 { stats.append(Stat(value: "\(recap.placeCount)", title: "nơi")) }
        if let path = scene.path { stats.append(Stat(value: "~\(Int(path.kilometers.rounded()))", title: "km")) }
        return stats + [Stat(value: "\(recap.photoCount)", title: "ảnh")]
    }

    // MARK: - Playback

    func tick(_ delta: TimeInterval) {
        guard isPlaying else { return }
        time = min(duration, time + delta)
        if time >= duration { isPlaying = false }
    }

    func togglePlay() {
        guard case .ready = state else { return }
        if isPlaying { return isPlaying = false }
        if time >= duration { time = 0 }
        isPlaying = true
    }

    func pause() {
        isPlaying = false
    }

    func replay() {
        time = 0
        isPlaying = true
    }

    func beginSeek() {
        resumesAfterSeek = isPlaying
        isPlaying = false
    }

    func seek(to progress: CGFloat) {
        time = duration * Double(progress)
    }

    func endSeek() {
        if resumesAfterSeek, time < duration { isPlaying = true }
        resumesAfterSeek = false
    }

    // MARK: - Actions

    func close() {
        loadTask?.cancel()
        isPlaying = false
        router.close()
    }
}
