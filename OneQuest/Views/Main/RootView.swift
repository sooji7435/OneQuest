//
//  RootView.swift
//  OneQuest
//
//  Created by 박윤수 on 5/27/26.
//

import SwiftUI

struct RootView: View {
    @EnvironmentObject var authVM:  AuthViewModel
    @EnvironmentObject var questVM: QuestViewModel
    @EnvironmentObject var crewVM:  CrewViewModel
    @EnvironmentObject var subVM:   SubscriptionManager
    @StateObject private var deepLink = DeepLinkHandler.shared

    var body: some View {
        Group {
            if authVM.isLoggedIn {
                MainTabView()
                    .onChange(of: deepLink.pendingInviteCode) { _, code in
                        guard let code, let uid = authVM.currentUser?.id else { return }
                        Task {
                            await crewVM.joinByDeepLink(code, userId: uid)
                            deepLink.pendingInviteCode = nil
                        }
                    }
            } else {
                LoginView()
            }
        }
        .task(id: authVM.currentUser?.id) {
            guard let uid = authVM.currentUser?.id else { return }

            // 중복 로딩 방지
            if questVM.todayQuest == nil {
                await questVM.fetchTodayQuest()
            }

            if crewVM.crew == nil {
                await crewVM.loadMyCrew(userId: uid)
            }

            await subVM.checkSubscriptionStatus(userId: uid)
            _ = await NotificationService.shared.requestPermission()

            await scheduleReminder(userId: uid)
        }
        .onChange(of: questVM.todayQuest?.id) { old, new in
            // 오전 6시에 퀘스트가 바뀌면 크루 인증 현황도 새로운 날 기준으로 다시 불러온다
            guard old != nil, new != nil, let uid = authVM.currentUser?.id else { return }
            Task {
                await crewVM.loadMyCrew(userId: uid)
                await scheduleReminder(userId: uid)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .didReceiveDeviceToken)) { notif in
            guard let token = notif.object as? String else { return }
            Task { await authVM.updateDeviceToken(token) }
        }
    }
}

private extension RootView {
    /// 오늘 인증했는지에 맞춰 다음 퀘스트 알림을 예약한다
    func scheduleReminder(userId: String) async {
        let doneToday = crewVM.memberStatuses.first { $0.id == userId }?.isDone ?? false
        await NotificationService.shared.scheduleQuestReminder(
            at: DateHelper.nextReminder(doneToday: doneToday)
        )
    }
}

#Preview {
    RootView()
}
