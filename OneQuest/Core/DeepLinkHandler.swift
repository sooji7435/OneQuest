import Foundation
import Combine

@MainActor
class DeepLinkHandler: ObservableObject {
    static let shared = DeepLinkHandler()

    private let key = "pendingInviteCode"

    @Published var pendingInviteCode: String? {
        didSet {
            UserDefaults.standard.set(pendingInviteCode, forKey: key)
        }
    }

    init() {
        pendingInviteCode = UserDefaults.standard.string(forKey: key)
    }

    // onequest://crew/join?code=ABC123
    func handle(_ url: URL) {
        guard url.scheme == "onequest",
              url.host   == "crew",
              url.path   == "/join" else { return }
        let comps = URLComponents(url: url, resolvingAgainstBaseURL: false)
        pendingInviteCode = comps?.queryItems?.first(where: { $0.name == "code" })?.value
    }
}
