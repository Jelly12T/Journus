import Combine
import Foundation

final class RecapVideoViewModel {

    @Published private(set) var progress: Double = 0

    private let dependency: Dependency<RecapVideoData>
    private let router: RecapVideoRouting
    private var task: Task<Void, Never>?
    private var isStopped = false

    init(dependency: Dependency<RecapVideoData>, router: RecapVideoRouting) {
        self.dependency = dependency
        self.router = router
    }

    // MARK: - Texts

    var title: String { "Hồi ức \(dependency.data.scene.recap.trip.name)" }
    var subtitle: String { "Video \(Int(AppDefaults.recapDuration)) giây" }

    func progressText(_ progress: Double) -> String {
        "Đang làm video, \(Int(progress * 100))%"
    }

    // MARK: - Export

    func start() {
        guard task == nil, !isStopped else { return }
        progress = 0
        let data = dependency.data
        task = Task { [weak self] in
            do {
                let url = try RecapVideoFile.make(named: self?.title ?? "")
                try await RecapVideoExporter().export(data.scene, cover: data.cover, to: url) { self?.progress = $0 }
                guard !Task.isCancelled else { return }
                self?.finish(url)
            } catch {
                guard !Task.isCancelled else { return }
                self?.fail()
            }
        }
    }

    // iOS không cho vẽ khi app nằm nền, nên dừng lại và làm lại từ đầu lúc quay vào
    func pause() {
        task?.cancel()
        task = nil
    }

    func stop() {
        isStopped = true
        pause()
    }

    func close() {
        stop()
        router.close(completion: nil)
    }

    private func finish(_ url: URL) {
        isStopped = true
        let onDone = dependency.data.onDone
        router.close { onDone(url) }
    }

    private func fail() {
        isStopped = true
        router.showError("Chưa làm được video. Bạn thử lại nhé.") { [weak self] in self?.close() }
    }
}

// MARK: - RecapVideoFile

enum RecapVideoFile {

    // Tên tệp hiện trong bảng chia sẻ. Bản làm lần trước thì bỏ
    static func make(named name: String) throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appending(path: "recap", directoryHint: .isDirectory)
        try? FileManager.default.removeItem(at: folder)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let safeName = name.components(separatedBy: CharacterSet(charactersIn: "/:\\").union(.newlines)).joined(separator: "-")
        return folder.appending(path: "\(safeName).mp4")
    }
}
