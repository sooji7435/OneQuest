import Foundation
import Combine
import Supabase

@MainActor
class FeedCommentViewModel: ObservableObject {
    @Published var comments: [OQComment] = []
    @Published var isLoading = false

    private var realtimeChannel: RealtimeChannelV2?

    func load(certId: String) async {
        isLoading = true
        await fetchComments(certId: certId)
        isLoading = false
        subscribe(certId: certId)
    }

    func post(certId: String, userId: String, nickname: String, content: String, certOwnerUserId: String) async {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.count <= 500 else { return }
        let comment = OQComment(
            id:        UUID().uuidString,
            certId:    certId,
            userId:    userId,
            nickname:  nickname,
            content:   trimmed,
            createdAt: Date()
        )
        do {
            try await supabase.from("comments").insert(comment).execute()
            comments.append(comment)
            await NotificationService.shared.notifyComment(
                certOwnerUserId:   certOwnerUserId,
                commenterId:       userId,
                commenterNickname: nickname
            )
        } catch {
            dlog("댓글 등록 실패: \(error)")
        }
    }

    private func fetchComments(certId: String) async {
        do {
            comments = try await supabase
                .from("comments")
                .select()
                .eq("cert_id", value: certId)
                .order("created_at")
                .execute()
                .value
        } catch {
            dlog("댓글 로드 실패: \(error)")
        }
    }

    private func subscribe(certId: String) {
        let old = realtimeChannel
        Task { await old?.unsubscribe() }

        let channel = supabase.realtimeV2.channel("comments-\(certId)")
        realtimeChannel = channel

        let changes = channel.postgresChange(
            AnyAction.self,
            schema: "public",
            table:  "comments",
            filter: .eq("cert_id", value: certId)
        )

        Task {
            try? await channel.subscribeWithError()
            for await _ in changes {
                await fetchComments(certId: certId)
            }
        }
    }

    func cleanup() {
        let channel = realtimeChannel
        realtimeChannel = nil
        Task { await channel?.unsubscribe() }
    }
}
