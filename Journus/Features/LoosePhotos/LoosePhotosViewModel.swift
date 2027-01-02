import Combine
import UIKit

final class LoosePhotosViewModel {

    struct Section {
        let day: CalendarDay
        let photos: [Photo]

        var ids: Set<UUID> { Set(photos.map(\.id)) }
    }

    private enum Change {
        case removed(Set<UUID>)
        case moved(Set<UUID>)
    }

    @Published private(set) var sections: [Section] = []
    @Published private(set) var selectedIDs: Set<UUID> = []
    @Published private(set) var notice: String?

    private let dependency: Dependency<LoosePhotosData>
    private let router: LoosePhotosRouting
    private var change: Change?
    private var undoTask: Task<Void, Never>?

    private var services: AppServices { dependency.services }
    private var allIDs: Set<UUID> { sections.reduce(into: []) { $0.formUnion($1.ids) } }

    init(dependency: Dependency<LoosePhotosData>, router: LoosePhotosRouting) {
        self.dependency = dependency
        self.router = router
    }

    // MARK: - Content

    var moveTitle: String {
        selectedIDs.isEmpty ? "Đưa hết vào chuyến" : "Đưa \(selectedIDs.count) ảnh vào chuyến"
    }

    func refresh() {
        var photos = services.photos.loosePhotos(of: services.session.user?.id)
        if case .removed(let ids) = change {
            photos.removeAll { ids.contains($0.id) }
        }
        sections = Self.sections(of: photos)
        selectedIDs.formIntersection(allIDs)
    }

    static func sections(of photos: [Photo]) -> [Section] {
        Dictionary(grouping: photos) { CalendarDay(date: $0.takenAt, timeZone: $0.timeZone) }
            .sorted { $0.key > $1.key }
            .map { Section(day: $0.key, photos: $0.value.sorted { $0.takenAt < $1.takenAt }) }
    }

    func timeText(of photo: Photo) -> String {
        Place.timeText(photo.takenAt.minuteOfDay(in: photo.timeZone))
    }

    func image(for photo: Photo) async -> UIImage? {
        await services.photos.loadImage(for: photo)
    }

    // MARK: - Select

    func isSelected(_ section: Section) -> Bool {
        section.ids.isSubset(of: selectedIDs)
    }

    func toggle(_ photo: Photo) {
        finishChange()
        selectedIDs.formSymmetricDifference([photo.id])
    }

    func toggle(_ section: Section) {
        finishChange()
        if isSelected(section) {
            selectedIDs.subtract(section.ids)
        } else {
            selectedIDs.formUnion(section.ids)
        }
    }

    // MARK: - Actions

    func close() {
        router.close()
    }

    func removeSelected() {
        guard !selectedIDs.isEmpty else { return }
        finishChange()
        let ids = selectedIDs
        show(.removed(ids), notice: "Đã xoá \(ids.count) ảnh")
    }

    func pickTrip() {
        finishChange()
        let ids = selectedIDs.isEmpty ? allIDs : selectedIDs
        let userID = services.session.user?.id
        let trips = TripSorter.sorted(services.trips.trips.filter { $0.isVisible(to: userID) })
        guard !trips.isEmpty else { return createTrip(with: ids) }
        let data = TripPickData(
            trips: trips,
            onPick: { [weak self] in self?.move(ids, to: $0) },
            onCreate: { [weak self] in self?.createTrip(with: ids) }
        )
        router.openTripPick(with: dependency.with(data))
    }

    private func createTrip(with ids: Set<UUID>) {
        router.openNewTrip(with: dependency.with(TripNewData(loosePhotoIDs: ids)))
    }

    private func move(_ ids: Set<UUID>, to trip: Trip) {
        do {
            try services.capture.move(ids, toTrip: trip.id)
            show(.moved(ids), notice: "Đã đưa vào \(trip.name)")
            Task { [capture = services.capture] in await capture.fillMissingNames() }
        } catch {
            refresh()
            router.showMessage("Chưa lưu được. Bạn thử lại nhé.")
        }
    }

    // MARK: - Undo

    private func show(_ change: Change, notice: String) {
        self.change = change
        self.notice = notice
        refresh()
        undoTask?.cancel()
        undoTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(AppDefaults.undoDelay))
            guard !Task.isCancelled else { return }
            self?.finishChange()
        }
    }

    func undo() {
        undoTask?.cancel()
        if case .moved(let ids) = change {
            do {
                try services.capture.moveOut(ids)
            } catch {
                router.showMessage("Chưa lưu được. Bạn thử lại nhé.")
            }
        }
        change = nil
        notice = nil
        refresh()
    }

    func finishChange() {
        undoTask?.cancel()
        if case .removed(let ids) = change {
            services.photos.remove { ids.contains($0.id) }
        }
        change = nil
        if notice != nil { notice = nil }
    }
}
