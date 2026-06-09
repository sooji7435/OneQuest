//
//  CustomQuestCard.swift
//  OneQuest
//
//  Created by 박윤수 on 5/27/26.
//

import SwiftUI

struct CustomQuestCard: View {
    let quest: OQCustomQuest
    let isCreator: Bool
    let onDeactivate: () -> Void

    var body: some View {
        Card {
            VStack(spacing: 0) {
                // 퀘스트 내용
                VStack(spacing: 12) {
                    HStack {
                        Label("크루 퀘스트", systemImage: "flag.fill")
                            .font(F.semi(13)).foregroundColor(.oqGreen)
                        Spacer()
                        if isCreator {
                            Button(action: onDeactivate) {
                                Text("종료").font(F.reg(12)).foregroundColor(.oqSub)
                                    .padding(.horizontal, 10).padding(.vertical, 4)
                                    .background(Capsule().fill(Color(hex: "F0EFEA")))
                            }
                        }
                    }
                    HStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 14)
                                .fill(Color.oqGreenLight)
                                .frame(width: 76, height: 84)
                            Text(quest.emoji).font(.system(size: 44))
                        }
                        VStack(alignment: .leading, spacing: 6) {
                            Text(quest.title).font(F.bold(18)).foregroundColor(.oqText)
                            if let sub = quest.subtitle {
                                Text(sub).font(F.reg(13)).foregroundColor(.oqSub)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        Spacer(minLength: 0)
                    }
                }
                .padding(16)
                .background(Color.oqGreenLight.roundedCorners(16, corners: [.topLeft, .topRight]))

                // 안내 문구
                HStack {
                    Image(systemName: "checkmark.circle")
                        .font(.system(size: 14)).foregroundColor(.oqSub)
                    Text("퀘스트 인증 후 크루원들과 완료 여부를 공유해요")
                        .font(F.reg(12)).foregroundColor(.oqSub)
                }
                .padding(.vertical, 12).padding(.horizontal, 16)
            }
        }
    }
}

#Preview {
    CustomQuestCard(
        quest: OQCustomQuest(
            id: "1", crewId: "c1", createdBy: "u1",
            title: "오늘 계단 이용하기",
            emoji: "🏃",
            subtitle: "엘리베이터 대신 계단으로!",
            active: true,
            createdAt: Date()
        ),
        isCreator: true,
        onDeactivate: {}
    )
    .padding()
}
