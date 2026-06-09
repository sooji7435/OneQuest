import SwiftUI
import Combine
import KakaoSDKUser
import KakaoSDKAuth
import KakaoSDKCommon
import Supabase

@MainActor
class AuthViewModel: ObservableObject {
    @Published var currentUser: OQUser?
    @Published var isLoading = false
    @Published var error: String?

    // 앱 시작 시 저장된 세션 복원
    init() {
        restoreSession()
    }

    var isLoggedIn: Bool { currentUser != nil }

    // MARK: - 세션 복원 (앱 재시작 시)

    private func restoreSession() {
        // 카카오 토큰이 유효하면 유저 정보 다시 fetch
        if AuthApi.hasToken() {
            UserApi.shared.accessTokenInfo { [weak self] _, error in
                if error != nil {
                    // 토큰 만료 → 재로그인 필요
                    return
                }
                Task { @MainActor in
                    await self?.fetchKakaoUserAndUpsert()
                }
            }
        }
    }

    // MARK: - 카카오 로그인

    func loginWithKakao() {
        isLoading = true
        error = nil

        if UserApi.isKakaoTalkLoginAvailable() {
            UserApi.shared.loginWithKakaoTalk { [weak self] _, err in
                if let err {
                    self?.handleError(err); return
                }
                Task { @MainActor in await self?.fetchKakaoUserAndUpsert() }
            }
        } else {
            UserApi.shared.loginWithKakaoAccount { [weak self] _, err in
                if let err {
                    self?.handleError(err); return
                }
                Task { @MainActor in await self?.fetchKakaoUserAndUpsert() }
            }
        }
    }

    // MARK: - 카카오 유저 정보 → Supabase upsert

    private func fetchKakaoUserAndUpsert() async {
        await withCheckedContinuation { cont in
            UserApi.shared.me { [weak self] user, err in
                guard let self else { cont.resume(); return }
                if let err {
                    self.handleError(err)
                    cont.resume(); return
                }
                guard let kakaoId  = user?.id,
                      let nickname = user?.kakaoAccount?.profile?.nickname else {
                    self.error    = "카카오 사용자 정보를 가져올 수 없어요."
                    self.isLoading = false
                    cont.resume(); return
                }
                let profileImage = user?.kakaoAccount?.profile?.profileImageUrl?.absoluteString
                Task { @MainActor in
                    await self.upsertUser(
                        kakaoId:      kakaoId,
                        nickname:     nickname,
                        profileImage: profileImage
                    )
                    cont.resume()
                }
            }
        }
    }

    // MARK: - Supabase users 테이블 upsert

    // streak_shields 등 서버 전용 필드를 덮어쓰지 않기 위해 별도 구조체 사용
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

    private func upsertUser(kakaoId: Int64, nickname: String, profileImage: String?) async {
        let uid     = "kakao_\(kakaoId)"
        let payload = UserUpsert(id: uid, nickname: nickname,
                                 profileImage: profileImage, createdAt: Date())
        do {
            try await supabase
                .from("users")
                .upsert(payload, onConflict: "id")
                .execute()

            // upsert 후 streak_shields 포함한 전체 유저 정보 조회
            let fetched: OQUser = try await supabase
                .from("users")
                .select()
                .eq("id", value: uid)
                .single()
                .execute()
                .value
            currentUser = fetched
        } catch {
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
        UserApi.shared.logout { [weak self] _ in
            self?.currentUser = nil
        }
    }

    private func handleError(_ err: Error) {
        error     = err.localizedDescription
        isLoading = false
    }
}
