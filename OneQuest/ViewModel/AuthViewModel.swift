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

    init() {
        restoreSession()
    }

    var isLoggedIn: Bool { currentUser != nil }

    // MARK: - 세션 복원 (앱 재시작 시)

    private func restoreSession() {
        if AuthApi.hasToken() {
            UserApi.shared.accessTokenInfo { [weak self] _, error in
                if error != nil { return }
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
                    dlog("카카오 로그인 오류: \(err.localizedDescription)")
                    self?.isLoading = false
                    return
                }
                Task { @MainActor in await self?.fetchKakaoUserAndUpsert() }
            }
        } else {
            UserApi.shared.loginWithKakaoAccount { [weak self] _, err in
                if let err {
                    dlog("카카오 로그인 오류: \(err.localizedDescription)")
                    self?.isLoading = false
                    return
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
                    dlog("카카오 유저 정보 오류: \(err.localizedDescription)")
                    self.isLoading = false
                    cont.resume(); return
                }
                guard let kakaoId  = user?.id,
                      let nickname = user?.kakaoAccount?.profile?.nickname else {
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

            let fetched: OQUser = try await supabase
                .from("users")
                .select()
                .eq("id", value: uid)
                .single()
                .execute()
                .value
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
        UserApi.shared.logout { [weak self] _ in
            self?.currentUser = nil
        }
    }
}
