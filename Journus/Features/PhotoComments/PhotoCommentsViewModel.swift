import Combine
import Foundation

final class PhotoCommentsViewModel {

    struct Item {
        let name: String
        let initial: String
        let text: String
    }

    @Published private(set) var items: [Item] = []

    private let dependency: Dependency<PhotoCommentsData>
    private let router: PhotoCommentsRouting
    private var cancellables = Set<AnyCancellable>()

    init(dependency: Dependency<PhotoCommentsData>, router: PhotoCommentsRouting) {
        self.dependency = dependency
        self.router = router
        dependency.services.reactions.publisher
            .sink { [weak self] in self?.refresh() }
            .store(in: &cancellables)
    }

    private func refresh() {
        let trip = dependency.data.trip
        let userID = dependency.services.session.user?.id
        items = dependency.services.reactions.comments(of: dependency.data.photoID).map { comment in
            Item(
                name: trip.name(of: comment.authorID, for: userID),
                initial: trip.member(of: comment.authorID)?.initial ?? "?",
                text: comment.text
            )
        }
    }

    // MARK: - Send

    func send(_ text: String) -> Bool {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, let userID = dependency.services.session.user?.id else { return false }
        do {
            let comment = Comment(
                photoID: dependency.data.photoID,
                authorID: userID,
                text: String(text.prefix(AppDefaults.commentMaxLength))
            )
            try dependency.services.reactions.add(comment)
            return true
        } catch {
            router.showMessage("Chưa lưu được. Bạn thử lại nhé.")
            return false
        }
    }
}
