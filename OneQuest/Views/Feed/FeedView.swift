import SwiftUI

struct FeedView: View {
    @EnvironmentObject var crewVM:  CrewViewModel
    @EnvironmentObject var questVM: QuestViewModel
    let cols = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        NavigationStack {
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
                            if s.cert != nil {
                                NavigationLink(value: s) {
                                    FeedGridCell(status: s)
                                }
                                .buttonStyle(.plain)
                            } else {
                                FeedGridCell(status: s)
                            }
                        }
                    }
                }
                .padding(.horizontal, 16).padding(.top, 12).padding(.bottom, 100)
            }
            .background(Color.oqBg.ignoresSafeArea())
            .navigationTitle("오늘의 흔적 📌").navigationBarTitleDisplayMode(.large)
            .navigationDestination(for: CrewMemberStatus.self) { status in
                FeedDetailView(status: status)
            }
        }
    }
}

#Preview {
    FeedView()
}
