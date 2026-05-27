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
                ForEach([("link","링크 복사",Color(hex:"80B4F0")),
                         ("message.fill","카카오톡",Color(hex:"5BBB6A")),
                         ("qrcode","QR 코드",Color(hex:"F5C26B")),
                         ("ellipsis","더보기",Color(hex:"B8A0E8"))], id: \.1) { icon, label, color in
                    VStack(spacing: 8) {
                        ZStack {
                            Circle().fill(color.opacity(0.15)).frame(width: 54, height: 54)
                            Image(systemName: icon).font(.system(size: 20)).foregroundColor(color)
                        }
                        Text(label).font(F.reg(11)).foregroundColor(.oqSub)
                    }
                    .frame(maxWidth: .infinity)
                    .onTapGesture {
                        if let code = crew?.inviteCode {
                            UIPasteboard.general.string = "onequest://crew/join?code=\(code)"
                        }
                    }
                }
            }
            Spacer()
            Button("닫기") { dismiss() }.font(F.reg(15)).foregroundColor(.oqSub).padding(.bottom, 24)
        }
        .padding(.horizontal, 20)
        .presentationDetents([.height(340)])
    }
}

#Preview {
    InviteSheet(crew: OQCrew(
        id: "preview-crew",
        name: "우리의 크루",
        inviteCode: "ABC123",
        createdBy: "kakao_123",
        createdAt: Date()
    ))
}
