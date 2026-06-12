import SwiftUI
import Combine
import AuthenticationServices
import Supabase

@MainActor
class AuthViewModel: ObservableObject {
    @Published var currentUser: OQUser?
    @Published var isLoading = false
    @Published var error: String?

    var isLoggedIn: Bool { currentUser != nil }

    init() {
        Task { await listenAuthState() }
    }

    // MARK: - Auth 상태 리스너 (세션 복원 + 로그인/로그아웃 감지)

    private func listenAuthState() async {
        for await (event, session) in await supabase.auth.authStateChanges {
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

    // MARK: - 카카오 로그인 (ASWebAuthenticationSession)

    private let authContext = KakaoAuthContext()
    private var webAuthSession: ASWebAuthenticationSession?

    func loginWithKakao() async {
        isLoading = true
        error = nil
        do {
            try await supabase.auth.signInWithOAuth(
                provider: .kakao,
                redirectTo: URL(string: "onequest://login-callback")!
            ) { [weak self] url -> URL in
                guard let self else { throw URLError(.unknown) }
                return try await withCheckedThrowingContinuation { continuation in
                    let session = ASWebAuthenticationSession(
                        url: url,
                        callbackURLScheme: "onequest"
                    ) { callbackURL, error in
                        if let error {
                            continuation.resume(throwing: error)
                        } else if let callbackURL {
                            continuation.resume(returning: callbackURL)
                        } else {
                            continuation.resume(throwing: URLError(.badURL))
                        }
                    }
                    session.presentationContextProvider = self.authContext
                    session.prefersEphemeralWebBrowserSession = false
                    self.webAuthSession = session
                    session.start()
                }
            }
        } catch {
            self.error = error.localizedDescription
            isLoading = false
        }
    }

    // MARK: - Apple 로그인

    func handleAppleSignInResult(_ result: Result<ASAuthorization, Error>) {
        switch result {
        case .success(let auth):
            guard let credential = auth.credential as? ASAuthorizationAppleIDCredential,
                  let tokenData = credential.identityToken,
                  let identityToken = String(data: tokenData, encoding: .utf8) else { return }
            isLoading = true
            error = nil
            Task {
                do {
                    try await supabase.auth.signInWithIdToken(
                        credentials: .init(provider: .apple, idToken: identityToken)
                    )
                    // listenAuthState에서 signedIn 이벤트로 유저 생성 처리됨
                    // Apple 이름은 최초 로그인 시에만 제공되므로 fallback으로 저장
                    let name = [credential.fullName?.familyName, credential.fullName?.givenName]
                        .compactMap { $0 }.joined()
                    if !name.isEmpty {
                        UserDefaults.standard.set(name, forKey: "appleFallbackNickname")
                    }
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

    // MARK: - OAuth 딥링크 처리 (카카오 콜백)

    func handleOAuthCallback(_ url: URL) async {
        do {
            try await supabase.auth.session(from: url)
        } catch {
            dlog("OAuth 콜백 처리 오류: \(error)")
            isLoading = false
        }
    }

    // MARK: - 유저 조회 또는 생성

    private func fetchOrCreateUser(uid: String, metadata: [String: AnyJSON]) async {
        do {
            if let fetched: OQUser = try? await supabase
                .from("users").select().eq("id", value: uid).single().execute().value {
                currentUser = fetched
                isLoading = false
                return
            }
            // 신규 유저
            let nickname = metadata["full_name"]?.stringValue
                ?? metadata["name"]?.stringValue
                ?? UserDefaults.standard.string(forKey: "appleFallbackNickname")
                ?? "사용자"
            let profileImage = metadata["avatar_url"]?.stringValue
            UserDefaults.standard.removeObject(forKey: "appleFallbackNickname")
            await upsertUser(uid: uid, nickname: nickname, profileImage: profileImage)
        }
    }

    // MARK: - Supabase users 테이블 upsert

    private struct UserUpsert: Encodable {
        let id: String
        let nickname: String
        let profileImage: String?
        let createdAt: Date
        enum CodingKeys: String, CodingKey {
            case id, nickname
            case profileImage = "profile_image"
            case createdAt    = "created_at"
        }
    }

    private func upsertUser(uid: String, nickname: String, profileImage: String?) async {
        let payload = UserUpsert(id: uid, nickname: nickname,
                                 profileImage: profileImage, createdAt: Date())
        do {
            try await supabase.from("users").upsert(payload, onConflict: "id").execute()
            let fetched: OQUser = try await supabase
                .from("users").select().eq("id", value: uid).single().execute().value
            currentUser = fetched
        } catch {
            dlog("유저 upsert 오류: \(error)")
            self.error = error.localizedDescription
        }
        isLoading = false
    }

    // MARK: - FCM 토큰 저장

    func updateDeviceToken(_ token: String) async {
        guard let uid = currentUser?.id else { return }
        try? await supabase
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

// MARK: - ASWebAuthenticationSession 컨텍스트

private class KakaoAuthContext: NSObject, ASWebAuthenticationPresentationContextProviding {
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow } ?? UIWindow()
    }
}
