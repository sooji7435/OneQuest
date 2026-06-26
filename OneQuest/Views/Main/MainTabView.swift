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
    @State private var tab:            AppTab = .home
    @State private var showCert        = false
    @State private var showDone        = false
    @State private var showCreateCrew  = false

    // oqGreen: #5BBB6A  oqSub: #9A9A9A  oqCard: white  oqHair: #E4E2DC
    init() {
        let green = UIColor(red: 0.357, green: 0.733, blue: 0.416, alpha: 1)
        let sub   = UIColor(red: 0.604, green: 0.604, blue: 0.604, alpha: 1)
        let hair  = UIColor(red: 0.894, green: 0.886, blue: 0.863, alpha: 1)
        let font  = UIFont.systemFont(ofSize: 10, weight: .medium)

        let item = UITabBarItemAppearance()
        item.normal.iconColor   = sub
        item.normal.titleTextAttributes   = [.foregroundColor: sub,   .font: font]
        item.selected.iconColor = green
        item.selected.titleTextAttributes = [.foregroundColor: green, .font: font]

        let bar = UITabBarAppearance()
        bar.configureWithOpaqueBackground()
        bar.backgroundColor = .white
        bar.shadowColor     = hair
        bar.stackedLayoutAppearance      = item
        bar.inlineLayoutAppearance       = item
        bar.compactInlineLayoutAppearance = item

        UITabBar.appearance().standardAppearance   = bar
        UITabBar.appearance().scrollEdgeAppearance = bar
    }

    var myStatus: CrewMemberStatus? {
        crewVM.memberStatuses.first { $0.id == authVM.currentUser?.id }
    }

    var body: some View {
        TabView(selection: $tab) {
            HomeView(showCert: $showCert, tab: $tab, showCreateCrew: $showCreateCrew)
                .tabItem { Label(AppTab.home.label,    systemImage: AppTab.home.icon) }
                .tag(AppTab.home)

            CrewView(showCreateCrew: $showCreateCrew)
                .tabItem { Label(AppTab.crew.label,    systemImage: AppTab.crew.icon) }
                .tag(AppTab.crew)

            FeedView()
                .tabItem { Label(AppTab.feed.label,    systemImage: AppTab.feed.icon) }
                .tag(AppTab.feed)

            ProfileView()
                .tabItem { Label(AppTab.profile.label, systemImage: AppTab.profile.icon) }
                .tag(AppTab.profile)
        }
        .tint(.oqGreen)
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
