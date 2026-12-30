import CoreImage.CIFilterBuiltins
import UIKit

extension UIImage {
    // Bản đồ về màu xám cho đường cam nổi lên, bốn mép tan dần vào nền
    nonisolated func recapMap(background: CGColor) async -> CGImage? {
        guard let input = cgImage.map({ CIImage(cgImage: $0) }) else { return nil }
        let gray = CIFilter.colorControls()
        gray.inputImage = input
        gray.saturation = 0
        // Kéo giãn khoảng tối để đường xá và hồ nước tách hẳn khỏi nền
        let level = CIFilter.colorMatrix()
        level.inputImage = gray.outputImage
        level.rVector = CIVector(x: 2, y: 0, z: 0, w: 0)
        level.gVector = CIVector(x: 0, y: 2, z: 0, w: 0)
        level.bVector = CIVector(x: 0, y: 0, z: 2, w: 0)
        level.biasVector = CIVector(x: -0.06, y: -0.06, z: -0.055, w: 0)
        let extent = input.extent
        guard let output = level.outputImage,
              let map = CIContext().createCGImage(output, from: extent),
              let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(
                data: nil, width: map.width, height: map.height, bitsPerComponent: 8, bytesPerRow: 0,
                space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
              ),
              let clear = background.copy(alpha: 0),
              let gradient = CGGradient(colorsSpace: space, colors: [background, clear] as CFArray, locations: [0, 1])
        else { return nil }
        // Chỗ tối nhất cũng chỉ bằng nền, để mặt nước không đen hơn phần còn lại của màn
        context.setFillColor(background)
        context.fill(extent)
        context.setBlendMode(.lighten)
        context.draw(map, in: extent)
        context.setBlendMode(.normal)
        let fade = extent.width * 0.14
        let edges: [(CGPoint, CGPoint)] = [
            (CGPoint(x: 0, y: 0), CGPoint(x: fade, y: 0)),
            (CGPoint(x: extent.width, y: 0), CGPoint(x: extent.width - fade, y: 0)),
            (CGPoint(x: 0, y: 0), CGPoint(x: 0, y: fade)),
            (CGPoint(x: 0, y: extent.height), CGPoint(x: 0, y: extent.height - fade))
        ]
        for (start, end) in edges {
            context.drawLinearGradient(gradient, start: start, end: end, options: [])
        }
        return context.makeImage()
    }
}
