import AVFoundation
import Combine
import UIKit

final class CameraViewModel {

    enum Access {
        case waiting
        case ready
        case denied
        case unavailable
    }

    @Published private(set) var access: Access = .waiting
    @Published private(set) var placeTitle = ""
    @Published private(set) var notice: String?
    @Published private(set) var flashMode: AVCaptureDevice.FlashMode = .auto
    @Published private(set) var isBusy = false
    @Published private(set) var recordingStart: Date?
    @Published private(set) var showsRecordHint: Bool
    @Published private(set) var libraryImage: UIImage?

    var cover: UIImage? { dependency.data.tripID.flatMap(services.cover) }

    let camera = CameraSession()

    private let dependency: Dependency<CameraData>
    private let router: CameraRouting
    private var guess: (point: GeoPoint, name: String)?
    private var isGuessing = false
    private var isHolding = false
    private var cancellables = Set<AnyCancellable>()

    private var services: AppServices { dependency.services }

    init(dependency: Dependency<CameraData>, router: CameraRouting) {
        self.dependency = dependency
        self.router = router
        showsRecordHint = !dependency.services.onboarding.hasRecordedVideo
        services.location.updates
            .sink { [weak self] in self?.refreshTarget() }
            .store(in: &cancellables)
    }

    // MARK: - Lifecycle

    func start() {
        notice = nil
        refreshTarget()
        Task {
            if await AVCaptureDevice.requestAccess(for: .video) {
                access = await startCamera() ? .ready : .unavailable
            } else {
                access = .denied
            }
            services.location.start(for: self)
            libraryImage = await services.importer.latestThumbnail()
            await services.capture.fillMissingNames()
            refreshTarget()
        }
    }

    func stop() {
        camera.stop()
        services.location.stop(for: self)
    }

    private func startCamera() async -> Bool {
        #if targetEnvironment(simulator)
        return true
        #else
        return await camera.start()
        #endif
    }

    // MARK: - Place

    private func refreshTarget() {
        let point = services.location.point
        switch services.capture.target(at: point, openedIn: dependency.data.tripID) {
        case .loose:
            placeTitle = "Ảnh lẻ"
        case .trip(_, .today(let place)), .trip(_, .otherDay(let place)):
            placeTitle = place.name
        case .trip(_, .walkIn):
            placeTitle = point.flatMap(guessedName) ?? Place.walkInName
            if let point { guessName(at: point) }
        case .trip(let trip, .unknown):
            placeTitle = trip.name
        case .outsideDates(let trip, let place):
            placeTitle = place?.name ?? trip.name
        }
    }

    private func guessedName(at point: GeoPoint) -> String? {
        guard let guess, guess.point.distance(to: point) < AppDefaults.nearbyPlaceDistance else { return nil }
        return guess.name
    }

    private func guessName(at point: GeoPoint) {
        guard guessedName(at: point) == nil, !isGuessing else { return }
        isGuessing = true
        Task {
            if let name = await services.capture.name(at: point) {
                guess = (point, name)
                refreshTarget()
            } else {
                // Tránh hỏi tên nơi liên tục khi mất mạng
                try? await Task.sleep(for: .seconds(10))
            }
            isGuessing = false
        }
    }

    // MARK: - Controls

    func toggleFlash() {
        switch flashMode {
        case .auto: flashMode = .on
        case .on: flashMode = .off
        default: flashMode = .auto
        }
    }

    func flip() {
        camera.flip()
    }

    // MARK: - Photo

    func capture() {
        take { [self] in .photo(try await takePhoto()) }
    }

    private func takePhoto() async throws -> Data {
        #if targetEnvironment(simulator)
        guard let data = UIImage.loginRailway.jpegData(compressionQuality: 0.9) else { throw CameraError.failed }
        return data
        #else
        return try await camera.capture(flashMode: flashMode)
        #endif
    }

    // MARK: - Video

    func startRecording() {
        guard access == .ready, !isBusy else { return }
        #if targetEnvironment(simulator)
        notice = "Máy này không quay được video"
        #else
        guard AVCaptureDevice.authorizationStatus(for: .audio) != .notDetermined else {
            Task { await AVCaptureDevice.requestAccess(for: .audio) }
            return
        }
        isHolding = true
        let withAudio = AVCaptureDevice.authorizationStatus(for: .audio) == .authorized
        take { [self] in
            defer {
                recordingStart = nil
                isHolding = false
            }
            let url = try await camera.record(withAudio: withAudio) { [weak self] in
                Task { @MainActor in self?.didStartRecording() }
            }
            services.onboarding.hasRecordedVideo = true
            showsRecordHint = false
            return .video(url)
        }
        #endif
    }

    func stopRecording() {
        guard isHolding else { return }
        isHolding = false
        camera.stopRecording()
    }

    private func didStartRecording() {
        guard isHolding else { return }
        recordingStart = Date()
    }

    // MARK: - Save

    private func take(_ makeMedia: @escaping () async throws -> CapturedMedia) {
        guard access == .ready, !isBusy else { return }
        isBusy = true
        notice = nil
        let date = Date()
        let point = services.location.point
        Task {
            defer { isBusy = false }
            do {
                let media = try await makeMedia()
                let photo = try services.capture.capture(
                    media,
                    point: point,
                    openedIn: dependency.data.tripID,
                    walkInName: point.flatMap(guessedName),
                    date: date
                )
                router.openDone(with: dependency.with(CameraDoneData(photoID: photo.id)))
            } catch let error as CocoaError where error.code == .fileWriteOutOfSpace {
                notice = "Máy hết chỗ, chưa lưu được tấm này"
            } catch {
                notice = "Chưa lưu được tấm này, bạn chụp lại nhé"
            }
        }
    }

    // MARK: - Navigation

    func close() {
        router.close()
    }

    func openImport() {
        let target = services.capture.target(at: services.location.point, openedIn: dependency.data.tripID)
        guard let tripID = target.trip?.id else {
            notice = "Chưa có chuyến nào đang đi để thêm ảnh"
            return
        }
        let data = ImportPhotosData(tripID: tripID) { [weak self] in
            guard let self else { return }
            router.openTrip(with: dependency.with(TripData(tripID: tripID)))
        }
        router.openImport(with: dependency.with(data))
    }

    func openSettings() {
        router.openSettings()
    }
}
