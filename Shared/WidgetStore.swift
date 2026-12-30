import Foundation

// Vùng chung giữa app và widget: app ghi, widget chỉ đọc
nonisolated struct WidgetStore: Sendable {

    let folder: URL

    private var snapshotURL: URL { folder.appending(path: "snapshot.json") }

    init(folder: URL) {
        self.folder = folder
    }

    // Trống khi bản build chưa ký với App Group
    init?() {
        guard let groupID = Bundle.main.object(forInfoDictionaryKey: "AppGroupID") as? String,
              let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupID)
        else { return nil }
        folder = container.appending(path: "widget", directoryHint: .isDirectory)
    }

    // MARK: - Read

    func load() -> WidgetSnapshot? {
        guard let data = try? Data(contentsOf: snapshotURL) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }

    func imageURL(named name: String) -> URL {
        folder.appending(path: "\(name).jpg")
    }

    func hasImage(named name: String) -> Bool {
        FileManager.default.fileExists(atPath: imageURL(named: name).path)
    }

    // MARK: - Write

    func save(_ snapshot: WidgetSnapshot) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try JSONEncoder().encode(snapshot).write(to: snapshotURL, options: .atomic)
    }

    func saveImage(_ data: Data, named name: String) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try data.write(to: imageURL(named: name), options: .atomic)
    }

    // Ảnh đã gỡ hoặc đổi sang Chỉ mình tôi thì không để lại trong vùng chung
    func removeImages(except names: Set<String>) {
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        for file in files where file.pathExtension == "jpg" && !names.contains(file.deletingPathExtension().lastPathComponent) {
            try? FileManager.default.removeItem(at: file)
        }
    }
}
