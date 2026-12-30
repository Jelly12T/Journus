import Combine
import UIKit

final class PlaceAddViewModel {

    struct Item {
        let name: String
        let detail: String
        let isAdded: Bool
        let isLocked: Bool
    }

    @Published private(set) var items: [Item] = []
    @Published private(set) var heading = ""
    @Published private(set) var status = ""
    @Published private(set) var hasAdded = false
    @Published private(set) var day: CalendarDay?

    var cover: UIImage? { services.cover(ofTrip: tripID) }

    let days: [CalendarDay]

    private let dependency: Dependency<PlaceAddData>
    private let router: PlaceAddRouting
    private let trip: Trip?
    private var text = ""
    private var found: [FoundPlace] = []
    private var hasNearby = false
    private var addedIDs: Set<UUID> = []
    private var searchTask: Task<Void, Never>?
    private var cancellables = Set<AnyCancellable>()

    private var services: AppServices { dependency.services }
    private var tripID: UUID { dependency.data.tripID }

    init(dependency: Dependency<PlaceAddData>, router: PlaceAddRouting) {
        self.dependency = dependency
        self.router = router
        trip = dependency.services.trips.trips.first { $0.id == dependency.data.tripID }
        days = trip?.dates?.days ?? []
        day = dependency.data.day ?? days.first
        services.places.publisher
            .sink { [weak self] _ in self?.showItems() }
            .store(in: &cancellables)
        services.location.updates
            .sink { [weak self] in self?.showNearbyIfNeeded() }
            .store(in: &cancellables)
    }

    // MARK: - Search

    func start() {
        services.location.startIfAllowed(for: self)
        search(text)
    }

    func stop() {
        searchTask?.cancel()
        services.location.stop(for: self)
    }

    private func showNearbyIfNeeded() {
        guard text.isEmpty, !hasNearby, services.location.point != nil else { return }
        hasNearby = true
        search(text)
    }

    func search(_ newText: String) {
        text = newText.trimmingCharacters(in: .whitespacesAndNewlines)
        searchTask?.cancel()
        searchTask = Task { [weak self, text] in
            // Đợi gõ xong, 0,3 giây
            try? await Task.sleep(for: .milliseconds(text.isEmpty ? 0 : 300))
            guard !Task.isCancelled else { return }
            await self?.load(text)
        }
    }

    private func load(_ text: String) async {
        do {
            let result = try await results(for: text)
            guard !Task.isCancelled else { return }
            found = result.places
            heading = result.heading
        } catch {
            guard !Task.isCancelled else { return }
            found = []
            heading = "Chưa tìm được. Bạn kiểm tra mạng nhé."
        }
        showItems()
    }

    private func results(for text: String) async throws -> (places: [FoundPlace], heading: String) {
        if let link = MapLink.url(in: text) {
            let place = try await services.placeSearch.place(from: link)
            return (place.map { [$0] } ?? [], place == nil ? "Không đọc được link này" : "Chạm để thêm")
        }
        if !text.isEmpty {
            let places = try await services.placeSearch.search(text, near: tripCenter ?? services.location.point)
            return (places, places.isEmpty ? "Không tìm thấy nơi này. Bạn ghim trên bản đồ nhé." : "Chạm để thêm")
        }
        if let point = services.location.point {
            hasNearby = true
            return (try await services.placeSearch.nearby(point), "Gần chỗ bạn")
        }
        if let tripCenter {
            return (try await services.placeSearch.nearby(tripCenter), "Gần các nơi trong chuyến")
        }
        return ([], "")
    }

    private var tripCenter: GeoPoint? {
        let points = services.places.places(in: tripID).map(\.point)
        guard !points.isEmpty else { return nil }
        return GeoPoint(
            latitude: points.map(\.latitude).reduce(0, +) / Double(points.count),
            longitude: points.map(\.longitude).reduce(0, +) / Double(points.count)
        )
    }

    // MARK: - Content

    func pick(_ day: CalendarDay?) {
        self.day = day
        showItems()
    }

    private func showItems() {
        let dayText = day.map { " ở \($0.chipText)" } ?? " trong chuyến"
        items = found.map { place in
            let existing = services.places.duplicate(of: place, in: tripID, day: day)
            let isLocked = existing.map { !addedIDs.contains($0.id) } ?? false
            let distance = services.location.point.map { DistanceText.short(for: place.point.distance(to: $0)) }
            return Item(
                name: place.name,
                detail: isLocked ? "Đã có\(dayText)" : [place.address, distance].compactMap { $0 }.joined(separator: ", "),
                isAdded: existing != nil,
                isLocked: isLocked
            )
        }
        let count = services.places.places(in: tripID).filter { addedIDs.contains($0.id) && $0.day == day }.count
        status = count == 0 ? "" : "Đã thêm \(count) nơi vào \(day?.chipText ?? "chuyến")"
        hasAdded = !addedIDs.isEmpty
    }

    // MARK: - Add

    func toggle(at index: Int) {
        guard found.indices.contains(index) else { return }
        let place = found[index]
        guard let existing = services.places.duplicate(of: place, in: tripID, day: day) else { return add(place) }
        guard addedIDs.contains(existing.id) else { return }
        do {
            addedIDs.remove(existing.id)
            try services.places.remove { $0.id == existing.id }
        } catch {
            addedIDs.insert(existing.id)
            router.showMessage("Chưa lưu được. Bạn thử lại nhé.")
        }
    }

    private func add(_ found: FoundPlace) {
        let isFirst = !services.places.all.contains { $0.tripID == tripID }
        var place = Place(
            tripID: tripID,
            name: found.name,
            point: found.point,
            day: day,
            order: services.places.nextOrder(in: tripID, day: day),
            source: .planned
        )
        place.mapRef = found.mapRef
        place.isStay = found.isStay
        do {
            addedIDs.insert(place.id)
            try services.places.save(place)
        } catch {
            addedIDs.remove(place.id)
            return router.showMessage("Chưa lưu được. Bạn thử lại nhé.")
        }
        if isFirst, let timeZone = found.timeZone, var trip = services.trips.trips.first(where: { $0.id == tripID }) {
            trip.timeZoneID = timeZone.identifier
            try? services.trips.save(trip)
        }
    }

    func pinOnMap() {
        let data = PlacePinData(center: tripCenter ?? services.location.point) { [weak self] in self?.addPinned($0) }
        router.openPin(with: dependency.with(data))
    }

    private func addPinned(_ place: FoundPlace) {
        found.insert(place, at: 0)
        if services.places.duplicate(of: place, in: tripID, day: day) == nil {
            add(place)
        } else {
            showItems()
        }
    }

    func close() {
        router.close()
    }
}
