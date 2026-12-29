import CoreImage.CIFilterBuiltins
import UIKit

extension UIImage {
    func blurredBackdrop() -> UIImage? {
        // Thu còn 120 điểm ảnh rồi mới làm mờ cho nhẹ
        let small = preparingThumbnail(of: CGSize(width: 120, height: 120 * size.height / max(size.width, 1)))
        guard let input = small.flatMap(CIImage.init(image:)) else { return nil }
        let blur = CIFilter.gaussianBlur()
        blur.inputImage = input.clampedToExtent()
        blur.radius = 12
        let vivid = CIFilter.colorControls()
        vivid.inputImage = blur.outputImage
        vivid.saturation = 1.5
        guard let output = vivid.outputImage,
              let image = CIContext().createCGImage(output, from: input.extent) else { return nil }
        return UIImage(cgImage: image)
    }
}
