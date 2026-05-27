//
//  CrewView.swift
//  OneQuest
//
//  Created by 박윤수 on 5/27/26.
//

import SwiftUI

struct CrewView: View {
    @EnvironmentObject var crewVM:  CrewViewModel
    @EnvironmentObject var authVM:  AuthViewModel
    @State private var showInvite = false
    @State private var showJoin   = false

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    if crewVM.crew == nil && !crewVM.isLoading {
                        NoCrewView(showJoin: $showJoin)
                    } else {
                        // 크루 헤더
                        Card {
                            VStack(spacing: 14) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(crewVM.crew?.name ?? "").font(F.bold(18)).foregroundColor(.oqText)
                                        Text("멤버 \(crewVM.memberStatuses.count)명 · 오늘 \(crewVM.doneCount)명 완료")
                                            .font(F.reg(13)).foregroundColor(.oqSub)
                                    }
                                    Spacer()
                                    Mascot(size: 50)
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

                        // 친구 초대
                        Button { showInvite = true } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "person.badge.plus")
                                Text("친구 초대하기").font(F.semi(15))
                            }
                            .foregroundColor(.oqGreen).frame(maxWidth: .infinity).padding(.vertical, 14)
                            .background(RoundedRectangle(cornerRadius: 14).stroke(Color.oqGreen, lineWidth: 1.5))
                        }
                    }
                    Spacer(minLength: 100)
                }
                .padding(.horizontal, 16).padding(.top, 12)
            }
            .background(Color.oqBg.ignoresSafeArea())
            .navigationTitle("크루").navigationBarTitleDisplayMode(.large)
        }
        .sheet(isPresented: $showInvite) {
            InviteSheet(crew: crewVM.crew)
        }
        .sheet(isPresented: $showJoin) {
            JoinCrewSheet(isPresented: $showJoin).environmentObject(crewVM).environmentObject(authVM)
        }
    }
}

#Preview {
    CrewView()
}
