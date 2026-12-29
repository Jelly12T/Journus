import Foundation

struct Dependency<Data> {
    let services: AppServices
    let data: Data

    func with<NextData>(_ data: NextData) -> Dependency<NextData> {
        Dependency<NextData>(services: services, data: data)
    }
}

// MARK: - AppServices

struct AppServices {
    let auth: AuthServicing
    let session: SessionStoring
    let invite: InviteServicing
    let onboarding: OnboardingServicing
}
