import Metal
import QuartzCore
import UIKit

// Vẽ một view nằm ngoài màn hình thẳng vào khung hình của video.
// Dùng CARenderer vì layer.render(in:) không vẽ được bản đồ nghiêng
final class RecapLayerRenderer {

    private let view: UIView
    private let root = CALayer()
    private let device: MTLDevice
    private let queue: MTLCommandQueue
    private let renderer: CARenderer
    private let size: CGSize

    init?(view: UIView, size: CGSize) {
        guard let device = MTLCreateSystemDefaultDevice(),
              let queue = device.makeCommandQueue(),
              let texture = device.makeTexture(descriptor: Self.descriptor(size: size)),
              let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)
        else { return nil }
        self.view = view
        self.size = size
        self.device = device
        self.queue = queue
        renderer = CARenderer(mtlTexture: texture, options: [
            kCARendererColorSpace: colorSpace,
            kCARendererMetalCommandQueue: queue
        ])
        let scale = size.width / view.bounds.width
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        root.frame = CGRect(origin: .zero, size: size)
        view.layer.anchorPoint = .zero
        // CARenderer tính từ góc dưới nên phải lật dọc cả khung, rồi lật bố cục lại cho đúng chiều
        root.isGeometryFlipped = true
        view.layer.position = CGPoint(x: 0, y: size.height)
        view.layer.setAffineTransform(CGAffineTransform(scaleX: scale, y: -scale))
        root.addSublayer(view.layer)
        Self.keepTextUpright(in: view)
        CATransaction.commit()
        renderer.layer = root
        renderer.bounds = root.bounds
    }

    func draw(into buffer: CVPixelBuffer) async -> Bool {
        guard let surface = CVPixelBufferGetIOSurface(buffer)?.takeUnretainedValue(),
              let texture = device.makeTexture(descriptor: Self.descriptor(size: size), iosurface: surface, plane: 0),
              let commands = queue.makeCommandBuffer()
        else { return false }
        view.layoutIfNeeded()
        CATransaction.flush()
        renderer.setDestination(texture)
        renderer.beginFrame(atTime: CACurrentMediaTime(), timeStamp: nil)
        renderer.addUpdate(renderer.bounds)
        renderer.render()
        renderer.endFrame()
        // Lệnh rỗng xếp sau cùng, nó xong nghĩa là khung hình đã vẽ xong
        commands.commit()
        await commands.completed()
        return commands.status == .completed
    }

    // UILabel thấy lớp ngoài bị lật thì tự vẽ chữ ngược, đánh dấu lật thêm lần nữa để nó vẽ như thường
    private static func keepTextUpright(in view: UIView) {
        if view is UILabel { view.layer.isGeometryFlipped = true }
        view.subviews.forEach(keepTextUpright)
    }

    private static func descriptor(size: CGSize) -> MTLTextureDescriptor {
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .bgra8Unorm, width: Int(size.width), height: Int(size.height), mipmapped: false
        )
        descriptor.usage = [.renderTarget, .shaderRead]
        return descriptor
    }
}
