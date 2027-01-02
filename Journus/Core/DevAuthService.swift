#if DEV
final class DevAuthService: AuthServicing {

    private let realService = AuthService()

    func signIn(with provider: AuthProvider) async throws -> User {
        switch provider {
        case .apple:
            try await realService.signIn(with: .apple)
        case .google:
            User(id: "dev-google", displayName: "Dev", provider: .google)
        }
    }
}
#endif
