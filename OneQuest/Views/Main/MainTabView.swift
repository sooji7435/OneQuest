//
//  MainTabView.swift
//  OneQuest
//
//  Created by 박윤수 on 5/27/26.
//

import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var authVM:  AuthViewModel
    @EnvironmentObject var questVM: QuestViewModel
    @EnvironmentObject var crewVM:  CrewViewModel
    @State private var tab: AppTab = .home
    @State private var showCert    = false
    @State private var showDone    = false

    var myStatus: CrewMemberStatus? {
        crewVM.memberStatuses.first { $0.id == authVM.currentUser?.id }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.oqBg.ignoresSafeArea()

            Group {
                switch tab {
                case .home:
                    HomeView(showCert: $showCert)
                case .crew:
                    CrewView()
                case .feed:
                    FeedView()
                case .profile:
                    ProfileView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            OQTabBar(selected: $tab)
        }
        .ignoresSafeArea(edges: .bottom)
        .sheet(isPresented: $showCert) {
            CertSheet(onDone: { showDone = true })
                .environmentObject(questVM)
                .environmentObject(crewVM)
                .environmentObject(authVM)
        }
        .overlay {
            if showDone {
                DoneOverlay(isShowing: $showDone)
                    .transition(.opacity.combined(with: .scale(scale: 0.85)))
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: showDone)
    }
}

#Preview {
    MainTabView()
}
