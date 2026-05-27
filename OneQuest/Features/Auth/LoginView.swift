import SwiftUI

struct LoginView: View {
    @EnvironmentObject var authVM: AuthViewModel

    var body: some View {
        VStack(spacing: 0) {
            Spacer()
            VStack(spacing: 16) {
                Mascot(size: 100)
                Text("OneQuest").font(F.logo(36)).foregroundColor(.oqText)
                Text("작은 미션으로, 우리를 연결해.").font(F.reg(15)).foregroundColor(.oqSub)
            }
            Spacer()
            VStack(spacing: 12) {
                Button(action: { authVM.loginWithKakao() }) {
                    HStack(spacing: 10) {
                        // Assets에 kakao_logo 이미지 추가 필요
                        // Image("kakao_logo").resizable().frame(width: 20, height: 20)
                        Image(systemName: "message.fill")   // 임시 아이콘
                            .foregroundColor(Color(hex: "3C1E1E"))
                        Text("카카오로 시작하기")
                            .font(F.semi(16))
                            .foregroundColor(Color(hex: "3C1E1E"))
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 15)
                    .background(Color(hex: "FEE500"))
                    .cornerRadius(14)
                }
                .disabled(authVM.isLoading)

                if let err = authVM.error {
                    Text(err).font(F.reg(12)).foregroundColor(.red).multilineTextAlignment(.center)
                }

                if authVM.isLoading {
                    ProgressView()
                }
            }
            .padding(.horizontal, 32).padding(.bottom, 52)
        }
        .background(Color.oqBg.ignoresSafeArea())
    }
}
