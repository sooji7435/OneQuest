//
//  CrewView.swift
//  OneQuest
//
//  Created by 박윤수 on 5/27/26.
//

import SwiftUI

struct CrewView: View {
    @EnvironmentObject var crewVM:        CrewViewModel
    @EnvironmentObject var authVM:        AuthViewModel
    @EnvironmentObject var subVM:         SubscriptionManager
    @EnvironmentObject var customQuestVM: CustomQuestViewModel

    @Binding var showCreateCrew: Bool

    init(showCreateCrew: Binding<Bool> = .constant(false)) {
        _showCreateCrew = showCreateCrew
    }

    @State private var showCreate        = false
    @State private var showInvite        = false
    @State private var showJoin          = false
    @State private var showLeaveAlert    = false
    @State private var showPaywall       = false
    @State private var showCustomQuest   = false
    @State private var showRenameAlert   = false
    @State private var newCrewName       = ""

    private var inviteLocked: Bool {
        crewVM.memberStatuses.count >= SubscriptionManager.freeCrewLimit && !subVM.isPremium
    }
    
    private var isCreator: Bool {
        crewVM.crew?.createdBy == authVM.currentUser?.id
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    if let errorMsg = crewVM.loadError {
                        NetworkErrorView(message: errorMsg) {
                            Task { await crewVM.loadMyCrew(userId: authVM.currentUser?.id ?? "") }
                        }
                    } else if crewVM.crew == nil && !crewVM.isLoading {
                        NoCrewView(showJoin: $showJoin, showCreate: $showCreate)
                    } else {
                        // 크루 헤더
                        Card {
                            VStack(spacing: 14) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        HStack(spacing: 6) {
                                            Text(crewVM.crew?.name ?? "").font(F.bold(18)).foregroundColor(.oqText)
                                            if isCreator {
                                                Button {
                                                    newCrewName = crewVM.crew?.name ?? ""
                                                    showRenameAlert = true
                                                } label: {
                                                    Image(systemName: "pencil")
                                                        .font(.system(size: 13))
                                                        .foregroundColor(.oqSub)
                                                }
                                            }
                                        }
                                        Text("멤버 \(crewVM.memberStatuses.count)명 · 오늘 \(crewVM.doneCount)명 완료")
                                            .font(F.reg(13)).foregroundColor(.oqSub)
                                    }
                                    Spacer()
                                    Rabbit(size: 50)
                                    
                                    
                                }
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack {
                                        Text("오늘 달성률").font(F.reg(12)).foregroundColor(.oqSub)
                                        Spacer()
                                        Text("\(crewVM.doneCount)/\(crewVM.memberStatuses.count)").font(F.semi(12)).foregroundColor(.oqGreen)
                                    }
                                    GeometryReader { g in
                                        ZStack(alignment: .leading) {
                                            Capsule().fill(Color.oqHair).frame(height: 8)
                                            Capsule().fill(Color.oqGreen)
                                                .frame(width: g.size.width * crewVM.doneRatio, height: 8)
                                                .animation(.spring(), value: crewVM.doneRatio)
                                        }
                                    }
                                    .frame(height: 8)
                                }
                            }
                            .padding(16)
                        }

                        // 멤버 리스트
                        Card {
                            VStack(spacing: 0) {
                                ForEach(Array(crewVM.memberStatuses.enumerated()), id: \.element.id) { i, s in
                                    HStack(spacing: 12) {
                                        Avatar(name: String(s.nickname.prefix(1)), color: Color(hex: s.avatarColor), size: 44)
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(s.nickname).font(F.semi(14)).foregroundColor(.oqText)
                                            Text(s.cert?.note ?? "아직 미완료").font(F.reg(12))
                                                .foregroundColor(s.cert?.note != nil ? .oqSub : Color(hex: "C8C6C0"))
                                        }
                                        Spacer()
                                        Text(s.isDone ? "완료" : "미완").font(F.med(11))
                                            .foregroundColor(s.isDone ? .oqGreen : .oqSub)
                                            .padding(.horizontal, 10).padding(.vertical, 4)
                                            .background(Capsule().fill(s.isDone ? Color.oqGreenLight : Color(hex: "F0EFEA")))
                                    }
                                    .padding(.horizontal, 16).padding(.vertical, 13)
                                    if i < crewVM.memberStatuses.count - 1 { Divider().padding(.leading, 72) }
                                }
                            }
                        }

                        // 자체 퀘스트 (크루장 + 프리미엄)
                        if isCreator {
                            Button { subVM.isPremium ? (showCustomQuest = true) : (showPaywall = true) } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: subVM.isPremium ? "flag.fill" : "lock.fill")
                                    Text(subVM.isPremium ? "크루 퀘스트 만들기" : "크루 퀘스트 만들기 (프리미엄)").font(F.semi(15))
                                }
                                .foregroundColor(subVM.isPremium ? .oqGreen : .oqSub)
                                .frame(maxWidth: .infinity).padding(.vertical, 14)
                                .background(RoundedRectangle(cornerRadius: 14).stroke(subVM.isPremium ? Color.oqGreen : Color.oqSub, lineWidth: 1.5))
                            }
                        }

                        // 친구 초대
                        Button { inviteLocked ? (showPaywall = true) : (showInvite = true) } label: {
                            HStack(spacing: 6) {
                                Image(systemName: inviteLocked ? "lock.fill" : "person.badge.plus")
                                Text(inviteLocked ? "친구 초대하기 (프리미엄)" : "친구 초대하기").font(F.semi(15))
                            }
                            .foregroundColor(inviteLocked ? .oqSub : .oqGreen)
                            .frame(maxWidth: .infinity).padding(.vertical, 14)
                            .background(RoundedRectangle(cornerRadius: 14).stroke(inviteLocked ? Color.oqSub : Color.oqGreen, lineWidth: 1.5))
                        }
                        // 크루 탈퇴
                        Button { showLeaveAlert = true } label: {
                            HStack(spacing: 6) {
                                Image(systemName: isCreator ? "trash" : "rectangle.portrait.and.arrow.right")
                                Text(isCreator ? "크루 해체하기" : "크루 탈퇴하기").font(F.semi(15))
                            }
                            .foregroundColor(.red).frame(maxWidth: .infinity).padding(.vertical, 14)
                            .background(RoundedRectangle(cornerRadius: 14).stroke(Color.red, lineWidth: 1.5))
                        }
                    }
                    Spacer(minLength: 100)
                }
                .padding(.horizontal, 16).padding(.top, 12)
            }
            .background(Color.oqBg.ignoresSafeArea())
            .navigationTitle("크루").navigationBarTitleDisplayMode(.large)
        }
        .onChange(of: showCreateCrew) { _, new in
            if new && crewVM.crew == nil {
                showCreate = true
                showCreateCrew = false
            }
        }
        .sheet(isPresented: $showInvite) {
            InviteSheet(crew: crewVM.crew)
        }
        .sheet(isPresented: $showPaywall) {
            PaywallView().environmentObject(subVM).environmentObject(authVM)
        }
        .sheet(isPresented: $showCustomQuest) {
            CustomQuestSheet()
                .environmentObject(customQuestVM)
                .environmentObject(crewVM)
                .environmentObject(authVM)
        }
        .sheet(isPresented: $showJoin) {
            JoinCrewSheet(isPresented: $showJoin).environmentObject(crewVM).environmentObject(authVM).environmentObject(subVM)
        }
        .alert("크루 이름 변경", isPresented: $showRenameAlert) {
            TextField("크루 이름", text: $newCrewName)
            Button("변경") {
                let trimmed = newCrewName.trimmingCharacters(in: .whitespaces)
                guard !trimmed.isEmpty else { return }
                Task { try? await crewVM.updateCrewName(trimmed) }
            }
            Button("취소", role: .cancel) { }
        } message: {
            Text("새 크루 이름을 입력해주세요.")
        }
        .alert(isCreator ? "크루 해체" : "크루 탈퇴", isPresented: $showLeaveAlert) {
            Button(isCreator ? "해체하기" : "탈퇴하기", role: .destructive) {
                Task {
                    if isCreator {
                        await crewVM.disbandCrew(userId: authVM.currentUser?.id ?? "")
                    } else {
                        await crewVM.leaveCrew(userId: authVM.currentUser?.id ?? "")
                    }
                }
            }
            Button("취소", role: .cancel) { }
        } message: {
            Text(isCreator
                ? "크루를 해체하면 모든 멤버가 크루에서 나가게 돼요.\n해체 후에는 되돌릴 수 없어요."
                : "크루에서 탈퇴하시겠어요?\n탈퇴 후에는 크루 기록을 볼 수 없어요.")
        }
    }
}

#Preview {
    CrewView()
}
