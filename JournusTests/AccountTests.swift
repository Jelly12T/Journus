import Foundation
import Testing
import UIKit
@testable import Journus

struct AccountTests {

    private let zone = TimeZone(identifier: "Asia/Ho_Chi_Minh") ?? .gmt

    // MARK: - Loose photos

    @Test func groupsLoosePhotosByDay() {
        let noon = Date(timeIntervalSince1970: 1_798_088_400)
        let photos = [0, 3_600, -86_400].map { makePhoto(takenAt: noon.addingTimeInterval($0)) }
        let sections = LoosePhotosViewModel.sections(of: photos)
        #expect(sections.map(\.photos.count) == [2, 1])
        #expect(sections[0].photos.map(\.id) == [photos[0].id, photos[1].id])
        #expect(sections[1].photos.map(\.id) == [photos[2].id])
    }

    @Test func movesLoosePhotosIntoTripAndBack() throws {
        try withServices { services in
            let trip = makeTrip(members: [member("me", .owner)])
            try services.trips.save(trip)
            let photo = makePhoto(takenAt: Date())
            try services.photos.add(photo, media: .photo(imageData()))
            #expect(services.photos.loosePhotos(of: "me").count == 1)

            try services.capture.move([photo.id], toTrip: trip.id)
            let moved = try #require(services.photos.all.first)
            #expect(moved.tripID == trip.id)
            #expect(moved.visibility == .group)
            #expect(services.photos.loosePhotos(of: "me").isEmpty)

            try services.capture.moveOut([photo.id])
            let back = try #require(services.photos.all.first)
            #expect(back.tripID == nil)
            #expect(back.placeID == nil)
            #expect(back.visibility == .onlyMe)
        }
    }

    @Test func hidesLoosePhotosOfOtherAccounts() throws {
        try withServices { services in
            try services.photos.add(makePhoto(takenAt: Date()), media: .photo(imageData()))
            #expect(services.photos.loosePhotos(of: "other").isEmpty)
        }
    }

    // MARK: - Delete account

    @Test func handsTripOverToChosenMember() throws {
        try withServices { services in
            let heir = member("ha", .member)
            let trip = makeTrip(members: [member("me", .owner), member("minh", .member), heir])
            try services.trips.save(trip)
            try services.deleteAccount(heirs: [trip.id: heir.id])

            let saved = try #require(services.trips.trips.first { $0.id == trip.id })
            #expect(saved.member(of: "ha")?.role == .owner)
            #expect(saved.member(of: "minh")?.role == .member)
            #expect(saved.member(of: "me") == nil)
            #expect(saved.members.first?.displayName == Trip.removedMemberName)
            #expect(saved.members.first?.leftAt != nil)
            #expect(services.session.user == nil)
        }
    }

    @Test func deletesTripWithoutOtherMembers() throws {
        try withServices { services in
            let trip = makeTrip(members: [member("me", .owner), member(nil, .member)])
            try services.trips.save(trip)
            try services.deleteAccount(heirs: [:])
            #expect(!services.trips.trips.contains { $0.id == trip.id })
        }
    }

    @Test func removesOwnPhotosAndComments() throws {
        try withServices { services in
            let trip = makeTrip(members: [member("me", .owner), member("ha", .member)])
            try services.trips.save(trip)
            let mine = makePhoto(takenAt: Date(), tripID: trip.id)
            let hers = makePhoto(takenAt: Date(), tripID: trip.id, authorID: "ha")
            for photo in [mine, hers] {
                try services.photos.add(photo, media: .photo(imageData()))
            }
            try services.reactions.add(Comment(photoID: hers.id, authorID: "me", text: "đẹp"))
            try services.reactions.add(Comment(photoID: hers.id, authorID: "ha", text: "cảm ơn"))
            try services.reactions.toggleLike(hers.id, by: "me")
            try services.deleteAccount(heirs: [:])

            #expect(services.photos.all.map(\.id) == [hers.id])
            #expect(services.reactions.comments(of: hers.id).map(\.authorID) == ["ha"])
            #expect(services.reactions.likeCounts[hers.id] == nil)
        }
    }

    // MARK: - Trip

    @Test func showsTripsOnlyToMembers() {
        let trip = makeTrip(members: [member("me", .owner)])
        #expect(trip.isVisible(to: "me"))
        #expect(!trip.isVisible(to: "other"))
        #expect(!trip.isVisible(to: nil))
    }

    // MARK: - Helpers

    private func withServices(_ run: (AppServices) throws -> Void) throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        try run(AppServices.testing(in: folder))
    }

    private func member(_ userID: String?, _ role: Member.Role) -> Member {
        Member(userID: userID, displayName: userID ?? "Tuấn", role: role)
    }

    private func makeTrip(members: [Member]) -> Trip {
        let today = CalendarDay(date: Date(), timeZone: zone)
        return Trip(name: "Đà Lạt", dates: TripDateRange(start: today, end: today), timeZone: zone, members: members)
    }

    private func makePhoto(takenAt: Date, tripID: UUID? = nil, authorID: String = "me") -> Photo {
        var photo = Photo(
            kind: .photo, tripID: tripID, authorID: authorID, takenAt: takenAt,
            timeZone: zone, point: nil, visibility: tripID == nil ? .onlyMe : .group
        )
        photo.isDraft = false
        return photo
    }

    private func imageData() throws -> Data {
        let image = UIGraphicsImageRenderer(size: CGSize(width: 40, height: 30)).image { _ in }
        return try #require(image.jpegData(compressionQuality: 0.8))
    }
}
