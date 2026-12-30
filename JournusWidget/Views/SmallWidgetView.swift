import SwiftUI
import WidgetKit

struct SmallWidgetView: View {

    let entry: WidgetEntry

    var body: some View {
        ZStack {
            if case .cover = entry.content {
                PhotoBackdrop(image: entry.image, shadeEdge: .top)
            }
            VStack(alignment: .leading, spacing: 0) {
                texts
                Spacer(minLength: 0)
                HStack {
                    Spacer(minLength: 0)
                    CameraBadge()
                }
            }
            .padding(14)
        }
        .widgetURL(AppLink.camera.url)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    @ViewBuilder private var texts: some View {
        switch entry.content {
        case .ongoing(let trip):
            VStack(alignment: .leading, spacing: 2) {
                Text("\(trip.photoCount(at: entry.date))")
                    .font(.custom("GeistMono-Medium", fixedSize: 40))
                    .tracking(-2.4)
                    .foregroundStyle(.white)
                Text("ảnh hôm nay")
                    .font(.system(size: 14))
                    .foregroundStyle(WidgetPalette.secondary)
            }
            .padding(.leading, 3)
        case .cover(let trip):
            title(trip.name)
        case .empty:
            title("Chưa có chuyến nào")
        }
    }

    private func title(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 17, weight: .bold))
            .tracking(-0.3)
            .lineLimit(2)
            .foregroundStyle(.white)
            .padding([.leading, .top], 2)
    }

    private var accessibilityText: String {
        switch entry.content {
        case .ongoing(let trip): "Mở máy ảnh Journus, \(trip.photoCount(at: entry.date)) ảnh hôm nay"
        case .cover(let trip): "Mở máy ảnh Journus, \(trip.name)"
        case .empty: "Mở máy ảnh Journus"
        }
    }
}
