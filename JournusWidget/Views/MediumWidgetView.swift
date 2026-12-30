import SwiftUI
import WidgetKit

struct MediumWidgetView: View {

    let entry: WidgetEntry

    var body: some View {
        ZStack {
            PhotoBackdrop(image: entry.image)
            VStack(alignment: .leading, spacing: 0) {
                if let initial {
                    Text(initial)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(WidgetPalette.onInk)
                        .frame(width: 32, height: 32)
                        .background(.white, in: Circle())
                        .accessibilityHidden(true)
                }
                Spacer(minLength: 0)
                HStack(alignment: .bottom, spacing: 12) {
                    texts
                    Spacer(minLength: 0)
                    if let url = AppLink.camera.url {
                        Link(destination: url) { CameraBadge() }
                            .accessibilityLabel("Chụp ảnh")
                    }
                }
            }
            .padding(16)
        }
        .widgetURL(entry.content.link.url)
    }

    private var texts: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 22, weight: .bold))
                .tracking(-0.5)
            Text(subtitle)
                .font(.system(size: 15))
        }
        .lineLimit(1)
        .foregroundStyle(.white)
        .padding(.leading, 2)
        .accessibilityElement(children: .combine)
    }

    // MARK: - Texts

    private var initial: String? {
        guard case .ongoing(let trip) = entry.content else { return nil }
        return trip.shot?.authorInitial
    }

    private var title: String {
        switch entry.content {
        case .ongoing(let trip): trip.shot?.title(in: trip) ?? trip.name
        case .cover(let trip): trip.name
        case .empty: "Chưa có chuyến nào"
        }
    }

    private var subtitle: String {
        switch entry.content {
        case .ongoing(let trip): trip.shot?.subtitle(at: entry.date) ?? "Chụp tấm đầu tiên nhé"
        case .cover(let trip): trip.datesText
        case .empty: "Mở app để tạo chuyến"
        }
    }
}
