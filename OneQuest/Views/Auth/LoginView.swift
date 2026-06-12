import SwiftUI
import AuthenticationServices

struct LoginView: View {
    @EnvironmentObject var authVM: AuthViewModel

    var body: some View {
        VStack(spacing: 0) {
            Spacer()
            VStack(spacing: 12) {
                HStack(spacing: 0) {
                    Text("One").font(F.logoBlack(36)).foregroundColor(.oqText)
                    Text("Quest").font(F.logoBlack(36)).foregroundColor(.oqGreen)
                }
                Text("작은 미션으로, 우리를 연결해.").font(F.reg(15)).foregroundColor(.oqSub)
            }
            Spacer()
            VStack(spacing: 12) {
                Button(action: { Task { await authVM.loginWithKakao() } }) {
                    HStack(spacing: 10) {
                        Image(systemName: "message.fill")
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

                SignInWithAppleButton(.signIn) { request in
                    request.requestedScopes = [.fullName, .email]
                } onCompletion: { result in
                    authVM.handleAppleSignInResult(result)
                }
                .signInWithAppleButtonStyle(.white)
                .frame(maxWidth: .infinity, maxHeight: 50)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .disabled(authVM.isLoading)

                if let err = authVM.error {
                    Text(err).font(F.reg(11)).foregroundColor(.red)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.horizontal, 32).padding(.bottom, 52)
        }
        .background(Color.oqBg.ignoresSafeArea())
    }
}

#Preview {
    LoginView()
        .environmentObject(AuthViewModel())
}
