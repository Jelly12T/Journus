import Foundation
import Testing
@testable import Journus

struct MockPhotoUploaderTests {

    @Test func sendsOnlyGroupPhotos() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let session = SessionStore(defaults: try #require(UserDefaults(suiteName: UUID().uuidString)))
        let photos = PhotoService(session: session, folder: folder)
        // Gửi từ trước khi mở app, đổi ý giữa chừng, và nháp chưa bấm Gửi
        let waiting = try add(to: photos)
        var changed = try add(to: photos)
        let draft = try add(to: photos, isDraft: true)

        let uploader = MockPhotoUploader(photos: photos, delay: .milliseconds(100))
        uploader.start()
        #expect(photo(waiting.id, in: photos)?.isWaitingToSend == true)
        changed.visibility = .onlyMe
        changed.releaseAt = nil
        try photos.save(changed)
        let late = try add(to: photos)

        try await Task.sleep(for: .milliseconds(500))
        #expect(photo(waiting.id, in: photos)?.upload == .done)
        #expect(photo(late.id, in: photos)?.upload == .done)
        #expect(photo(changed.id, in: photos)?.upload == .queued)
        #expect(photo(changed.id, in: photos)?.visibility == .onlyMe)
        #expect(photo(draft.id, in: photos)?.upload == .queued)

        // Cho cả nhóm xem lại thì gửi tiếp
        changed.visibility = .group
        changed.releaseAt = Date()
        try photos.save(changed)
        try await Task.sleep(for: .milliseconds(500))
        #expect(photo(changed.id, in: photos)?.isWaitingToSend == false)
    }

    // MARK: - Helpers

    private func add(to photos: PhotoService, isDraft: Bool = false) throws -> Photo {
        var photo = Photo(kind: .photo, tripID: UUID(), authorID: "me", takenAt: Date(), point: nil, visibility: .group)
        photo.isDraft = isDraft
        photo.releaseAt = isDraft ? nil : Date()
        try photos.add(photo, media: .photo(Data()))
        return photo
    }

    private func photo(_ id: UUID, in photos: PhotoService) -> Photo? {
        photos.all.first { $0.id == id }
    }
}
