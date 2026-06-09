import Foundation
import Combine
import Supabase

// Supabase에서 아래 SQL을 실행해서 테이블을 만들어야 합니다:
//
// create table comments (
//   id          text primary key,
//   cert_id     text references certifications(id) on delete cascade,
//   user_id     text references users(id),
//   nickname    text not null,
//   content     text not null,
//   created_at  timestamptz default now() not null
// );
// alter table comments enable row level security;
// create policy "크루원 읽기" on comments for select using (true);
// create policy "본인 쓰기"   on comments for insert with check (auth.uid()::text = user_id);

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
        let comment = OQComment(
            id:        UUID().uuidString,
            certId:    certId,
            userId:    userId,
            nickname:  nickname,
            content:   content,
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
            print("댓글 등록 실패: \(error)")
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
            print("댓글 로드 실패: \(error)")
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
            filter: "cert_id=eq.\(certId)"
        )

        Task {
            await channel.subscribe()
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
