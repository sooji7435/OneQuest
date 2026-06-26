//
//  JoinCrewView.swift
//  OneQuest
//
//  Created by 박윤수 on 5/27/26.
//

import SwiftUI

struct JoinCrewSheet: View {
    @EnvironmentObject var crewVM: CrewViewModel
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var subVM:  SubscriptionManager
    @Binding var isPresented: Bool
    @State private var code = ""
    @State private var joining = false
    @State private var showPaywall = false
    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text("초대 코드 6자리를 입력하세요").font(F.reg(14)).foregroundColor(.oqSub)
                TextField("ABC123", text: $code)
                    .font(F.bold(28)).multilineTextAlignment(.center).textCase(.uppercase)
                    .padding(16).background(Color(hex: "F0EFE9")).cornerRadius(12)
                    .onChange(of: code) { _, newVal in code = String(newVal.prefix(6)).uppercased() }
                if let err = crewVM.joinError {
                    Text(err).font(F.reg(12)).foregroundColor(.red)
                }
                Spacer()
                Button {
                    guard let uid = authVM.currentUser?.id else { return }
                    joining = true
                    Task {
                        await crewVM.joinCrew(inviteCode: code, userId: uid, isPremium: subVM.isPremium)
                        joining = false
                        if crewVM.crewIsFull {
                            showPaywall = true
                        } else if crewVM.joinError == nil {
                            isPresented = false
                        }
                    }
                } label: {
                    HStack {
                        if joining { ProgressView().tint(.white) }
                        Text("참여하기").font(F.semi(16)).foregroundColor(.white)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 15)
                    .background(code.count == 6 ? Color.oqGreen : Color.oqSub)
                    .cornerRadius(14)
                }
                .disabled(code.count < 6 || joining)
            }
            .padding(24).background(Color.oqBg.ignoresSafeArea())
            .navigationTitle("크루 참여").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { isPresented = false }.foregroundColor(.oqSub)
                }
            }
            .sheet(isPresented: $showPaywall) {
                PaywallView().environmentObject(subVM).environmentObject(authVM)
            }
        }
    }
}

#Preview {
    JoinCrewSheet(isPresented: .constant(true))
        .environmentObject(CrewViewModel())
        .environmentObject(AuthViewModel())
}
