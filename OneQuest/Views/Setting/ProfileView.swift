//
//  ProfileView.swift
//  OneQuest
//
//  Created by 박윤수 on 5/27/26.
//

import SwiftUI

struct ProfileView: View {
    @EnvironmentObject var authVM:  AuthViewModel
    @EnvironmentObject var crewVM:  CrewViewModel
    @EnvironmentObject var subVM:   SubscriptionManager
    @State private var showPaywall       = false
    @State private var showDeleteAlert   = false
    @State private var showEditProfile   = false

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    Card {
                        VStack(spacing: 16) {
                            ZStack(alignment: .bottomTrailing) {
                                if let url = authVM.currentUser?.profileImage {
                                    AsyncImage(url: URL(string: url)) { img in
                                        img.resizable().scaledToFill()
                                    } placeholder: {
                                        Avatar(name: authVM.currentUser?.nickname ?? "나", color: .oqGreen, size: 76)
                                    }
                                    .frame(width: 76, height: 76).clipShape(Circle())
                                } else {
                                    Avatar(name: authVM.currentUser?.nickname ?? "나", color: .oqGreen, size: 76)
                                }
                                Button { showEditProfile = true } label: {
                                    Image(systemName: "pencil")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundColor(.white)
                                        .padding(5)
                                        .background(Color.oqGreen)
                                        .clipShape(Circle())
                                }
                            }
                            Text(authVM.currentUser?.nickname ?? "").font(F.bold(20)).foregroundColor(.oqText)
                            Divider()
                            HStack(spacing: 0) {
                                ProfileStat(value: "\(crewVM.doneCount)개", label: "오늘 완료")
                                Divider().frame(height: 38)
                                ProfileStat(value: "\(crewVM.memberStatuses.count)명", label: "크루 멤버")
                            }
                        }
                        .padding(20)
                    }
                    Card {
                        VStack(spacing: 0) {
                            NavigationLink(destination: HistoryView()) {
                                SettingRow(icon: "calendar", label: "인증 히스토리 & 통계")
                            }
                            Divider().padding(.leading, 50)
                            Button {
                                if let url = URL(string: UIApplication.openSettingsURLString) {
                                    UIApplication.shared.open(url)
                                }
                            } label: {
                                SettingRow(icon: "bell", label: "알림 설정")
                            }
                            Divider().padding(.leading, 50)
                            Button {
                                if let url = URL(string: "https://github.com/bag-yunsu/onequest-privacy") {
                                    UIApplication.shared.open(url)
                                }
                            } label: {
                                SettingRow(icon: "lock.shield", label: "개인정보 처리방침")
                            }
                            Divider().padding(.leading, 50)
                            ShareLink(
                                item: URL(string: "https://apps.apple.com/app/id6778527878")!,
                                message: Text("OneQuest로 친구와 함께 하루 퀘스트를 달성해봐요! 🎯")
                            ) {
                                SettingRow(icon: "square.and.arrow.up", label: "앱 공유하기")
                            }
                            Divider().padding(.leading, 50)
                            Button { authVM.logout() } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: "rectangle.portrait.and.arrow.right")
                                        .font(.system(size: 16)).foregroundColor(.red).frame(width: 26)
                                    Text("로그아웃").font(F.reg(14)).foregroundColor(.red)
                                    Spacer()
                                }
                                .padding(.horizontal, 16).padding(.vertical, 15)
                            }
                            Divider().padding(.leading, 50)
                            Button { showDeleteAlert = true } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: "trash")
                                        .font(.system(size: 16)).foregroundColor(.red).frame(width: 26)
                                    Text("회원 탈퇴").font(F.reg(14)).foregroundColor(.red)
                                    Spacer()
                                }
                                .padding(.horizontal, 16).padding(.vertical, 15)
                            }
                        }
                    }
                    Spacer(minLength: 100)
                }
                .padding(.horizontal, 16).padding(.top, 12)
            }
            .background(Color.oqBg.ignoresSafeArea())
            .navigationTitle("내 정보").navigationBarTitleDisplayMode(.large)
        }
        .alert("회원 탈퇴", isPresented: $showDeleteAlert) {
            Button("탈퇴하기", role: .destructive) {
                Task { await authVM.deleteAccount() }
            }
            Button("취소", role: .cancel) {}
        } message: {
            Text("탈퇴 시 모든 퀘스트 기록과 크루 정보가 삭제되며 복구할 수 없어요.")
        }
        .sheet(isPresented: $showEditProfile) {
            EditProfileSheet().environmentObject(authVM)
        }
        .sheet(isPresented: $showPaywall) {
            PaywallView().environmentObject(subVM).environmentObject(authVM)
        }
    }
}

#Preview {
    ProfileView()
}
