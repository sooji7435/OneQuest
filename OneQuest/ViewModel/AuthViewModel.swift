import SwiftUI
import Combine
import KakaoSDKUser
import KakaoSDKAuth
import KakaoSDKCommon
import AuthenticationServices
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

        if let storedUID = UserDefaults.standard.string(forKey: "appleUserUID") {
            let appleUserID = storedUID.replacingOccurrences(of: "apple_", with: "")
            ASAuthorizationAppleIDProvider().getCredentialState(forUserID: appleUserID) { [weak self] state, _ in
                guard state == .authorized else {
                    UserDefaults.standard.removeObject(forKey: "appleUserUID")
                    return
                }
                Task { @MainActor in
                    await self?.fetchUserFromSupabase(uid: storedUID)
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
                        uid:          "kakao_\(kakaoId)",
                        nickname:     nickname,
                        profileImage: profileImage
                    )
                    cont.resume()
                }
            }
        }
    }

    // MARK: - Apple 로그인

    func handleAppleSignInResult(_ result: Result<ASAuthorization, Error>) {
        switch result {
        case .success(let auth):
            guard let credential = auth.credential as? ASAuthorizationAppleIDCredential else { return }
            isLoading = true
            error = nil
            Task { await handleAppleCredential(credential) }
        case .failure(let err):
            if (err as? ASAuthorizationError)?.code != .canceled {
                error = err.localizedDescription
            }
        }
    }

    private func handleAppleCredential(_ credential: ASAuthorizationAppleIDCredential) async {
        let uid = "apple_\(credential.user)"

        // 기존 유저면 닉네임 유지 (Apple은 최초 로그인 시에만 이름 제공)
        if let existing: OQUser = try? await supabase
            .from("users").select().eq("id", value: uid).single().execute().value {
            currentUser = existing
            UserDefaults.standard.set(uid, forKey: "appleUserUID")
            isLoading = false
            return
        }

        // 신규 유저: Apple이 제공한 이름 사용
        var nickname = "Apple 사용자"
        if let fullName = credential.fullName {
            let name = [fullName.familyName, fullName.givenName].compactMap { $0 }.joined()
            if !name.isEmpty { nickname = name }
        }

        await upsertUser(uid: uid, nickname: nickname, profileImage: nil)
        UserDefaults.standard.set(uid, forKey: "appleUserUID")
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

    private func fetchUserFromSupabase(uid: String) async {
        do {
            let fetched: OQUser = try await supabase
                .from("users")
                .select()
                .eq("id", value: uid)
                .single()
                .execute()
                .value
            currentUser = fetched
        } catch {
            dlog("Apple 세션 복원 실패: \(error)")
            UserDefaults.standard.removeObject(forKey: "appleUserUID")
        }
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
        if let uid = currentUser?.id, uid.hasPrefix("kakao_") {
            UserApi.shared.logout { _ in }
        }
        UserDefaults.standard.removeObject(forKey: "appleUserUID")
        currentUser = nil
    }

    // MARK: - 회원 탈퇴

    func deleteAccount() async {
        guard let uid = currentUser?.id else { return }
        do {
            try await supabase.from("comments").delete().eq("user_id", value: uid).execute()
            try await supabase.from("certifications").delete().eq("user_id", value: uid).execute()
            try await supabase.from("custom_quests").delete().eq("user_id", value: uid).execute()
            try await supabase.from("crew_members").delete().eq("user_id", value: uid).execute()
            try await supabase.from("users").delete().eq("id", value: uid).execute()
        } catch {
            dlog("회원 탈퇴 오류: \(error)")
        }
        logout()
    }
}
