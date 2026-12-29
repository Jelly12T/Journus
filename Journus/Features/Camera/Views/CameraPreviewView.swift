import AVFoundation
import UIKit

final class CameraPreviewView: UIView {

    override static var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }

    func attach(_ session: AVCaptureSession) {
        guard let previewLayer = layer as? AVCaptureVideoPreviewLayer else { return }
        previewLayer.session = session
        previewLayer.videoGravity = .resizeAspectFill
        #if targetEnvironment(simulator)
        previewLayer.contents = UIImage.loginRailway.cgImage
        previewLayer.contentsGravity = .resizeAspectFill
        #endif
    }
}
