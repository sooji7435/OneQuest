//
//  HomeView.swift
//  OneQuest
//
//  Created by 박윤수 on 5/27/26.
//

import SwiftUI

struct HomeView: View {
    @EnvironmentObject var questVM: QuestViewModel
    @EnvironmentObject var crewVM:  CrewViewModel
    @EnvironmentObject var authVM:  AuthViewModel
    @Binding var showCert: Bool

    var myDone: Bool {
        crewVM.memberStatuses.first { $0.id == authVM.currentUser?.id }?.isDone == true
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                // 헤더
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("하루 퀘스트로 친구랑 함께!").font(F.reg(12)).foregroundColor(.oqSub)
                        Text("OneQuest").font(F.logo(28)).foregroundColor(.oqText)
                        if let name = authVM.currentUser?.nickname {
                            Text("\(name)님, 반가워요 👋").font(F.reg(12)).foregroundColor(.oqSub)
                        }
                    }
                    Spacer()
                    Mascot(size: 80)
                }
                .padding(.horizontal, 20).padding(.top, 56).padding(.bottom, 16)
                .background(Color.oqCard)

                Divider()

                VStack(spacing: 14) {
                    if let quest = questVM.todayQuest {
                        QuestCard(quest: quest, myDone: myDone, showCert: $showCert)
                    } else if questVM.isLoading {
                        ProgressView().padding(40)
                    } else {
                        Text("오늘의 퀘스트를 불러오는 중이에요").font(F.reg(14)).foregroundColor(.oqSub).padding(40)
                    }

                    if !crewVM.memberStatuses.isEmpty {
                        CrewStatusCard()
                        HomeFeedRow(showCert: $showCert, myDone: myDone)
                    }
                }
                .padding(.horizontal, 16).padding(.top, 16).padding(.bottom, 100)
            }
        }
        .background(Color.oqBg.ignoresSafeArea())
        .refreshable {
            await questVM.fetchTodayQuest()
            if let uid = authVM.currentUser?.id {
                await crewVM.loadMyCrew(userId: uid)
            }
        }
    }
}

#Preview {
    HomeView(showCert: .constant(false))
        .environmentObject(QuestViewModel())
        .environmentObject(CrewViewModel())
        .environmentObject(AuthViewModel())
}
