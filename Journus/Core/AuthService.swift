import AuthenticationServices
import UIKit

enum AuthProvider: String, Codable {
    case apple
    case google

    var title: String {
        switch self {
        case .apple: "Apple"
        case .google: "Google"
        }
    }
}

enum AuthError: Error {
    case cancelled
    case notConfigured
    case failed
}

// MARK: - AuthServicing

protocol AuthServicing: AnyObject {
    func signIn(with provider: AuthProvider) async throws -> User
}

// MARK: - AuthService

final class AuthService: AuthServicing {

    func signIn(with provider: AuthProvider) async throws -> User {
        switch provider {
        case .apple:
            return try await AppleSignIn().start()
        case .google:
            throw AuthError.notConfigured
        }
    }
}

// MARK: - AppleSignIn

private final class AppleSignIn: NSObject {

    private var continuation: CheckedContinuation<User, Error>?

    func start() async throws -> User {
        let request = ASAuthorizationAppleIDProvider().createRequest()
        request.requestedScopes = [.fullName]
        let controller = ASAuthorizationController(authorizationRequests: [request])
        controller.delegate = self
        controller.presentationContextProvider = self

        return try await withCheckedThrowingContinuation { continuation in
            self.continuation = continuation
            controller.performRequests()
        }
    }

    private func finish(_ result: Result<User, Error>) {
        continuation?.resume(with: result)
        continuation = nil
    }
}

// MARK: - ASAuthorizationControllerDelegate

extension AppleSignIn: ASAuthorizationControllerDelegate {

    func authorizationController(
        controller: ASAuthorizationController,
        didCompleteWithAuthorization authorization: ASAuthorization
    ) {
        guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential else {
            return finish(.failure(AuthError.failed))
        }
        let name = credential.fullName.map {
            PersonNameComponentsFormatter.localizedString(from: $0, style: .default)
        }
        finish(.success(User(id: credential.user, displayName: name?.isEmpty == false ? name : nil, provider: .apple)))
    }

    func authorizationController(
        controller: ASAuthorizationController,
        didCompleteWithError error: Error
    ) {
        let isCancelled = (error as? ASAuthorizationError)?.code == .canceled
        finish(.failure(isCancelled ? AuthError.cancelled : AuthError.failed))
    }
}

// MARK: - ASAuthorizationControllerPresentationContextProviding

extension AppleSignIn: ASAuthorizationControllerPresentationContextProviding {

    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        return scenes.compactMap(\.keyWindow).first ?? ASPresentationAnchor()
    }
}
