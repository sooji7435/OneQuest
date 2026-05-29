//
//  InviteViewModel.swift
//  OneQuest
//
//  Created by 박윤수 on 5/27/26.
//

import SwiftUI
import Combine
import CoreImage.CIFilterBuiltins
import KakaoSDKShare
import KakaoSDKTemplate

@MainActor
class InviteViewModel: ObservableObject {
    let crew: OQCrew?

    @Published var copiedToast = false
    @Published var showQR      = false
    @Published var showShare   = false

    init(crew: OQCrew?) {
        self.crew = crew
    }

    var inviteLink: String {
        "onequest://crew/join?code=\(crew?.inviteCode ?? "")"
    }

    // MARK: - 링크 복사

    func copyLink() {
        UIPasteboard.general.string = inviteLink
        copiedToast = true
        Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            copiedToast = false
        }
    }

    // MARK: - 카카오톡 공유

    func shareToKakao() {
        let crewName = crew?.name ?? "크루"
        let code     = crew?.inviteCode ?? ""

        let link = Link(
            webUrl:                 URL(string: "https://onequest.app/crew?code=\(code)"),
            mobileWebUrl:           URL(string: "onequest://crew/join?code=\(code)"),
            androidExecutionParams: ["code": code],
            iosExecutionParams:     ["code": code]
        )

        let feed = FeedTemplate(
            content: Content(
                title:       "[\(crewName)] 크루에 초대합니다! 🎯",
                imageUrl:    URL(string: "https://onequest.app/og-image.png")!,
                description: "초대 코드: \(code)\n함께 퀘스트를 완료해요!",
                link:        link
            ),
            buttons: [Button(title: "크루 참여하기", link: link)]
        )

        if ShareApi.isKakaoTalkSharingAvailable() {
            ShareApi.shared.shareDefault(templatable: feed) { result, error in
                if let error { print("카카오 공유 실패: \(error)"); return }
                if let result { UIApplication.shared.open(result.url) }
            }
        } else {
            if let url = ShareApi.shared.makeDefaultUrl(templatable: feed) {
                    UIApplication.shared.open(url)
                }
        }
    }

    // MARK: - QR 생성

    func generateQR() -> UIImage? {
        let context = CIContext()
        let filter  = CIFilter.qrCodeGenerator()
        filter.setValue(Data(inviteLink.utf8), forKey: "inputMessage")
        filter.setValue("M", forKey: "inputCorrectionLevel")
        guard let output = filter.outputImage else { return nil }
        let scaled = output.transformed(by: CGAffineTransform(scaleX: 10, y: 10))
        guard let cgImage = context.createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}
