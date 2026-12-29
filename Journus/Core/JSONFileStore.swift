import Combine
import Foundation

final class JSONFileStore<Element: Codable & Identifiable> {

    private let fileURL: URL
    private let subject: CurrentValueSubject<[Element], Never>

    var items: [Element] { subject.value }
    var publisher: AnyPublisher<[Element], Never> { subject.eraseToAnyPublisher() }

    init(fileURL: URL) {
        self.fileURL = fileURL
        subject = CurrentValueSubject(Self.load(from: fileURL))
    }

    // MARK: - Write

    func save(_ item: Element) throws {
        var items = subject.value
        if let index = items.firstIndex(where: { $0.id == item.id }) {
            items[index] = item
        } else {
            items.append(item)
        }
        try write(items)
    }

    func remove(where shouldRemove: (Element) -> Bool) throws {
        try write(subject.value.filter { !shouldRemove($0) })
    }

    private func write(_ items: [Element]) throws {
        try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(items).write(to: fileURL, options: .atomic)
        subject.send(items)
    }

    // MARK: - Load

    private static func load(from fileURL: URL) -> [Element] {
        guard let data = try? Data(contentsOf: fileURL) else { return [] }
        do {
            return try JSONDecoder().decode([Element].self, from: data)
        } catch {
            let backupURL = fileURL.appendingPathExtension("corrupt-\(Int(Date().timeIntervalSince1970))")
            try? FileManager.default.moveItem(at: fileURL, to: backupURL)
            return []
        }
    }
}
