//
//  StreakCard.swift
//  OneQuest
//
//  Created by 박윤수 on 5/27/26.
//

import SwiftUI

struct StreakCard: View {
    @EnvironmentObject var authVM:  AuthViewModel
    @EnvironmentObject var subVM:   SubscriptionManager
    @StateObject private var streakVM = StreakViewModel()

    let myDone: Bool

    var body: some View {
        Card {
            HStack(spacing: 0) {
                streakSection
                if subVM.isPremium {
                    Divider().frame(height: 44).padding(.horizontal, 8)
                    shieldSection
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 14)
        }
        .task {
            guard let uid = authVM.currentUser?.id else { return }
            await streakVM.load(userId: uid)
        }
        .onChange(of: subVM.isPremium) { _, premium in
            if premium, let uid = authVM.currentUser?.id {
                Task { await streakVM.load(userId: uid) }
            }
        }
    }

    // MARK: - 스트릭 섹션

    private var streakSection: some View {
        HStack(spacing: 10) {
            Text("🔥").font(.system(size: 28))
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(streakVM.currentStreak)").font(F.bold(24)).foregroundColor(.oqText)
                    Text("일 연속").font(F.reg(13)).foregroundColor(.oqSub)
                }
                Text(statusLabel).font(F.reg(11)).foregroundColor(statusColor)
            }
            Spacer()
        }
    }

    // MARK: - 보호권 섹션 (프리미엄)

    private var shieldSection: some View {
        VStack(alignment: .trailing, spacing: 4) {
            HStack(spacing: 6) {
                Text("🛡️").font(.system(size: 16))
                Text("보호권 \(streakVM.shieldCount)개").font(F.semi(13)).foregroundColor(.oqText)
            }
            if streakVM.streakAtRisk {
                Button {
                    Task {
                        guard let uid = authVM.currentUser?.id else { return }
                        await streakVM.useShield(userId: uid)
                    }
                } label: {
                    Text("지금 사용하기")
                        .font(F.semi(11)).foregroundColor(.white)
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(Color.oqGreen).cornerRadius(8)
                }
            } else {
                Text(streakVM.shieldCount > 0 ? "스트릭 보호 준비 완료" : "보호권 없음")
                    .font(F.reg(11))
                    .foregroundColor(streakVM.shieldCount > 0 ? .oqGreen : .oqSub)
            }
        }
    }

    // MARK: - 상태 레이블

    private var statusLabel: String {
        if myDone            { return "오늘 인증 완료! 스트릭 유지 중" }
        if streakVM.currentStreak > 0 { return "오늘 인증하면 스트릭 이어져요" }
        return "오늘부터 다시 시작해봐요"
    }

    private var statusColor: Color {
        if myDone { return .oqGreen }
        if streakVM.currentStreak > 0 { return Color(hex: "F5A623") }
        return .oqSub
    }
}

#Preview {
    StreakCard(myDone: false)
        .environmentObject(AuthViewModel())
        .environmentObject(SubscriptionManager())
        .padding()
}
