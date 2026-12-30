import UIKit

protocol ExpenseEditRouting: AnyObject {
    func close()
    func confirmDuplicate(title: String, message: String, onSave: @escaping () -> Void)
}

final class ExpenseEditRouter: ExpenseEditRouting {

    private weak var viewController: UIViewController?

    // MARK: - Build

    static func build(with dependency: Dependency<ExpenseEditData>) -> UIViewController {
        let router = ExpenseEditRouter()
        let viewModel = ExpenseEditViewModel(dependency: dependency, router: router)
        let viewController = ExpenseEditViewController(viewModel: viewModel)
        router.viewController = viewController
        return viewController
    }

    // MARK: - Navigation

    func close() {
        viewController?.navigationController?.popViewController(animated: true)
    }

    func confirmDuplicate(title: String, message: String, onSave: @escaping () -> Void) {
        viewController?.confirm(title: title, message: message, action: "Vẫn lưu", cancel: "Bỏ", onConfirm: onSave)
    }
}
