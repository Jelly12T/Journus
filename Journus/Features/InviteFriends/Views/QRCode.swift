import CoreImage.CIFilterBuiltins
import UIKit

enum QRCode {
    static func image(for text: String) -> UIImage? {
        let generator = CIFilter.qrCodeGenerator()
        generator.message = Data(text.utf8)
        generator.correctionLevel = "M"

        let tint = CIFilter.falseColor()
        tint.inputImage = generator.outputImage
        tint.color0 = CIColor(color: .onInk)
        tint.color1 = CIColor(color: .white)

        guard let output = tint.outputImage, let image = CIContext().createCGImage(output, from: output.extent) else { return nil }
        return UIImage(cgImage: image)
    }
}
