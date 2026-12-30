import SwiftUI
import WidgetKit

@main
struct JournusWidget: Widget {

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "JournusWidget", provider: WidgetProvider()) { entry in
            WidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Ảnh của nhóm")
        .description("Xem ảnh mới nhất của chuyến đi và mở nhanh máy ảnh.")
        .supportedFamilies([.systemMedium, .systemSmall])
        .contentMarginsDisabled()
    }
}

// MARK: - WidgetEntryView

struct WidgetEntryView: View {

    @Environment(\.widgetFamily) private var family
    let entry: WidgetEntry

    var body: some View {
        Group {
            if family == .systemSmall {
                SmallWidgetView(entry: entry)
            } else {
                MediumWidgetView(entry: entry)
            }
        }
        .containerBackground(WidgetPalette.background, for: .widget)
        .environment(\.colorScheme, .dark)
    }
}
