import SwiftUI

struct FeedDetailView: View {
    let status: CrewMemberStatus

    @EnvironmentObject var authVM: AuthViewModel
    @StateObject private var commentVM = FeedCommentViewModel()
    @State private var inputText = ""
    @FocusState private var inputFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 0) {
                        photoSection
                        infoSection
                            .padding(.horizontal, 16)
                            .padding(.top, 14)
                        Divider()
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                        commentsSection
                            .padding(.horizontal, 16)
                            .padding(.bottom, 16)
                        Color.clear.frame(height: 1).id("bottom")
                    }
                }
                .onChange(of: commentVM.comments.count) { _, _ in
                    withAnimation { proxy.scrollTo("bottom") }
                }
            }

            // 댓글 입력창
            VStack(spacing: 0) {
                Divider()
                HStack(spacing: 10) {
                    TextField("댓글 달기...", text: $inputText)
                        .font(F.reg(14))
                        .focused($inputFocused)
                        .submitLabel(.send)
                        .onSubmit { submitComment() }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Color(UIColor.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 20))

                    Button(action: submitComment) {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 32))
                            .foregroundColor(
                                inputText.trimmingCharacters(in: .whitespaces).isEmpty
                                ? Color(UIColor.systemGray3) : .oqGreen
                            )
                    }
                    .disabled(inputText.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Color(UIColor.systemBackground))
            }
        }
        .background(Color.oqBg.ignoresSafeArea())
        .navigationTitle(status.nickname)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            guard let certId = status.cert?.id else { return }
            await commentVM.load(certId: certId)
        }
        .onDisappear {
            commentVM.cleanup()
        }
    }

    @ViewBuilder
    private var photoSection: some View {
        if let urlStr = status.cert?.imageUrl, let url = URL(string: urlStr) {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let img):
                    img.resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity)
                default:
                    Color(hex: status.avatarColor).opacity(0.25)
                        .frame(maxWidth: .infinity)
                        .aspectRatio(1, contentMode: .fit)
                }
            }
        } else {
            ZStack {
                Color(hex: status.avatarColor).opacity(0.2)
                    .frame(maxWidth: .infinity)
                    .aspectRatio(1, contentMode: .fit)
                Avatar(name: String(status.nickname.prefix(1)),
                       color: Color(hex: status.avatarColor), size: 60)
            }
        }
    }

    private var infoSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            NavigationLink(destination: HistoryView(userId: status.id, nickname: status.nickname)) {
                HStack(spacing: 8) {
                    Avatar(name: String(status.nickname.prefix(1)),
                           color: Color(hex: status.avatarColor), size: 28)
                    Text(status.nickname)
                        .font(F.med(15)).foregroundColor(.oqText)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11)).foregroundColor(.oqSub)
                }
            }
            .buttonStyle(.plain)
            if let note = status.cert?.note, !note.isEmpty {
                Text(note)
                    .font(F.reg(14)).foregroundColor(.oqSub)
            }
        }
    }

    @ViewBuilder
    private var commentsSection: some View {
        if commentVM.isLoading {
            ProgressView()
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
        } else if commentVM.comments.isEmpty {
            Text("첫 댓글을 남겨보세요 💬")
                .font(F.reg(13)).foregroundColor(.oqSub)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.vertical, 20)
        } else {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(commentVM.comments) { comment in
                    HStack(alignment: .top, spacing: 6) {
                        Text(comment.nickname)
                            .font(F.med(13)).foregroundColor(.oqText)
                        Text(comment.content)
                            .font(F.reg(13)).foregroundColor(.oqSub)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    private func submitComment() {
        guard let user = authVM.currentUser,
              let certId = status.cert?.id,
              !inputText.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        let text = inputText
        inputText = ""
        Task {
            await commentVM.post(certId: certId, userId: user.id,
                                 nickname: user.nickname, content: text,
                                 certOwnerUserId: status.id)
        }
    }
}
