import SwiftUI
import Combine
import AuthenticationServices
import CryptoKit
import Supabase

@MainActor
class AuthViewModel: ObservableObject {
    @Published var currentUser: OQUser?
    @Published var isLoading = false
    @Published var error: String?

    private var currentNonce: String?
    private var authSession: ASWebAuthenticationSession?
    private let authContextProvider = AuthContextProvider()

    var isLoggedIn: Bool { currentUser != nil }

    init() {
        Task { await listenAuthState() }
    }

    // MARK: - Auth 상태 리스너 (세션 복원 + 로그인/로그아웃 감지)

    private func listenAuthState() async {
        for await (event, session) in supabase.auth.authStateChanges {
            switch event {
            case .initialSession, .signedIn:
                if let session {
                    await fetchOrCreateUser(
                        uid: session.user.id.uuidString,
                        metadata: session.user.userMetadata
                    )
                } else {
                    isLoading = false
                }
            case .signedOut:
                currentUser = nil
            default:
                break
            }
        }
    }

    // MARK: - 카카오 로그인 (Supabase OAuth + ASWebAuthenticationSession)

    func loginWithKakao() async {
        isLoading = true
        error = nil
        do {
            let url = try supabase.auth.getOAuthSignInURL(
                provider: .kakao,
                redirectTo: URL(string: "onequest://login-callback")!
            )

            let callbackURL: URL = try await withCheckedThrowingContinuation { continuation in
                let session = ASWebAuthenticationSession(
                    url: url,
                    callbackURLScheme: "onequest"
                ) { url, error in
                    if let url {
                        continuation.resume(returning: url)
                    } else if let error {
                        continuation.resume(throwing: error)
                    }
                }
                session.prefersEphemeralWebBrowserSession = false
                session.presentationContextProvider = self.authContextProvider
                self.authSession = session
                session.start()
            }

            authSession = nil
            try await supabase.auth.session(from: callbackURL)
        } catch {
            authSession = nil
            if let asError = error as? ASWebAuthenticationSessionError,
               asError.code == .canceledLogin {
                isLoading = false
            } else {
                self.error = error.localizedDescription
                isLoading = false
            }
        }
    }

    // MARK: - OAuth 딥링크 처리 (카카오 콜백)

    func handleOAuthCallback(_ url: URL) async {
        do {
            try await supabase.auth.session(from: url)
        } catch {
            dlog("OAuth 콜백 처리 오류: \(error)")
            isLoading = false
        }
    }

    // MARK: - Apple 로그인 준비 (nonce 생성 후 request에 설정)

    func prepareAppleSignInRequest(_ request: ASAuthorizationAppleIDRequest) {
        let nonce = randomNonceString()
        currentNonce = nonce
        request.requestedScopes = [.fullName, .email]
        request.nonce = sha256(nonce)
    }

    // MARK: - Apple 로그인 결과 처리

    func handleAppleSignInResult(_ result: Result<ASAuthorization, Error>) {
        switch result {
        case .success(let auth):
            guard let credential = auth.credential as? ASAuthorizationAppleIDCredential,
                  let tokenData = credential.identityToken,
                  let identityToken = String(data: tokenData, encoding: .utf8) else { return }
            let nonce = currentNonce
            isLoading = true
            error = nil
            Task {
                do {
                    let name = [credential.fullName?.familyName, credential.fullName?.givenName]
                        .compactMap { $0 }.joined()
                    if !name.isEmpty {
                        UserDefaults.standard.set(name, forKey: "appleFallbackNickname")
                    }
                    try await supabase.auth.signInWithIdToken(
                        credentials: .init(provider: .apple, idToken: identityToken, nonce: nonce)
                    )
                } catch {
                    self.error = error.localizedDescription
                    isLoading = false
                }
            }
        case .failure(let err):
            if (err as? ASAuthorizationError)?.code != .canceled {
                error = err.localizedDescription
            }
        }
    }

    // MARK: - Nonce 생성 / SHA256 해시 (Apple Sign In 보안 요구사항)

    private func randomNonceString(length: Int = 32) -> String {
        let charset = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
        var result = ""
        var remaining = length
        while remaining > 0 {
            let randoms: [UInt8] = (0..<16).map { _ in
                var byte: UInt8 = 0
                _ = SecRandomCopyBytes(kSecRandomDefault, 1, &byte)
                return byte
            }
            randoms.forEach { byte in
                guard remaining > 0 else { return }
                if byte < charset.count {
                    result.append(charset[Int(byte)])
                    remaining -= 1
                }
            }
        }
        return result
    }

    private func sha256(_ input: String) -> String {
        let hashed = SHA256.hash(data: Data(input.utf8))
        return hashed.compactMap { String(format: "%02x", $0) }.joined()
    }

    // MARK: - 유저 조회 또는 생성

    private func fetchOrCreateUser(uid: String, metadata: [String: AnyJSON]) async {
        do {
            // 기존 유저 조회
            if let fetched: OQUser = try? await supabase
                .from("users").select().eq("id", value: uid).single().execute().value {
                currentUser = fetched
                isLoading = false
                return
            }

            // 신규 유저 생성
            let nickname = metadata["full_name"]?.stringValue
                ?? metadata["name"]?.stringValue
                ?? UserDefaults.standard.string(forKey: "appleFallbackNickname")
                ?? "사용자"
            let profileImage = metadata["avatar_url"]?.stringValue
            UserDefaults.standard.removeObject(forKey: "appleFallbackNickname")

            var payload: [String: String] = ["id": uid, "nickname": nickname]
            if let profileImage { payload["profile_image"] = profileImage }

            try await supabase.from("users")
                .upsert(payload, onConflict: "id")
                .execute()

            let fetched: OQUser = try await supabase
                .from("users").select().eq("id", value: uid).single().execute().value
            currentUser = fetched
        } catch {
            dlog("유저 조회/생성 오류: \(error)")
        }
        isLoading = false
    }

    // MARK: - 프로필 업데이트

    func updateProfile(nickname: String, image: UIImage?) async throws {
        guard let uid = currentUser?.id else { return }

        var imageUrl: String? = nil
        if let image, let data = image.jpegData(compressionQuality: 0.8) {
            let path = "\(uid)/avatar.jpg"
            try await supabase.storage
                .from("profiles")
                .upload(path, data: data, options: FileOptions(contentType: "image/jpeg", upsert: true))
            imageUrl = try supabase.storage.from("profiles").getPublicURL(path: path).absoluteString
        }

        var updates: [String: String] = ["nickname": nickname]
        if let imageUrl { updates["profile_image"] = imageUrl }

        try await supabase.from("users").update(updates).eq("id", value: uid).execute()
        currentUser?.nickname = nickname
        if let imageUrl { currentUser?.profileImage = imageUrl }
    }

    // MARK: - FCM 토큰 저장

    func updateDeviceToken(_ token: String) async {
        guard let uid = currentUser?.id else { return }
        _ = try? await supabase
            .from("users")
            .update(["device_token": token])
            .eq("id", value: uid)
            .execute()
    }

    // MARK: - 로그아웃

    func logout() {
        Task { try? await supabase.auth.signOut() }
        currentUser = nil
    }

    // MARK: - 회원 탈퇴

    func deleteAccount() async {
        do {
            try await supabase.functions.invoke("delete-user", options: .init())
        } catch {
            dlog("회원 탈퇴 오류: \(error)")
        }
        logout()
    }
}

// MARK: - ASWebAuthenticationSession Presentation Context

private class AuthContextProvider: NSObject, ASWebAuthenticationPresentationContextProviding {
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = scene.windows.first(where: \.isKeyWindow) else {
            return ASPresentationAnchor()
        }
        return window
    }
}
