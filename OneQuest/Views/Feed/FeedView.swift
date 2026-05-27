//
//  FeedView.swift
//  OneQuest
//
//  Created by 박윤수 on 5/27/26.
//

import SwiftUI

struct FeedView: View {
    @EnvironmentObject var crewVM:  CrewViewModel
    @EnvironmentObject var questVM: QuestViewModel
    let cols = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    if let quest = questVM.todayQuest {
                        HStack(spacing: 6) {
                            Text(quest.emoji).font(.system(size: 15))
                            Text("오늘: \(quest.title)").font(F.med(13)).foregroundColor(.oqGreen)
                            Spacer()
                            Text("\(crewVM.doneCount)/\(crewVM.memberStatuses.count) 완료")
                                .font(F.reg(12)).foregroundColor(.oqSub)
                        }
                        .padding(.horizontal, 14).padding(.vertical, 11)
                        .background(Color.oqGreenLight).cornerRadius(12)
                    }
                    LazyVGrid(columns: cols, spacing: 12) {
                        ForEach(crewVM.memberStatuses) { s in
                            FeedGridCell(status: s)
                        }
                    }
                }
                .padding(.horizontal, 16).padding(.top, 12).padding(.bottom, 100)
            }
            .background(Color.oqBg.ignoresSafeArea())
            .navigationTitle("오늘의 흔적 📌").navigationBarTitleDisplayMode(.large)
        }
    }
}

#Preview {
    FeedView()
}
