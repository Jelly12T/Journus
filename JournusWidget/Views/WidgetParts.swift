import SwiftUI
import WidgetKit

enum WidgetPalette {
    static let brand = Color(red: 1, green: 0.361, blue: 0.102)
    static let onInk = Color(red: 0.071, green: 0.071, blue: 0.078)
    static let background = Color(red: 0.071, green: 0.071, blue: 0.078)
    static let ink = Color(red: 0.961, green: 0.961, blue: 0.969)
    static let secondary = Color(red: 0.925, green: 0.925, blue: 0.937)
}

// MARK: - CameraBadge

struct CameraBadge: View {
    var body: some View {
        Image(systemName: "camera")
            .font(.system(size: 25, weight: .semibold))
            .foregroundStyle(WidgetPalette.onInk)
            .frame(width: 64, height: 64)
            .background(WidgetPalette.brand, in: Circle())
    }
}

// MARK: - PhotoBackdrop

// Ảnh phủ kín widget, tối dần ở phía có chữ
struct PhotoBackdrop: View {

    let image: UIImage?
    var shadeEdge: VerticalEdge = .bottom

    var body: some View {
        if let image {
            Color.clear
                .overlay {
                    Image(uiImage: image)
                        .resizable()
                        // Người dùng chọn màn hình chính đổi màu thì ảnh vẫn giữ màu thật
                        .widgetAccentedRenderingMode(.fullColor)
                        .scaledToFill()
                }
                .clipped()
                .overlay {
                    LinearGradient(
                        stops: [.init(color: .black.opacity(0), location: 0.3), .init(color: .black.opacity(0.68), location: 1)],
                        startPoint: shadeEdge == .bottom ? .top : .bottom,
                        endPoint: shadeEdge == .bottom ? .bottom : .top
                    )
                }
        }
    }
}
