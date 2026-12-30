import UIKit
import WidgetKit

struct WidgetEntry: TimelineEntry {
    let date: Date
    let content: WidgetSnapshot.Content
    let image: UIImage?
}

// MARK: - WidgetProvider

struct WidgetProvider: TimelineProvider {

    func placeholder(in context: Context) -> WidgetEntry {
        .sample(size: context.displaySize)
    }

    // Trong thư viện tiện ích mà chưa có ảnh nào thì cho xem ảnh mẫu
    func getSnapshot(in context: Context, completion: @escaping (WidgetEntry) -> Void) {
        let entry = entries(at: [Date()], size: context.displaySize)[0]
        completion(context.isPreview && entry.image == nil ? .sample(size: context.displaySize) : entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WidgetEntry>) -> Void) {
        let now = Date()
        let dates = WidgetStore()?.load()?.refreshDates(from: now) ?? [now]
        // Hết 24 giờ thì xin lịch mới, có ảnh mới thì app gọi sớm hơn
        completion(Timeline(entries: entries(at: dates, size: context.displaySize), policy: .after(now.addingTimeInterval(86_400))))
    }

    private func entries(at dates: [Date], size: CGSize) -> [WidgetEntry] {
        let store = WidgetStore()
        let snapshot = store?.load() ?? WidgetSnapshot(trips: [])
        var images: [String: UIImage] = [:]
        return dates.map { date in
            let content = snapshot.content(at: date)
            var image: UIImage?
            if let name = content.imageName, let store {
                image = images[name] ?? UIImage(contentsOfFile: store.imageURL(named: name).path)?.cropped(toFill: size)
                images[name] = image
            }
            return WidgetEntry(date: date, content: content, image: image)
        }
    }
}

// MARK: - Content

extension WidgetSnapshot.Content {

    var imageName: String? {
        switch self {
        case .ongoing(let trip): trip.shot?.imageName ?? trip.coverName
        case .cover(let trip): trip.coverName
        case .empty: nil
        }
    }

    // Chạm vào ảnh thì mở tab Ảnh của chuyến
    var link: AppLink {
        switch self {
        case .ongoing(let trip): .trip(trip.id, photoID: trip.shot?.photoID)
        case .cover(let trip): .trip(trip.id, photoID: nil)
        case .empty: .camera
        }
    }
}

// MARK: - Sample

extension WidgetEntry {
    static func sample(size: CGSize) -> WidgetEntry {
        let now = Date()
        let shot = WidgetSnapshot.Shot(
            photoID: UUID(), imageName: "", authorName: "Hà", authorInitial: "H", isMine: false,
            caption: "đẹp xỉu!", placeName: nil, takenAt: now.addingTimeInterval(-300)
        )
        let trip = WidgetSnapshot.Trip(
            id: UUID(), name: "Đà Lạt", datesText: "", start: now, end: now.addingTimeInterval(86_400),
            coverName: nil, shot: shot, todayCount: 8, todayEnd: now.addingTimeInterval(86_400)
        )
        return WidgetEntry(date: now, content: .ongoing(trip), image: UIImage(resource: .widgetPhoto).cropped(toFill: size))
    }
}
