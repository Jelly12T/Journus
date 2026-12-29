import Combine
import Foundation

final class PlacePinViewModel {

    @Published private(set) var suggestedName: String?
    @Published private(set) var errorMessage: String?

    var name = "" {
        didSet { errorMessage = nil }
    }

    private let dependency: Dependency<PlacePinData>
    private let router: PlacePinRouting
    private var nameTask: Task<Void, Never>?

    init(dependency: Dependency<PlacePinData>, router: PlacePinRouting) {
        self.dependency = dependency
        self.router = router
    }

    var center: GeoPoint? { dependency.data.center }

    // MARK: - Pin

    func move(to point: GeoPoint) {
        suggestedName = nil
        nameTask?.cancel()
        nameTask = Task { [weak self] in
            // Đợi bản đồ đứng yên, 0,5 giây
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled else { return }
            let name = await self?.dependency.services.capture.name(at: point)
            guard !Task.isCancelled else { return }
            self?.suggestedName = name
        }
    }

    func add(at point: GeoPoint) {
        let typed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let name = typed.isEmpty ? suggestedName : typed else {
            errorMessage = "Đặt tên nơi này trước đã."
            return
        }
        let place = FoundPlace(name: name, address: nil, point: point)
        router.close { [onAdd = dependency.data.onAdd] in onAdd(place) }
    }

    func close() {
        router.close {}
    }
}
