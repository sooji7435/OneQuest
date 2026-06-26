//
//  NoCrewView.swift
//  OneQuest
//
//  Created by 박윤수 on 5/27/26.
//

import SwiftUI

struct NoCrewView: View {
    @Binding var showJoin: Bool
    @Binding var showCreate: Bool
    @EnvironmentObject var crewVM: CrewViewModel
    @EnvironmentObject var authVM: AuthViewModel

    init(showJoin: Binding<Bool>, showCreate: Binding<Bool> = .constant(false)) {
        _showJoin   = showJoin
        _showCreate = showCreate
    }

    var body: some View {
        VStack(spacing: 16) {
            Cat(size: 100)
            Text("아직 크루가 없어요").font(F.bold(18)).foregroundColor(.oqText)
            Text("친구 초대 코드를 입력하거나\n새 크루를 만들어보세요!").font(F.reg(14)).foregroundColor(.oqSub).multilineTextAlignment(.center)
            Button { showJoin = true } label: {
                Text("초대 코드 입력").font(F.semi(15)).foregroundColor(.white)
                    .frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(Color.oqGreen).cornerRadius(14)
            }
            Button { showCreate = true } label: {
                Text("새 크루 만들기").font(F.semi(15)).foregroundColor(.oqGreen)
                    .frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(RoundedRectangle(cornerRadius: 14).stroke(Color.oqGreen, lineWidth: 1.5))
            }
        }
        .padding(24)
        .sheet(isPresented: $showCreate) {
            CreateCrewSheet(isPresented: $showCreate)
                .environmentObject(crewVM)
                .environmentObject(authVM)
        }
    }
}

#Preview {
    NoCrewView(showJoin: .constant(false))
        .environmentObject(CrewViewModel())
        .environmentObject(AuthViewModel())
}
