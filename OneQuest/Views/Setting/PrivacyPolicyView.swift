import SwiftUI
import WebKit

struct PrivacyPolicyView: View {
    var body: some View {
        PrivacyWebView()
            .navigationTitle("개인정보 처리방침")
            .navigationBarTitleDisplayMode(.inline)
            .background(Color.oqBg.ignoresSafeArea())
    }
}

private struct PrivacyWebView: UIViewRepresentable {
    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.backgroundColor = UIColor.systemBackground
        webView.isOpaque = false
        webView.loadHTMLString(htmlContent, baseURL: nil)
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    private var htmlContent: String {
        """
        <!DOCTYPE html>
        <html lang="ko">
        <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <style>
            body { font-family: -apple-system, sans-serif; font-size: 15px; color: #1a1a1a;
                   line-height: 1.7; padding: 20px; background: #FAFAF7; }
            h1 { font-size: 20px; font-weight: 700; margin-bottom: 4px; }
            h2 { font-size: 16px; font-weight: 600; margin-top: 28px; margin-bottom: 8px; color: #1a1a1a; }
            p, li { color: #444; font-size: 14px; }
            ul { padding-left: 20px; }
            table { width: 100%; border-collapse: collapse; font-size: 13px; margin: 10px 0; }
            th { background: #eee; padding: 8px; text-align: left; border: 1px solid #ddd; }
            td { padding: 8px; border: 1px solid #ddd; color: #444; }
            hr { border: none; border-top: 1px solid #E4E2DC; margin: 20px 0; }
            .subtitle { color: #9A9A9A; font-size: 13px; }
        </style>
        </head>
        <body>
        <h1>OneQuest 개인정보 처리방침</h1>
        <p class="subtitle">시행일: 2026년 6월 11일</p>
        <hr>

        <h2>1. 개인정보의 처리 목적</h2>
        <p>OneQuest는 다음의 목적을 위해 개인정보를 수집·이용합니다. 수집된 정보는 아래 목적 이외의 용도로 사용되지 않습니다.</p>
        <ul>
            <li>회원 가입 및 본인 확인 (카카오 로그인, Apple 로그인)</li>
            <li>퀘스트 인증 기록 관리 및 통계 제공</li>
            <li>크루(그룹) 기능 운영 및 초대 처리</li>
            <li>퀘스트 마감 전 알림 발송</li>
            <li>크루원 인증/댓글 알림 발송</li>
        </ul>
        <hr>

        <h2>2. 수집하는 개인정보 항목</h2>
        <table>
            <tr><th>구분</th><th>수집 항목</th><th>수집 방법</th></tr>
            <tr><td>필수</td><td>소셜 로그인 고유 식별자(UID), 닉네임</td><td>카카오/Apple 로그인</td></tr>
            <tr><td>선택</td><td>프로필 사진</td><td>사용자 직접 업로드</td></tr>
            <tr><td>서비스 이용</td><td>퀘스트 인증 사진, 인증 기록, 댓글</td><td>앱 내 직접 입력</td></tr>
            <tr><td>자동 수집</td><td>기기 푸시 토큰(APNs Token)</td><td>알림 권한 허용 시</td></tr>
        </table>
        <p>앱은 광고 식별자(IDFA) 및 위치 정보를 수집하지 않습니다.</p>
        <hr>

        <h2>3. 개인정보의 보유 및 이용 기간</h2>
        <p>회원 탈퇴 시 모든 개인정보 및 콘텐츠(인증 사진 포함)를 즉시 파기합니다. 단, 관련 법령에 의해 보존이 필요한 경우 해당 기간 동안 보관합니다.</p>
        <ul>
            <li>전자상거래 기록: 5년 (전자상거래 등에서의 소비자 보호에 관한 법률)</li>
            <li>서비스 이용 기록·접속 로그: 3개월 (통신비밀보호법)</li>
        </ul>
        <hr>

        <h2>4. 개인정보의 제3자 제공</h2>
        <p>앱은 사용자의 개인정보를 원칙적으로 제3자에게 제공하지 않습니다. 다만, 아래의 경우에는 예외로 합니다.</p>
        <ul>
            <li>사용자가 사전에 동의한 경우</li>
            <li>법령의 규정에 의거하거나 수사 기관의 요청이 있는 경우</li>
        </ul>
        <hr>

        <h2>5. 개인정보 처리의 위탁</h2>
        <table>
            <tr><th>수탁 업체</th><th>위탁 업무</th><th>보유 기간</th></tr>
            <tr><td>Supabase Inc.</td><td>데이터베이스 및 파일 스토리지 운영</td><td>서비스 이용 기간</td></tr>
            <tr><td>카카오(주)</td><td>소셜 로그인 인증 처리</td><td>인증 완료 시까지</td></tr>
            <tr><td>Apple Inc.</td><td>Apple 로그인, 푸시 알림(APNs) 전송</td><td>서비스 이용 기간</td></tr>
        </table>
        <hr>

        <h2>6. 앱 접근 권한 안내</h2>
        <table>
            <tr><th>권한</th><th>용도</th><th>필수 여부</th></tr>
            <tr><td>카메라</td><td>퀘스트 인증 사진 촬영</td><td>선택</td></tr>
            <tr><td>사진 라이브러리</td><td>퀘스트 인증 사진 선택</td><td>선택</td></tr>
            <tr><td>알림</td><td>퀘스트 마감 알림, 크루 활동 알림</td><td>선택</td></tr>
        </table>
        <p>권한은 기기 설정 &gt; OneQuest에서 언제든지 변경할 수 있습니다.</p>
        <hr>

        <h2>7. 이용자의 권리와 행사 방법</h2>
        <ul>
            <li>개인정보 열람·정정·삭제 요청</li>
            <li>개인정보 처리 정지 요청</li>
            <li>회원 탈퇴 (앱 내 프로필 화면에서 직접 탈퇴 가능)</li>
        </ul>
        <hr>

        <h2>8. 개인정보의 안전성 확보 조치</h2>
        <ul>
            <li>모든 통신은 HTTPS(TLS)로 암호화하여 전송합니다.</li>
            <li>데이터베이스 접근은 Row Level Security(RLS)를 적용하여 사용자별로 엄격히 제어합니다.</li>
            <li>소셜 로그인 방식을 사용하여 비밀번호를 별도 저장하지 않습니다.</li>
        </ul>
        <hr>

        <h2>9. 개인정보 보호 책임자</h2>
        <ul>
            <li><strong>책임자:</strong> 박윤수</li>
            <li><strong>이메일:</strong> bys0634@gmail.com</li>
        </ul>
        <p>개인정보 관련 문의사항은 이메일로 연락주시면 3영업일 이내에 답변드리겠습니다.</p>
        <hr>

        <h2>10. 방침 변경 안내</h2>
        <p>본 개인정보 처리방침은 법령·정책 변경이나 서비스 변경에 따라 수정될 수 있습니다. 변경 시 이 페이지를 통해 사전 안내합니다.</p>
        </body>
        </html>
        """
    }
}
