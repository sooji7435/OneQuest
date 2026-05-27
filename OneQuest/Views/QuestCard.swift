//
//  QuestCard.swift
//  OneQuest
//
//  Created by 박윤수 on 5/27/26.
//

import SwiftUI
import Combine

struct QuestCard: View {
    let quest: OQQuest
    let myDone: Bool
    @Binding var showCert: Bool
    @State private var timeRemaining = ""
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        Card {
            VStack(spacing: 0) {
                VStack(spacing: 12) {
                    HStack {
                        Text("오늘의 퀘스트").font(F.semi(14)).foregroundColor(.oqText)
                        Spacer()
                        HStack(spacing: 4) {
                            Image(systemName: "clock").font(.system(size: 11))
                            Text(timeRemaining).font(F.med(12))
                        }
                        .foregroundColor(Color(hex: "C49A00"))
                    }
                    HStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 14)
                                .fill(Color.white.opacity(0.65))
                                .frame(width: 76, height: 84)
                            Text(quest.emoji).font(.system(size: 44))
                        }
                        VStack(alignment: .leading, spacing: 6) {
                            Text(quest.title).font(F.bold(20)).foregroundColor(.oqText)
                            Text(quest.subtitle).font(F.reg(13)).foregroundColor(.oqSub)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                    }
                }
                .padding(16)
                .background(Color.oqYellow.roundedCorners(16, corners: [.topLeft, .topRight]))

                Button { if !myDone { showCert = true } } label: {
                    HStack(spacing: 8) {
                        Image(systemName: myDone ? "checkmark.circle.fill" : "camera.fill")
                            .font(.system(size: 15))
                        Text(myDone ? "오늘 인증 완료 🎉" : "퀘스트 인증하기").font(F.semi(15))
                    }
                    .foregroundColor(.white).frame(maxWidth: .infinity).padding(.vertical, 15)
                    .background(myDone ? Color.oqSub : Color.oqText)
                }
                .disabled(myDone)
                .roundedCorners(16, corners: [.bottomLeft, .bottomRight])
            }
        }
        .onReceive(timer) { _ in timeRemaining = remainingTime() }
        .onAppear { timeRemaining = remainingTime() }
    }

    private func remainingTime() -> String {
        let diff = quest.expiresAt.timeIntervalSinceNow
        guard diff > 0 else { return "마감" }
        return String(format: "%02d:%02d:%02d", Int(diff)/3600, (Int(diff)%3600)/60, Int(diff)%60)
    }
}

#Preview {
    QuestCard(
        quest: OQQuest(
            id: "preview",
            title: "물 한 잔 마시기",
            emoji: "🥛",
            subtitle: "하루를 시작하는 가장 쉬운 순간!",
            date: "2025-05-27",
            expiresAt: Calendar.current.date(bySettingHour: 23, minute: 59, second: 59, of: Date())!
        ),
        myDone: false,
        showCert: .constant(false)
    )
    .padding()
}
