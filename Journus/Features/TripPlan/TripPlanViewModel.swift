import Combine
import UIKit

final class TripPlanViewModel {

    @Published private(set) var trip: Trip?
    @Published private(set) var isEmpty = true
    @Published private(set) var days: [CalendarDay?] = []
    @Published private(set) var rows: [PlanRow] = []
    @Published private(set) var directionsTitle = "Chỉ đường"
    @Published private(set) var removedPlace: Place?
    private(set) var selectedDay: CalendarDay?

    private let dependency: Dependency<TripPlanData>
    private let router: TripPlanRouting
    private var nextPlace: Place?
    private var undoTask: Task<Void, Never>?
    private var cancellables = Set<AnyCancellable>()

    private var services: AppServices { dependency.services }

    init(dependency: Dependency<TripPlanData>, router: TripPlanRouting) {
        self.dependency = dependency
        self.router = router
        let tripID = dependency.data.tripID
        if let trip = services.trips.trips.first(where: { $0.id == tripID }) {
            selectedDay = firstDay(of: trip)
        }
        dependency.data.onSelectDay(selectedDay)
        services.trips.tripsPublisher.map { _ in }
            .merge(with: services.places.publisher.map { _ in }, services.photos.publisher.map { _ in })
            .sink { [weak self] in self?.refresh() }
            .store(in: &cancellables)
        services.location.updates
            .sink { [weak self] in self?.showDirectionsTitle() }
            .store(in: &cancellables)
    }

    // MARK: - Lifecycle

    func start() {
        services.location.startIfAllowed(for: self)
        refresh()
    }

    func stop() {
        services.location.stop(for: self)
    }

    // MARK: - Content

    private func firstDay(of trip: Trip) -> CalendarDay? {
        guard let dates = trip.dates else { return nil }
        let today = CalendarDay(date: Date(), timeZone: trip.timeZone)
        return dates.contains(today) ? today : dates.start
    }

    private func refresh() {
        guard let trip = services.trips.trips.first(where: { $0.id == dependency.data.tripID }) else { return }
        let userID = services.session.user?.id
        let places = services.places.places(in: trip.id)
        let photos = services.photos.all.filter { $0.tripID == trip.id && $0.isVisible(to: userID) }
        let next = services.places.next(in: trip, visited: Set(photos.compactMap(\.placeID)))
        let builder = PlanBuilder(
            trip: trip,
            places: places,
            photos: photos,
            nextID: next?.id,
            today: CalendarDay(date: Date(), timeZone: trip.timeZone)
        )
        let days = builder.days()
        if !days.contains(selectedDay) {
            selectedDay = firstDay(of: trip)
            dependency.data.onSelectDay(selectedDay)
        }
        nextPlace = next
        showDirectionsTitle()
        self.trip = trip
        self.days = days
        isEmpty = places.isEmpty
        rows = builder.rows(on: selectedDay)
    }

    private func showDirectionsTitle() {
        var title = "Chỉ đường"
        if let nextPlace, let point = services.location.point {
            title += ", \(DistanceText.short(for: nextPlace.point.distance(to: point)))"
        }
        guard title != directionsTitle else { return }
        directionsTitle = title
    }

    func image(for photo: Photo) async -> UIImage? {
        await services.photos.loadImage(for: photo)
    }

    // MARK: - Texts

    func countdown(for trip: Trip) -> (number: String, caption: String)? {
        switch trip.phase() {
        case .idea: nil
        case .upcoming(let daysLeft): ("\(daysLeft)", "ngày nữa là đi")
        case .ongoing(let day, let total): ("\(day)", "là ngày hôm nay, trên \(total) ngày")
        case .finished: ("\(placeCount(of: trip))", "nơi trong lịch trình")
        }
    }

    func addTitle(for trip: Trip) -> String {
        placeCount(of: trip) == 0 ? "Thêm nơi đầu tiên" : "Thêm nơi"
    }

    private func placeCount(of trip: Trip) -> Int {
        services.places.places(in: trip.id).count
    }

    func canPickDates(of trip: Trip) -> Bool {
        trip.exit(for: services.session.user?.id) == .delete
    }

    // MARK: - Actions

    func select(_ day: CalendarDay?) {
        selectedDay = day
        dependency.data.onSelectDay(day)
        refresh()
    }

    func edit(_ place: Place) {
        let data = PlaceEditData(place: place, days: trip?.dates?.days ?? []) { [weak self] in self?.remove(place) }
        router.openPlaceEdit(with: dependency.with(data))
    }

    func openDirections(to place: Place) {
        router.openDirections(to: place)
    }

    func openPhoto(_ photo: Photo) {
        dependency.data.onOpenPhoto(photo.id)
    }

    // MARK: - Remove

    private func remove(_ place: Place) {
        guard setRemovedAt(Date(), of: place) else { return }
        removedPlace = place
        undoTask?.cancel()
        undoTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(AppDefaults.undoDelay))
            guard !Task.isCancelled else { return }
            self?.removedPlace = nil
        }
    }

    func undoRemove() {
        guard let place = removedPlace, setRemovedAt(nil, of: place) else { return }
        undoTask?.cancel()
        removedPlace = nil
    }

    private func setRemovedAt(_ date: Date?, of place: Place) -> Bool {
        guard var current = services.places.all.first(where: { $0.id == place.id }) else { return false }
        current.removedAt = date
        do {
            try services.places.save(current)
            return true
        } catch {
            router.showError("Chưa lưu được. Bạn thử lại nhé.")
            return false
        }
    }

    // MARK: - Empty

    func pickDates() {
        guard let trip, canPickDates(of: trip) else { return }
        let data = TripDatesData(dates: trip.dates) { [weak self] dates in
            do {
                try self?.services.changeDates(of: trip, to: dates)
            } catch {
                self?.router.showError("Chưa lưu được. Bạn thử lại nhé.")
            }
        }
        router.openDates(with: dependency.with(data))
    }

    func addPlace() {
        dependency.data.onAddPlace()
    }

    func inviteFriends() {
        dependency.data.onInvite()
    }
}
