//
//  FeedGridCell.swift
//  OneQuest
//
//  Created by 박윤수 on 5/27/26.
//

import SwiftUI

struct FeedGridCell: View {
    let status: CrewMemberStatus
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack {
                if let url = status.cert?.imageUrl {
                    AsyncImage(url: URL(string: url)) { phase in
                        switch phase {
                        case .success(let img):
                            img.resizable()
                                .scaledToFill()
                                .frame(minWidth: 0, maxWidth: .infinity)
                                .aspectRatio(1, contentMode: .fit)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        default:
                            Color(hex: status.avatarColor).opacity(0.25)
                                .aspectRatio(1, contentMode: .fit)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                    }
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14).fill(Color(hex: "EDECEA")).aspectRatio(1, contentMode: .fit)
                        VStack(spacing: 6) {
                            Avatar(name: String(status.nickname.prefix(1)), color: Color(hex: status.avatarColor), size: 32)
                            Text("아직 미완료").font(F.reg(11)).foregroundColor(Color(hex: "C0BFBA"))
                        }
                    }
                }
            }
            HStack(spacing: 4) {
                Avatar(name: String(status.nickname.prefix(1)), color: Color(hex: status.avatarColor), size: 20)
                Text(status.nickname).font(F.med(12)).foregroundColor(.oqText)
            }
            Text(status.cert?.note ?? "오늘 퀘스트 대기 중").font(F.reg(11)).foregroundColor(.oqSub).lineLimit(1)
        }
    }
}

#Preview {
    FeedGridCell(
        status: CrewMemberStatus(
                id: "preview",
                nickname: "민지",
                profileImage: nil,
                avatarColor: "F4A7B9",
                cert: nil
            )
    )
}
