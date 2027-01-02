import Combine
import Foundation

struct Comment: Codable, Identifiable {
    let id: UUID
    let photoID: UUID
    let authorID: String
    let text: String
    let createdAt: Date

    init(photoID: UUID, authorID: String, text: String) {
        id = UUID()
        self.photoID = photoID
        self.authorID = authorID
        self.text = text
        createdAt = Date()
    }
}

struct Like: Codable, Identifiable {
    let photoID: UUID
    let authorID: String

    var id: String { "\(photoID.uuidString)-\(authorID)" }
}

// MARK: - ReactionStoring

protocol ReactionStoring: AnyObject {
    var publisher: AnyPublisher<Void, Never> { get }
    var likeCounts: [UUID: Int] { get }
    func isLiked(_ photoID: UUID, by userID: String?) -> Bool
    func toggleLike(_ photoID: UUID, by userID: String) throws
    func comments(of photoID: UUID) -> [Comment]
    func add(_ comment: Comment) throws
    func remove(ofPhotos photoIDs: Set<UUID>)
    func remove(by userID: String)
}

// MARK: - ReactionStore

final class ReactionStore: ReactionStoring {

    private let likes: JSONFileStore<Like>
    private let commentStore: JSONFileStore<Comment>

    var publisher: AnyPublisher<Void, Never> {
        likes.publisher.map { _ in }.merge(with: commentStore.publisher.map { _ in }).eraseToAnyPublisher()
    }

    init(folder: URL = .applicationSupportDirectory) {
        likes = JSONFileStore(fileURL: folder.appending(path: "likes.json"))
        commentStore = JSONFileStore(fileURL: folder.appending(path: "comments.json"))
    }

    // MARK: - Likes

    var likeCounts: [UUID: Int] {
        likes.items.reduce(into: [:]) { $0[$1.photoID, default: 0] += 1 }
    }

    func isLiked(_ photoID: UUID, by userID: String?) -> Bool {
        likes.items.contains { $0.photoID == photoID && $0.authorID == userID }
    }

    func toggleLike(_ photoID: UUID, by userID: String) throws {
        let like = Like(photoID: photoID, authorID: userID)
        if isLiked(photoID, by: userID) {
            try likes.remove { $0.id == like.id }
        } else {
            try likes.save(like)
        }
    }

    // MARK: - Comments

    func comments(of photoID: UUID) -> [Comment] {
        commentStore.items.filter { $0.photoID == photoID }.sorted { $0.createdAt < $1.createdAt }
    }

    func add(_ comment: Comment) throws {
        try commentStore.save(comment)
    }

    func remove(ofPhotos photoIDs: Set<UUID>) {
        try? likes.remove { photoIDs.contains($0.photoID) }
        try? commentStore.remove { photoIDs.contains($0.photoID) }
    }

    func remove(by userID: String) {
        try? likes.remove { $0.authorID == userID }
        try? commentStore.remove { $0.authorID == userID }
    }
}
