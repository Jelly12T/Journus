import Combine
import Foundation

// Chưa có server nên giả vờ tải lên: chờ một lát rồi coi như cả nhóm đã thấy
final class MockPhotoUploader {

    private let photos: PhotoServicing
    private let delay: Duration
    private var sendingIDs: Set<UUID> = []
    private var cancellables = Set<AnyCancellable>()

    init(photos: PhotoServicing, delay: Duration = .milliseconds(1_500)) {
        self.photos = photos
        self.delay = delay
    }

    func start() {
        photos.publisher
            .sink { [weak self] in self?.send($0.filter(\.isWaitingToSend)) }
            .store(in: &cancellables)
    }

    // MARK: - Send

    private func send(_ waiting: [Photo]) {
        for id in waiting.map(\.id) where sendingIDs.insert(id).inserted {
            Task { [weak self, delay] in
                try? await Task.sleep(for: delay)
                self?.finish(id)
            }
        }
    }

    // Trong lúc chờ, ảnh có thể đã bị gỡ hoặc đổi sang Chỉ mình tôi
    private func finish(_ id: UUID) {
        sendingIDs.remove(id)
        guard var photo = photos.all.first(where: { $0.id == id }), photo.isWaitingToSend else { return }
        photo.upload = .done
        try? photos.save(photo)
    }
}
