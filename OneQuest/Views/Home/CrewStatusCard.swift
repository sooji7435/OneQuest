//
//  CrewStatusCard.swift
//  OneQuest
//
//  Created by 박윤수 on 5/27/26.
//

import SwiftUI

struct CrewStatusCard: View {
    @EnvironmentObject var crewVM: CrewViewModel
    var body: some View {
        Card {
            VStack(spacing: 0) {
                HStack {
                    Text(crewVM.crew?.name ?? "우리의 크루").font(F.semi(15)).foregroundColor(.oqText)
                    Spacer()
                    Text("다 같이 즐겁게 완료해봐요!").font(F.reg(12)).foregroundColor(.oqSub)
                }
                .padding(.horizontal, 14).padding(.vertical, 12)
                .background(Color.oqMint.roundedCorners(16, corners: [.topLeft, .topRight]))

                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Rectangle().fill(Color.oqHair)
                        Rectangle().fill(Color.oqGreen)
                            .frame(width: g.size.width * crewVM.doneRatio)
                            .animation(.spring(), value: crewVM.doneRatio)
                    }
                }
                .frame(height: 3)

                VStack(spacing: 0) {
                    ForEach(Array(crewVM.memberStatuses.enumerated()), id: \.element.id) { i, s in
                        HStack(spacing: 10) {
                            Avatar(name: String(s.nickname.prefix(1)), color: Color(hex: s.avatarColor), size: 40)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(s.nickname).font(F.med(14)).foregroundColor(.oqText)
                                Text(s.cert?.note ?? "아직 미완료").font(F.reg(12))
                                    .foregroundColor(s.cert?.note != nil ? .oqSub : Color(hex: "C8C6C0"))
                            }
                            Spacer()
                            if let url = s.cert?.imageUrl {
                                AsyncImage(url: URL(string: url)) { img in
                                    img.resizable().scaledToFill()
                                } placeholder: { Color.oqGreenLight }
                                .frame(width: 38, height: 38)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                            }
                            Text(s.isDone ? "완료" : "미완").font(F.med(11))
                                .foregroundColor(s.isDone ? .oqGreen : .oqSub)
                                .padding(.horizontal, 9).padding(.vertical, 3)
                                .background(Capsule().fill(s.isDone ? Color.oqGreenLight : Color(hex: "F0EFEA")))
                        }
                        .padding(.horizontal, 14).padding(.vertical, 11)
                        if i < crewVM.memberStatuses.count - 1 { Divider().padding(.leading, 64) }
                    }
                }
                .background(Color.oqCard.roundedCorners(16, corners: [.bottomLeft, .bottomRight]))
            }
        }
    }
}

#Preview {
    let crewVM = CrewViewModel()

    crewVM.crew = OQCrew(
        id: "crew_1",
        name: "달리기 크루",
        inviteCode: "ABC123",
        createdBy: "user_1",
        createdAt: Date()
    )

    let cert = OQCertification(
        id: "cert_1",
        crewId: "crew_1",
        userId: "user_1",
        questId: "quest_1",
        imageUrl: nil,
        note: "오늘 길에서 빨간 차 봤어요!",
        certifiedAt: Date(),
        date: "2026-05-27"
    )

    crewVM.memberStatuses = [
        CrewMemberStatus(id: "user_1", nickname: "박윤수", profileImage: nil, avatarColor: "#4CAF50", cert: cert),
        CrewMemberStatus(id: "user_2", nickname: "김민지", profileImage: nil, avatarColor: "#FF6B6B", cert: nil),
        CrewMemberStatus(id: "user_3", nickname: "이준호", profileImage: nil, avatarColor: "#FFE66D", cert: nil),
    ]

    return CrewStatusCard()
        .padding()
        .background(Color.oqBg)
        .environmentObject(crewVM)
}
