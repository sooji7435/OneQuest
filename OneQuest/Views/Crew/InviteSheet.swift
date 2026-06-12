//
//  InviteSheet.swift
//  OneQuest
//
//  Created by 박윤수 on 5/27/26.
//

import SwiftUI

struct InviteSheet: View {
    let crew: OQCrew?
    @Environment(\.dismiss) var dismiss
    @StateObject private var vm: InviteViewModel

    init(crew: OQCrew?) {
        self.crew = crew
        _vm = StateObject(wrappedValue: InviteViewModel(crew: crew))
    }

    var body: some View {
        VStack(spacing: 20) {
            Capsule().fill(Color.oqHair).frame(width: 36, height: 4).padding(.top, 12)
            Text("친구 초대하기").font(F.bold(18)).foregroundColor(.oqText)

            if let code = crew?.inviteCode {
                VStack(spacing: 8) {
                    Text("초대 코드").font(F.reg(13)).foregroundColor(.oqSub)
                    Text(code).font(F.bold(32)).foregroundColor(.oqGreen)
                        .tracking(8)
                }
                .padding(20).background(Color.oqGreenLight).cornerRadius(16)
            }

            HStack(spacing: 0) {
                InviteActionButton(icon: "link", label: "링크 복사", color: Color(hex: "80B4F0")) {
                    vm.copyLink()
                }
                InviteActionButton(icon: "message.fill", label: "카카오톡", color: Color(hex: "5BBB6A")) {
                    vm.shareToKakao()
                }
                InviteActionButton(icon: "qrcode", label: "QR 코드", color: Color(hex: "F5C26B")) {
                    vm.showQR = true
                }
                InviteActionButton(icon: "ellipsis", label: "더보기", color: Color(hex: "B8A0E8")) {
                    vm.showShare = true
                }
            }

            if vm.copiedToast {
                Text("링크가 복사되었어요 ✓")
                    .font(F.med(13)).foregroundColor(.white)
                    .padding(.horizontal, 16).padding(.vertical, 8)
                    .background(Capsule().fill(Color.oqGreen))
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }

            Spacer()
            Button("닫기") { dismiss() }.font(F.reg(15)).foregroundColor(.oqSub).padding(.bottom, 24)
        }
        .padding(.horizontal, 20)
        .presentationDetents([.height(360)])
        .sheet(isPresented: $vm.showShare) {
            ShareSheet(items: [vm.inviteLink])
        }
        .sheet(isPresented: $vm.showQR) {
            QRSheet(vm: vm, crewName: crew?.name ?? "")
        }
    }
}

// MARK: - 버튼 컴포넌트

private struct InviteActionButton: View {
    let icon: String
    let label: String
    let color: Color
    let action: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle().fill(color.opacity(0.15)).frame(width: 54, height: 54)
                Image(systemName: icon).font(.system(size: 20)).foregroundColor(color)
            }
            Text(label).font(F.reg(11)).foregroundColor(.oqSub)
        }
        .frame(maxWidth: .infinity)
        .onTapGesture { action() }
    }
}

// MARK: - iOS 기본 공유 시트

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - QR 시트

struct QRSheet: View {
    @ObservedObject var vm: InviteViewModel
    let crewName: String
    @Environment(\.dismiss) var dismiss

    var body: some View {
        VStack(spacing: 24) {
            Capsule().fill(Color.oqHair).frame(width: 36, height: 4).padding(.top, 12)
            Text("QR 코드").font(F.bold(18)).foregroundColor(.oqText)
            Text(crewName).font(F.reg(14)).foregroundColor(.oqSub)

            if let qrImage = vm.generateQR() {
                Image(uiImage: qrImage)
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 220, height: 220)
                    .padding(20)
                    .background(Color.white)
                    .cornerRadius(20)
                    .shadow(color: .black.opacity(0.08), radius: 12, y: 4)
            }

            Text("카메라로 스캔하면 크루에 참여할 수 있어요")
                .font(F.reg(13)).foregroundColor(.oqSub)
                .multilineTextAlignment(.center)

            Spacer()
            Button("닫기") { dismiss() }.font(F.reg(15)).foregroundColor(.oqSub).padding(.bottom, 24)
        }
        .padding(.horizontal, 32)
        .presentationDetents([.height(460)])
    }
}

#Preview {
    InviteSheet(crew: OQCrew(
        id: "preview-crew",
        name: "우리의 크루",
        inviteCode: "ABC123",
        createdBy: "00000000-0000-0000-0000-000000000000",
        createdAt: Date()
    ))
}
