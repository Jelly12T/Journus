import Combine
import UIKit

final class ImportPhotosViewModel {

    struct Group {
        let title: String
        let detail: String
        let previewIDs: [String]
        let isOn: Bool
    }

    struct Missing {
        let title: String
        let hint: String
        let buttonTitle: String?
    }

    enum State {
        case loading
        case ready
        case empty
        case adding(done: Int, total: Int)
    }

    @Published private(set) var state: State = .loading
    @Published private(set) var title = ""
    @Published private(set) var groups: [Group] = []
    @Published private(set) var missing: Missing?
    @Published private(set) var selectedCount = 0
    @Published private(set) var ambientImage: UIImage?

    private let dependency: Dependency<ImportPhotosData>
    private let router: ImportPhotosRouting
    private var plan = ImportPlan()
    private var disabled: Set<Int> = []
    private var missingPlace: Place?
    private var isManual = false
    private var longVideoCount = 0

    private var services: AppServices { dependency.services }
    private var trip: Trip? { services.trips.trips.first { $0.id == dependency.data.tripID } }

    init(dependency: Dependency<ImportPhotosData>, router: ImportPhotosRouting) {
        self.dependency = dependency
        self.router = router
    }

    // MARK: - Load

    func start() {
        Task {
            guard let trip, let dates = trip.dates, await services.importer.requestAccess() else { return pick() }
            let start = dates.start.date(in: trip.timeZone)
            let end = dates.end.adding(days: 1).date(in: trip.timeZone)
            show(services.importer.items(from: start, to: end))
        }
    }

    func pick() {
        router.pickPhotos { [weak self] results in
            guard let self else { return }
            guard !results.isEmpty else {
                if plan.groups.isEmpty && plan.missing.isEmpty { close() }
                return
            }
            isManual = true
            state = .loading
            Task {
                self.services.importer.cleanUp()
                self.show(await self.services.importer.items(from: results))
            }
        }
    }

    private func show(_ batch: ImportBatch) {
        guard let trip else { return }
        let items = batch.items.filter { !isAdded($0) }
        plan = ImportPlanner(trip: trip, places: services.places.places(in: trip.id)).plan(items)
        disabled = []
        missingPlace = nil
        longVideoCount = batch.longVideoCount
        title = isManual ? "\(items.count) ảnh bạn đã chọn" : "\(items.count) ảnh của chuyến này còn nằm trong máy"
        state = items.isEmpty ? .empty : .ready
        showGroups()
        guard let firstID = groups.first?.previewIDs.first else { return }
        Task { ambientImage = await thumbnail(of: firstID) }
    }

    private func isAdded(_ item: ImportItem) -> Bool {
        services.photos.all.contains { photo in
            if let assetID = photo.assetID { return assetID == item.id }
            return photo.source != .library
                && photo.authorID == services.session.user?.id
                && abs(photo.takenAt.timeIntervalSince(item.takenAt)) < 1
        }
    }

    // MARK: - Content

    private func showGroups() {
        guard let trip else { return }
        groups = plan.groups.enumerated().map { index, group in
            Group(
                title: group.place?.name ?? "Ngoài lịch trình",
                detail: detail(of: group, in: trip),
                previewIDs: group.items.prefix(3).map(\.id),
                isOn: !disabled.contains(index)
            )
        }
        missing = plan.missing.isEmpty ? nil : Missing(
            title: "\(plan.missing.count) ảnh thiếu vị trí",
            hint: missingPlace.map { "Dán vào \($0.name)" } ?? (isManual ? "Vẫn thêm được, chưa rõ nơi" : "Không chọn cũng được"),
            buttonTitle: services.places.places(in: trip.id).isEmpty ? nil : missingPlace == nil ? "Chọn nơi" : "Đổi nơi"
        )
        selectedCount = selection().reduce(0) { $0 + $1.items.count }
    }

    private func detail(of group: ImportGroup, in trip: Trip) -> String {
        let count = "\(group.items.count) ảnh"
        guard let first = group.items.first, let last = group.items.last else { return count }
        let day = CalendarDay(date: first.takenAt, timeZone: trip.timeZone).chipText
        let start = timeText(first.takenAt, in: trip)
        let end = timeText(last.takenAt, in: trip)
        return "\(count), \(day), \(start == end ? start : "\(start) đến \(end)")"
    }

    private func timeText(_ date: Date, in trip: Trip) -> String {
        Place.timeText(date.minuteOfDay(in: trip.timeZone))
    }

    func thumbnail(of id: String) async -> UIImage? {
        await services.importer.thumbnail(of: id)
    }

    // MARK: - Choose

    func toggleGroup(at index: Int) {
        if disabled.remove(index) == nil { disabled.insert(index) }
        showGroups()
    }

    func pickMissingPlace() {
        guard let trip else { return }
        let places = services.places.places(in: trip.id)
        let data = PlacePickData(items: PlacePickData.items(for: places, selectedID: missingPlace?.id)) { [weak self] id in
            self?.missingPlace = places.first { $0.id == id }
            self?.showGroups()
        }
        router.openPlacePick(with: dependency.with(data))
    }

    private func selection() -> [ImportGroup] {
        var selection = plan.groups.enumerated().filter { !disabled.contains($0.offset) }.map(\.element)
        if !plan.missing.isEmpty, missingPlace != nil || isManual {
            selection.append(ImportGroup(place: missingPlace, isNewPlace: false, items: plan.missing))
        }
        return selection
    }

    // MARK: - Add

    func add() {
        guard case .ready = state, let trip else { return }
        let selection = selection()
        let total = selectedCount
        guard total > 0 else { return }
        state = .adding(done: 0, total: total)
        Task {
            var done = 0
            var failed = 0
            for group in selection {
                var isPlaceSaved = !group.isNewPlace
                for item in group.items {
                    do {
                        let media = try await services.importer.media(of: item.id)
                        if !isPlaceSaved, let place = group.place {
                            try services.places.save(place)
                            isPlaceSaved = true
                        }
                        try await save(item, media: media, placeID: group.place?.id, trip: trip)
                    } catch {
                        failed += 1
                    }
                    done += 1
                    state = .adding(done: done, total: total)
                }
            }
            finish(added: total - failed, failed: failed)
        }
    }

    private func save(_ item: ImportItem, media: CapturedMedia, placeID: UUID?, trip: Trip) async throws {
        let userID = services.session.user?.id
        var photo = Photo(
            kind: item.kind,
            tripID: trip.id,
            authorID: userID,
            takenAt: item.takenAt,
            timeZone: trip.timeZone,
            point: item.point,
            visibility: trip.member(of: userID)?.sharesPhotos ?? true ? .group : .onlyMe,
            source: .library
        )
        photo.placeID = placeID
        photo.assetID = item.id
        photo.isDraft = false
        photo.releaseAt = photo.visibility == .group ? Date() : nil
        try services.photos.add(photo, media: media)
        await services.photos.finishImport(of: photo)
    }

    private func finish(added: Int, failed: Int) {
        Task { [capture = services.capture] in await capture.fillMissingNames() }
        var notes: [String] = []
        if failed > 0 { notes.append("\(failed) ảnh chưa thêm được, bạn thử lại sau nhé.") }
        if longVideoCount > 0 { notes.append("\(longVideoCount) video dài hơn 60 giây nên chưa thêm.") }
        guard !notes.isEmpty else { return done() }
        router.showMessage(notes.joined(separator: "\n")) { [weak self] in
            if added > 0 { self?.done() } else { self?.close() }
        }
    }

    private func done() {
        services.importer.cleanUp()
        router.close(completion: dependency.data.onDone)
    }

    func close() {
        services.importer.cleanUp()
        router.close {}
    }
}
