import PhotosUI
import UIKit

protocol ImportPhotosRouting: AnyObject {
    func close(completion: @escaping () -> Void)
    func pickPhotos(onPick: @escaping ([PHPickerResult]) -> Void)
    func openPlacePick(with dependency: Dependency<PlacePickData>)
    func showMessage(_ message: String, onClose: @escaping () -> Void)
}

final class ImportPhotosRouter: ImportPhotosRouting {

    private weak var viewController: UIViewController?
    private var onPick: (([PHPickerResult]) -> Void)?

    // MARK: - Build

    static func build(with dependency: Dependency<ImportPhotosData>) -> UIViewController {
        let router = ImportPhotosRouter()
        let viewModel = ImportPhotosViewModel(dependency: dependency, router: router)
        let viewController = ImportPhotosViewController(viewModel: viewModel)
        router.viewController = viewController
        viewController.modalPresentationStyle = .fullScreen
        return viewController
    }

    // MARK: - Navigation

    func close(completion: @escaping () -> Void) {
        viewController?.dismiss(animated: true, completion: completion)
    }

    func pickPhotos(onPick: @escaping ([PHPickerResult]) -> Void) {
        self.onPick = onPick
        var configuration = PHPickerConfiguration(photoLibrary: .shared())
        configuration.selectionLimit = 0
        configuration.filter = .any(of: [.images, .videos])
        configuration.preferredAssetRepresentationMode = .current
        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = self
        picker.isModalInPresentation = true
        viewController?.present(picker, animated: true)
    }

    func openPlacePick(with dependency: Dependency<PlacePickData>) {
        guard let viewController else { return }
        let sheet = PlacePickRouter.build(with: dependency, width: viewController.view.bounds.width)
        viewController.present(sheet, animated: true)
    }

    func showMessage(_ message: String, onClose: @escaping () -> Void) {
        viewController?.showMessage(message, onClose: onClose)
    }
}

// MARK: - PHPickerViewControllerDelegate

extension ImportPhotosRouter: PHPickerViewControllerDelegate {
    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true) { [onPick] in onPick?(results) }
        onPick = nil
    }
}
