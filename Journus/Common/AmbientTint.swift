import CoreGraphics
import UIKit

struct AmbientTint {

    let left: UIColor
    let right: UIColor

    // Lấy màu nổi nhất ở nửa trái và nửa phải của ảnh
    static func make(from image: UIImage) async -> AmbientTint? {
        guard let cgImage = image.cgImage else { return nil }
        return await Task.detached(priority: .userInitiated) { () -> [HSB]? in
            guard let pixels = pixels(of: cgImage) else { return nil }
            let half = side / 2
            return [0..<half, half..<side].map { columns in
                dominant(in: pixels.enumerated().filter { columns.contains($0.offset % side) }.map(\.element))
            }
        }.value.map { AmbientTint(left: $0[0].color, right: $0[1].color) }
    }

    // MARK: - Pixels

    private nonisolated static let side = 24

    private nonisolated struct HSB: Sendable {
        var hue: CGFloat
        var saturation: CGFloat
        var brightness: CGFloat

        // Giữ sắc độ của ảnh, kéo độ đậm và độ sáng về khoảng dịu mắt trên nền tối
        @MainActor var color: UIColor {
            UIColor(
                hue: hue,
                saturation: min(max(saturation, 0.2), 0.7),
                brightness: min(max(brightness, 0.45), 0.72),
                alpha: 1
            )
        }
    }

    private nonisolated static func pixels(of image: CGImage) -> [SIMD3<Float>]? {
        var bytes = [UInt8](repeating: 0, count: side * side * 4)
        let isDrawn = bytes.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(
                data: buffer.baseAddress,
                width: side,
                height: side,
                bitsPerComponent: 8,
                bytesPerRow: side * 4,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
            ) else { return false }
            context.interpolationQuality = .medium
            context.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
            return true
        }
        guard isDrawn else { return nil }
        return stride(from: 0, to: bytes.count, by: 4).map {
            SIMD3(Float(bytes[$0]), Float(bytes[$0 + 1]), Float(bytes[$0 + 2])) / 255
        }
    }

    // Trung bình có trọng số, điểm ảnh càng đậm màu càng nặng
    private nonisolated static func dominant(in pixels: [SIMD3<Float>]) -> HSB {
        var total = SIMD3<Float>()
        var weights: Float = 0
        for pixel in pixels {
            let weight = 0.02 + (pixel.max() - pixel.min())
            total += pixel * weight
            weights += weight
        }
        return hsb(total / max(weights, 0.001))
    }

    private nonisolated static func hsb(_ rgb: SIMD3<Float>) -> HSB {
        let high = rgb.max()
        let delta = high - rgb.min()
        guard high > 0, delta > 0 else { return HSB(hue: 0, saturation: 0, brightness: CGFloat(high)) }
        var hue: Float
        if high == rgb.x {
            hue = (rgb.y - rgb.z) / delta
        } else if high == rgb.y {
            hue = (rgb.z - rgb.x) / delta + 2
        } else {
            hue = (rgb.x - rgb.y) / delta + 4
        }
        if hue < 0 { hue += 6 }
        return HSB(hue: CGFloat(hue / 6), saturation: CGFloat(delta / high), brightness: CGFloat(high))
    }
}
