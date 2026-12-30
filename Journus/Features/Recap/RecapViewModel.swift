import Combine
import UIKit

final class RecapViewModel {

    enum State {
        case loading
        case ready(RecapScene)
        case failed
    }

    @Published private(set) var state = State.loading
    @Published private(set) var isPlaying = false
    @Published private(set) var time: TimeInterval = 0

    private let dependency: Dependency<RecapData>
    private let router: RecapRouting
    private var loadTask: Task<Void, Never>?
    private var resumesAfterSeek = false
    private var videoURL: URL?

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

    // MARK: - Video

    func share() {
        withVideo { [weak self] in self?.router.share($0) }
    }

    func saveVideo() {
        withVideo { [weak self] url in
            Task {
                let assetID = await PhotoLibrary.save(url, isVideo: true, takenAt: Date(), point: nil)
                self?.router.showMessage(
                    assetID == nil
                        ? "Chưa lưu được. Bạn kiểm tra máy còn chỗ và Journus được thêm ảnh trong Cài đặt nhé."
                        : "Đã lưu video vào Thư viện ảnh."
                )
            }
        }
    }

    // Làm một lần rồi giữ lại cho lần bấm sau
    private func withVideo(_ action: @escaping (URL) -> Void) {
        guard case .ready(let scene) = state else { return }
        pause()
        if let videoURL, FileManager.default.fileExists(atPath: videoURL.path) { return action(videoURL) }
        router.openVideo(with: dependency.with(RecapVideoData(scene: scene, cover: cover) { [weak self] url in
            self?.videoURL = url
            action(url)
        }))
    }

    // MARK: - Actions

    func close() {
        loadTask?.cancel()
        isPlaying = false
        router.close()
    }
}
