//
//  HomeView.swift
//  OneQuest
//
//  Created by 박윤수 on 5/27/26.
//

import SwiftUI

struct HomeView: View {
    @EnvironmentObject var questVM:       QuestViewModel
    @EnvironmentObject var crewVM:        CrewViewModel
    @EnvironmentObject var authVM:        AuthViewModel
    @EnvironmentObject var customQuestVM: CustomQuestViewModel
    @Binding var showCert: Bool
    @Binding var tab: AppTab
    @Binding var showCreateCrew: Bool

    init(showCert: Binding<Bool>, tab: Binding<AppTab> = .constant(.home), showCreateCrew: Binding<Bool> = .constant(false)) {
        _showCert       = showCert
        _tab            = tab
        _showCreateCrew = showCreateCrew
    }

    var myDone: Bool {
        crewVM.memberStatuses.first { $0.id == authVM.currentUser?.id }?.isDone == true
    }

    var isCreator: Bool {
        crewVM.crew?.createdBy == authVM.currentUser?.id
    }

    var body: some View {
        NavigationStack {
        ScrollView(showsIndicators: false) {
            VStack {
                // 헤더
                    HStack(alignment: .center) {
                        VStack(alignment: .leading) {
                            Text("하루 퀘스트로 친구랑 함께!").font(F.reg(12)).foregroundColor(.oqSub)
                            HStack {
                                Text("One")
                                    .font(F.logoBlack(30))
                                    .foregroundColor(.oqText)
                                Text("Quest")
                                    .font(F.logoBlack(30))
                                    .foregroundColor(.oqGreen)
                            }
                            /*
                            if let name = authVM.currentUser?.nickname {
                                Text("\(name)님, 반가워요 👋").font(F.reg(12)).foregroundColor(.oqSub)
                            }
                             */
                        }
                        Spacer()
                        Mascot(size: 50)
                            .padding(.horizontal)
                    }
                    .padding()
                    .background(Color.oqCard)

                
                VStack(spacing: 14) {
                    if let quest = questVM.todayQuest {
                        QuestCard(quest: quest, crewExists: crewVM.crew != nil, myDone: myDone, showCert: $showCert, onJoinCrew: {
                            tab = .crew
                            showCreateCrew = true
                        })
                    } else if questVM.isLoading {
                        ProgressView().padding(40)
                    } else {
                        Text("오늘의 퀘스트를 불러오는 중이에요").font(F.reg(14)).foregroundColor(.oqSub).padding(40)
                    }

                    StreakCard(myDone: myDone)

                    if let customQuest = customQuestVM.activeQuest {
                        CustomQuestCard(
                            quest:      customQuest,
                            isCreator:  isCreator,
                            onDeactivate: { Task { await customQuestVM.deactivateQuest() } }
                        )
                    }

                    if !crewVM.memberStatuses.isEmpty {
                        CrewStatusCard()
                        HomeFeedRow(showCert: $showCert, myDone: myDone)
                    }
                }
                .padding()
            }
        }
        .background(Color.oqBg.ignoresSafeArea())
        .navigationDestination(for: CrewMemberStatus.self) { status in
            FeedDetailView(status: status)
        }
        } // NavigationStack
        .onChange(of: crewVM.crew?.id) { _, crewId in
            guard let crewId else { return }
            Task { await customQuestVM.loadActiveQuest(crewId: crewId) }
        }
        .refreshable {
            await questVM.fetchTodayQuest()
            if let uid = authVM.currentUser?.id {
                await crewVM.loadMyCrew(userId: uid)
            }
            if let crewId = crewVM.crew?.id {
                await customQuestVM.loadActiveQuest(crewId: crewId)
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
