import Foundation

final class LegalViewModel {

    private let dependency: Dependency<LegalData>
    private let router: LegalRouting

    init(dependency: Dependency<LegalData>, router: LegalRouting) {
        self.dependency = dependency
        self.router = router
    }

    // MARK: - Content

    var title: String { dependency.data.document.title }

    var content: String {
        guard let url = Bundle.main.url(forResource: dependency.data.document.rawValue, withExtension: "txt"),
              let text = try? String(contentsOf: url, encoding: .utf8) else {
            assertionFailure("Thiếu file \(dependency.data.document.rawValue).txt")
            return ""
        }
        return text
    }

    // MARK: - Actions

    func close() {
        router.close()
    }
}
