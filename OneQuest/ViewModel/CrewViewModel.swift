import SwiftUI
import Combine
import Supabase

@MainActor
class CrewViewModel: ObservableObject {
    @Published var crew: OQCrew?
    @Published var memberStatuses: [CrewMemberStatus] = []
    @Published var isLoading = false
    @Published var joinError: String?
    @Published var loadError: String?
    @Published var crewIsFull = false

    private var realtimeChannel: RealtimeChannelV2?

    // MARK: - 내 크루 로드

    func loadMyCrew(userId: String) async {
        isLoading = true
        loadError = nil
        do {
            // crew_members에서 내가 속한 crew_id 조회
            let members: [OQCrewMember] = try await supabase
                .from("crew_members")
                .select()
                .eq("user_id", value: userId)
                .execute()
                .value

            guard let crewId = members.first?.crewId else {
                isLoading = false
                return
            }

            // 크루 정보
            crew = try await supabase
                .from("crews")
                .select()
                .eq("id", value: crewId)
                .single()
                .execute()
                .value

            // 오늘 인증 현황 로드 + 실시간 구독
            await loadTodayStatuses(crewId: crewId)
            subscribeToToday(crewId: crewId)

        } catch {
            dlog("크루 로드 실패: \(error)")
            loadError = "네트워크 연결을 확인해주세요."
        }
        isLoading = false
    }

    // MARK: - 오늘 인증 현황

    private func loadTodayStatuses(crewId: String) async {
        let today = DateHelper.todayString()
        do {
            // 크루 멤버 전체
            let members: [OQCrewMember] = try await supabase
                .from("crew_members")
                .select()
                .eq("crew_id", value: crewId)
                .execute()
                .value

            // 오늘 인증 목록
            let certs: [OQCertification] = try await supabase
                .from("certifications")
                .select()
                .eq("crew_id", value: crewId)
                .eq("date", value: today)
                .execute()
                .value

            let certMap = Dictionary(uniqueKeysWithValues: certs.map { ($0.userId, $0) })

            // 유저 정보 한 번에 조회
            let userIds = members.map { $0.userId }
            let users: [OQUser] = (try? await supabase
                .from("users")
                .select()
                .in("id", values: userIds)
                .execute()
                .value) ?? []
            let userMap = Dictionary(uniqueKeysWithValues: users.map { ($0.id, $0) })

            memberStatuses = members.map { m in
                CrewMemberStatus(
                    id:           m.userId,
                    nickname:     userMap[m.userId]?.nickname ?? "알 수 없음",
                    profileImage: userMap[m.userId]?.profileImage,
                    avatarColor:  avatarColor(for: m.userId),
                    cert:         certMap[m.userId]
                )
            }

        } catch {
            dlog("상태 로드 실패: \(error)")
        }
    }

    // MARK: - Realtime 구독 (certifications 변경 감지)

    private func subscribeToToday(crewId: String) {
        // 기존 구독 먼저 취소
        let old = realtimeChannel
        Task { await old?.unsubscribe() }

        let channel = supabase.realtimeV2.channel("crew-\(crewId)")
        realtimeChannel = channel  // Task 시작 전에 할당

        let changes = channel.postgresChange(
            AnyAction.self,
            schema: "public",
            table:  "certifications",
            filter: .eq("crew_id", value: crewId)
        )

        Task {
            try? await channel.subscribeWithError()
            for await _ in changes {
                await loadTodayStatuses(crewId: crewId)
            }
        }
    }

    // MARK: - 인증 제출

    func submitCertification(userId: String, questId: String, image: UIImage?, note: String, nickname: String) async throws {
        guard let crewId = crew?.id else { return }

        var imageUrl: String? = nil
        if let image {
            imageUrl = try await uploadImage(image, crewId: crewId, userId: userId)
        }

        let today = DateHelper.todayString()
        let cert = OQCertification(
            id:          UUID().uuidString,
            crewId:      crewId,
            userId:      userId,
            questId:     questId,
            imageUrl:    imageUrl,
            note:        note.isEmpty ? nil : note,
            certifiedAt: Date(),
            date:        today
        )

        try await supabase
            .from("certifications")
            .upsert(cert, onConflict: "crew_id,user_id,date")
            .execute()

        // 오늘은 인증했으니 알림을 내일로 미룬다
        await NotificationService.shared.scheduleQuestReminder(
            at: DateHelper.nextReminder(doneToday: true)
        )

        // 크루원들에게 푸시 알림
        await NotificationService.shared.notifyCert(
            crewId:            crewId,
            certifierNickname: nickname,
            excludeUserId:     userId
        )

        // 제출 후 즉시 반영
        await loadTodayStatuses(crewId: crewId)
    }
    
    

    // MARK: - Storage 이미지 업로드

    private func uploadImage(_ image: UIImage, crewId: String, userId: String) async throws -> String {
        let maxSize: CGFloat = 1080
        let scale = min(maxSize / image.size.width, maxSize / image.size.height, 1)
        let resized: UIImage
        if scale < 1 {
            let newSize = CGSize(width: image.size.width * scale, height: image.size.height * scale)
            let renderer = UIGraphicsImageRenderer(size: newSize)
            resized = renderer.image { _ in image.draw(in: CGRect(origin: .zero, size: newSize)) }
        } else {
            resized = image
        }
        guard let data = resized.jpegData(compressionQuality: 0.8) else {
            throw NSError(domain: "OneQuest", code: -1,
                          userInfo: [NSLocalizedDescriptionKey: "이미지 변환 실패"])
        }
        let today = DateHelper.todayString()
        let path  = "\(crewId)/\(today)/\(userId).jpg"

        try await supabase.storage
            .from("certifications")
            .upload(path, data: data, options: FileOptions(contentType: "image/jpeg", upsert: true))

        let urlResponse = try supabase.storage
            .from("certifications")
            .getPublicURL(path: path)

        return urlResponse.absoluteString
    }

    // MARK: - 크루 이름 변경

    func updateCrewName(_ name: String) async throws {
        guard let crewId = crew?.id else { return }
        try await supabase
            .from("crews")
            .update(["name": name])
            .eq("id", value: crewId)
            .execute()
        crew?.name = name
    }

    // MARK: - 크루 생성

    func createCrew(name: String, userId: String) async throws {
        guard !name.trimmingCharacters(in: .whitespaces).isEmpty, name.count <= 30 else { return }
        let crewId     = UUID().uuidString
        let inviteCode = String(crewId.prefix(6).uppercased())

        let newCrew = OQCrew(
            id:         crewId,
            name:       name,
            inviteCode: inviteCode,
            createdBy:  userId,
            createdAt:  Date()
        )

        try await supabase.from("crews").insert(newCrew).execute()
        try await supabase.from("crew_members").insert([
            "crew_id": crewId,
            "user_id": userId
        ]).execute()

        crew = newCrew
        await loadTodayStatuses(crewId: crewId)
        subscribeToToday(crewId: crewId)
    }

    // MARK: - 초대 코드로 크루 참여

    func joinCrew(inviteCode: String, userId: String, isPremium: Bool = false) async {
        joinError = nil
        crewIsFull = false
        do {
            let found: OQCrew = try await supabase
                .from("crews")
                .select()
                .eq("invite_code", value: inviteCode.uppercased())
                .single()
                .execute()
                .value

            // 이미 멤버인지 확인
            let existing: [OQCrewMember] = try await supabase
                .from("crew_members")
                .select()
                .eq("crew_id", value: found.id)
                .eq("user_id", value: userId)
                .execute()
                .value

            if existing.isEmpty {
                // 무료 플랜 인원 제한 확인
                let allMembers: [OQCrewMember] = try await supabase
                    .from("crew_members")
                    .select()
                    .eq("crew_id", value: found.id)
                    .execute()
                    .value

                if !isPremium && allMembers.count >= SubscriptionManager.freeCrewLimit {
                    crewIsFull = true
                    return
                }

                try await supabase.from("crew_members").insert([
                    "crew_id": found.id,
                    "user_id": userId
                ]).execute()
            }

            crew = found
            await loadTodayStatuses(crewId: found.id)
            subscribeToToday(crewId: found.id)

        } catch {
            joinError = "초대 코드를 다시 확인해주세요."
        }
    }
    
    func leaveCrew(userId: String) async {
        guard let crewId = crew?.id else { return }
        
        do {
            try await supabase
                .from("crew_members")
                .delete()
                .eq("crew_id", value: crewId)
                .eq("user_id", value: userId)
                .execute()
            
            crew = nil
            memberStatuses = []
            await realtimeChannel?.unsubscribe()
            realtimeChannel = nil
            
        } catch {
            dlog("❌ 크루 탈퇴 실패: \(error)")
        }
    }
    
    func disbandCrew(userId: String) async {
        guard let crewId = crew?.id,
              crew?.createdBy == userId else {
            dlog("❌ 크루장만 해체 가능")
            return
        }
        do {
            // crews 삭제 → CASCADE로 crew_members, certifications 자동 삭제
            try await supabase.from("crews").delete().eq("id", value: crewId).execute()
            crew = nil
            memberStatuses = []
            await realtimeChannel?.unsubscribe()
            realtimeChannel = nil
        } catch {
            dlog("❌ 크루 해체 실패: \(error)")
        }
    }

    // MARK: - 딥링크로 참여

    func joinByDeepLink(_ code: String, userId: String) async {
        await joinCrew(inviteCode: code, userId: userId)
    }

    // MARK: - 유틸

    private func avatarColor(for uid: String) -> String {
        let colors = ["5BBB6A","F4A7B9","80B4F0","F5C26B","B8A0E8","F09080","A0C4FF"]
        return colors[abs(uid.hashValue) % colors.count]
    }

    var doneCount: Int  { memberStatuses.filter(\.isDone).count }
    var doneRatio: Double {
        guard !memberStatuses.isEmpty else { return 0 }
        return Double(doneCount) / Double(memberStatuses.count)
    }

    deinit {
        let channel = realtimeChannel
        Task { await channel?.unsubscribe() }
    }
    

}
