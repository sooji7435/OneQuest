//
//  CertThumb.swift
//  OneQuest
//
//  Created by 박윤수 on 5/27/26.
//

import SwiftUI

struct CertThumb: View {
    let status: CrewMemberStatus
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Group {
                if let url = status.cert?.imageUrl {
                    AsyncImage(url: URL(string: url)) { img in
                        img.resizable().scaledToFill()
                    } placeholder: {
                        Color(hex: status.avatarColor).opacity(0.3)
                    }
                } else {
                    Color(hex: status.avatarColor).opacity(0.25)
                }
            }
            .frame(width: 128, height: 128)
            .clipShape(RoundedRectangle(cornerRadius: 14))

            HStack(spacing: 5) {
                Avatar(name: String(status.nickname.prefix(1)), color: Color(hex: status.avatarColor), size: 20)
                Text(status.nickname).font(F.med(12)).foregroundColor(.oqText)
            }
            Text(status.cert?.note ?? "인증 완료!").font(F.reg(11)).foregroundColor(.oqSub).lineLimit(1)
        }
        .frame(width: 128)
    }
}

#Preview {
    CertThumb(status: CrewMemberStatus(
        id: "preview",
        nickname: "민지",
        profileImage: nil,
        avatarColor: "F4A7B9",
        cert: nil
    ))
    .padding()
}
