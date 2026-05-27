import SwiftUI
import Combine

// MARK: - Root

struct RootView: View {
    @EnvironmentObject var authVM:  AuthViewModel
    @EnvironmentObject var questVM: QuestViewModel
    @EnvironmentObject var crewVM:  CrewViewModel
    @StateObject private var deepLink = DeepLinkHandler.shared

    var body: some View {
        Group {
            if authVM.isLoggedIn {
                MainTabView()
                    .onChange(of: deepLink.pendingInviteCode) { _, code in
                        guard let code, let uid = authVM.currentUser?.id else { return }
                        Task {
                            await crewVM.joinByDeepLink(code, userId: uid)
                            deepLink.pendingInviteCode = nil
                        }
                    }
            } else {
                LoginView()
            }
        }
        .task(id: authVM.currentUser?.id) {
            guard let uid = authVM.currentUser?.id else { return }

            // 중복 로딩 방지
            if questVM.todayQuest == nil {
                await questVM.fetchTodayQuest()
            }

            if crewVM.crew == nil {
                await crewVM.loadMyCrew(userId: uid)
            }

            await NotificationService.shared.requestPermission()

            if let quest = questVM.todayQuest {
                await NotificationService.shared.scheduleQuestReminder(
                    expiresAt: quest.expiresAt
                )
            }
        }
        // APNs 토큰 수신 처리
        .onReceive(NotificationCenter.default.publisher(for: .didReceiveDeviceToken)) { notif in
            guard let token = notif.object as? String else { return }
            Task { await authVM.updateDeviceToken(token) }
        }
    }
}

// MARK: - Main Tab View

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

// MARK: - Tab Bar

enum AppTab: CaseIterable {
    case home, crew, feed, profile
    var icon: String {
        switch self {
        case .home:    return "house.fill"
        case .crew:    return "person.3.fill"
        case .feed:    return "rectangle.stack.fill"
        case .profile: return "person.fill"
        }
    }
    var label: String {
        switch self {
        case .home:    return "홈"
        case .crew:    return "크루"
        case .feed:    return "피드"
        case .profile: return "내 정보"
        }
    }
}

struct OQTabBar: View {
    @Binding var selected: AppTab
    var body: some View {
        VStack(spacing: 0) {
            Color.oqHair.frame(height: 0.5)
            HStack(spacing: 0) {
                ForEach(AppTab.allCases, id: \.self) { tab in
                    Button { selected = tab } label: {
                        VStack(spacing: 4) {
                            Image(systemName: tab.icon).font(.system(size: 22))
                            Text(tab.label).font(F.med(10))
                        }
                        .foregroundColor(selected == tab ? .oqGreen : .oqSub)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 10).padding(.bottom, 4)
                    }
                }
            }
            .background(Color.oqCard)
            Color.oqCard.frame(height: 28)
        }
    }
}

struct DoneOverlay: View {
    @Binding var isShowing: Bool
    @State private var sc: CGFloat = 0.7
    @State private var op: Double  = 0
    var body: some View {
        ZStack {
            Color.black.opacity(0.4).ignoresSafeArea()
            VStack(spacing: 16) {
                Text("🎉").font(.system(size: 68))
                Text("퀘스트 완료!").font(F.bold(26)).foregroundColor(.white)
                Text("오늘도 잘 했어요 👏").font(F.reg(15)).foregroundColor(.white.opacity(0.8))
            }
            .scaleEffect(sc).opacity(op)
            .onAppear {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.65)) { sc = 1; op = 1 }
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) { isShowing = false }
            }
        }
    }
}

// MARK: - Home

struct HomeView: View {
    @EnvironmentObject var questVM: QuestViewModel
    @EnvironmentObject var crewVM:  CrewViewModel
    @EnvironmentObject var authVM:  AuthViewModel
    @Binding var showCert: Bool

    var myDone: Bool {
        crewVM.memberStatuses.first { $0.id == authVM.currentUser?.id }?.isDone == true
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                // 헤더
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("하루 퀘스트로 친구랑 함께!").font(F.reg(12)).foregroundColor(.oqSub)
                        Text("OneQuest").font(F.logo(28)).foregroundColor(.oqText)
                        if let name = authVM.currentUser?.nickname {
                            Text("\(name)님, 반가워요 👋").font(F.reg(12)).foregroundColor(.oqSub)
                        }
                    }
                    Spacer()
                    Mascot(size: 80)
                }
                .padding(.horizontal, 20).padding(.top, 56).padding(.bottom, 16)
                .background(Color.oqCard)

                Divider()

                VStack(spacing: 14) {
                    if let quest = questVM.todayQuest {
                        QuestCard(quest: quest, myDone: myDone, showCert: $showCert)
                    } else if questVM.isLoading {
                        ProgressView().padding(40)
                    } else {
                        Text("오늘의 퀘스트를 불러오는 중이에요").font(F.reg(14)).foregroundColor(.oqSub).padding(40)
                    }

                    if !crewVM.memberStatuses.isEmpty {
                        CrewStatusCard()
                        HomeFeedRow(showCert: $showCert, myDone: myDone)
                    }
                }
                .padding(.horizontal, 16).padding(.top, 16).padding(.bottom, 100)
            }
        }
        .background(Color.oqBg.ignoresSafeArea())
        .refreshable {
            await questVM.fetchTodayQuest()
            if let uid = authVM.currentUser?.id {
                await crewVM.loadMyCrew(userId: uid)
            }
        }
    }
}

// MARK: - Quest Card

struct QuestCard: View {
    let quest: OQQuest
    let myDone: Bool
    @Binding var showCert: Bool
    @State private var timeRemaining = ""
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        Card {
            VStack(spacing: 0) {
                VStack(spacing: 12) {
                    HStack {
                        Text("오늘의 퀘스트").font(F.semi(14)).foregroundColor(.oqText)
                        Spacer()
                        HStack(spacing: 4) {
                            Image(systemName: "clock").font(.system(size: 11))
                            Text(timeRemaining).font(F.med(12))
                        }
                        .foregroundColor(Color(hex: "C49A00"))
                    }
                    HStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 14)
                                .fill(Color.white.opacity(0.65))
                                .frame(width: 76, height: 84)
                            Text(quest.emoji).font(.system(size: 44))
                        }
                        VStack(alignment: .leading, spacing: 6) {
                            Text(quest.title).font(F.bold(20)).foregroundColor(.oqText)
                            Text(quest.subtitle).font(F.reg(13)).foregroundColor(.oqSub)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                    }
                }
                .padding(16)
                .background(Color.oqYellow.roundedCorners(16, corners: [.topLeft, .topRight]))

                Button { if !myDone { showCert = true } } label: {
                    HStack(spacing: 8) {
                        Image(systemName: myDone ? "checkmark.circle.fill" : "camera.fill")
                            .font(.system(size: 15))
                        Text(myDone ? "오늘 인증 완료 🎉" : "퀘스트 인증하기").font(F.semi(15))
                    }
                    .foregroundColor(.white).frame(maxWidth: .infinity).padding(.vertical, 15)
                    .background(myDone ? Color.oqSub : Color.oqText)
                }
                .disabled(myDone)
                .roundedCorners(16, corners: [.bottomLeft, .bottomRight])
            }
        }
        .onReceive(timer) { _ in timeRemaining = remainingTime() }
        .onAppear { timeRemaining = remainingTime() }
    }

    private func remainingTime() -> String {
        let diff = quest.expiresAt.timeIntervalSinceNow
        guard diff > 0 else { return "마감" }
        return String(format: "%02d:%02d:%02d", Int(diff)/3600, (Int(diff)%3600)/60, Int(diff)%60)
    }
}

// MARK: - Crew Status Card (홈용)

struct CrewStatusCard: View {
    @EnvironmentObject var crewVM: CrewViewModel
    var body: some View {
        Card {
            VStack(spacing: 0) {
                HStack {
                    Text(crewVM.crew?.name ?? "우리의 크루").font(F.semi(15)).foregroundColor(.oqText)
                    Spacer()
                    Text("다 같이 즐겁게 완료해봐요!").font(F.reg(12)).foregroundColor(.oqSub)
                }
                .padding(.horizontal, 14).padding(.vertical, 12)
                .background(Color.oqMint.roundedCorners(16, corners: [.topLeft, .topRight]))

                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Rectangle().fill(Color.oqHair)
                        Rectangle().fill(Color.oqGreen)
                            .frame(width: g.size.width * crewVM.doneRatio)
                            .animation(.spring(), value: crewVM.doneRatio)
                    }
                }
                .frame(height: 3)

                VStack(spacing: 0) {
                    ForEach(Array(crewVM.memberStatuses.enumerated()), id: \.element.id) { i, s in
                        HStack(spacing: 10) {
                            Avatar(name: String(s.nickname.prefix(1)), color: Color(hex: s.avatarColor), size: 40)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(s.nickname).font(F.med(14)).foregroundColor(.oqText)
                                Text(s.cert?.note ?? "아직 미완료").font(F.reg(12))
                                    .foregroundColor(s.cert?.note != nil ? .oqSub : Color(hex: "C8C6C0"))
                            }
                            Spacer()
                            if let url = s.cert?.imageUrl {
                                AsyncImage(url: URL(string: url)) { img in
                                    img.resizable().scaledToFill()
                                } placeholder: { Color.oqGreenLight }
                                .frame(width: 38, height: 38)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                            }
                            Text(s.isDone ? "완료" : "미완").font(F.med(11))
                                .foregroundColor(s.isDone ? .oqGreen : .oqSub)
                                .padding(.horizontal, 9).padding(.vertical, 3)
                                .background(Capsule().fill(s.isDone ? Color.oqGreenLight : Color(hex: "F0EFEA")))
                        }
                        .padding(.horizontal, 14).padding(.vertical, 11)
                        if i < crewVM.memberStatuses.count - 1 { Divider().padding(.leading, 64) }
                    }
                }
                .background(Color.oqCard.roundedCorners(16, corners: [.bottomLeft, .bottomRight]))
            }
        }
    }
}

// MARK: - Home Feed Row

struct HomeFeedRow: View {
    @EnvironmentObject var crewVM: CrewViewModel
    @Binding var showCert: Bool
    let myDone: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("오늘의 흔적").font(F.semi(16)).foregroundColor(.oqText)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(crewVM.memberStatuses.filter(\.isDone)) { s in
                        CertThumb(status: s)
                    }
                    if !myDone {
                        Button { showCert = true } label: {
                            VStack {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 14).fill(Color.oqGreenLight)
                                        .frame(width: 128, height: 128)
                                    VStack(spacing: 6) {
                                        Image(systemName: "plus.circle").font(.system(size: 28)).foregroundColor(.oqGreen)
                                        Text("나도 인증").font(F.med(12)).foregroundColor(.oqGreen)
                                    }
                                }
                                Spacer().frame(height: 22)
                            }
                        }
                    }
                }
            }
        }
    }
}

struct CertThumb: View {
    let status: CrewMemberStatus
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Group {
                if let url = status.cert?.imageUrl {
                    AsyncImage(url: URL(string: url)) { img in
                        img.resizable().scaledToFill()
                    } placeholder: {
                        Color(hex: status.avatarColor).opacity(0.3)
                    }
                } else {
                    Color(hex: status.avatarColor).opacity(0.25)
                }
            }
            .frame(width: 128, height: 128)
            .clipShape(RoundedRectangle(cornerRadius: 14))

            HStack(spacing: 5) {
                Avatar(name: String(status.nickname.prefix(1)), color: Color(hex: status.avatarColor), size: 20)
                Text(status.nickname).font(F.med(12)).foregroundColor(.oqText)
            }
            Text(status.cert?.note ?? "인증 완료!").font(F.reg(11)).foregroundColor(.oqSub).lineLimit(1)
        }
        .frame(width: 128)
    }
}

// MARK: - Crew View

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

struct NoCrewView: View {
    @Binding var showJoin: Bool
    @EnvironmentObject var crewVM: CrewViewModel
    @EnvironmentObject var authVM: AuthViewModel
    var body: some View {
        VStack(spacing: 16) {
            Mascot(size: 80)
            Text("아직 크루가 없어요").font(F.bold(18)).foregroundColor(.oqText)
            Text("친구 초대 코드를 입력하거나\n새 크루를 만들어보세요!").font(F.reg(14)).foregroundColor(.oqSub).multilineTextAlignment(.center)
            Button { showJoin = true } label: {
                Text("초대 코드 입력").font(F.semi(15)).foregroundColor(.white)
                    .frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(Color.oqGreen).cornerRadius(14)
            }
            Button {
                guard let uid = authVM.currentUser?.id else { return }
                Task { try? await crewVM.createCrew(name: "우리의 크루", userId: uid) }
            } label: {
                Text("새 크루 만들기").font(F.semi(15)).foregroundColor(.oqGreen)
                    .frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(RoundedRectangle(cornerRadius: 14).stroke(Color.oqGreen, lineWidth: 1.5))
            }
        }
        .padding(24)
    }
}

struct InviteSheet: View {
    let crew: OQCrew?
    @Environment(\.dismiss) var dismiss
    var body: some View {
        VStack(spacing: 20) {
            Capsule().fill(Color.oqHair).frame(width: 36, height: 4).padding(.top, 12)
            Text("친구 초대하기").font(F.bold(18)).foregroundColor(.oqText)
            if let code = crew?.inviteCode {
                VStack(spacing: 8) {
                    Text("초대 코드").font(F.reg(13)).foregroundColor(.oqSub)
                    Text(code).font(F.bold(32)).foregroundColor(.oqGreen)
                        .tracking(8)
                }
                .padding(20).background(Color.oqGreenLight).cornerRadius(16)
            }
            HStack(spacing: 0) {
                ForEach([("link","링크 복사",Color(hex:"80B4F0")),
                         ("message.fill","카카오톡",Color(hex:"5BBB6A")),
                         ("qrcode","QR 코드",Color(hex:"F5C26B")),
                         ("ellipsis","더보기",Color(hex:"B8A0E8"))], id: \.1) { icon, label, color in
                    VStack(spacing: 8) {
                        ZStack {
                            Circle().fill(color.opacity(0.15)).frame(width: 54, height: 54)
                            Image(systemName: icon).font(.system(size: 20)).foregroundColor(color)
                        }
                        Text(label).font(F.reg(11)).foregroundColor(.oqSub)
                    }
                    .frame(maxWidth: .infinity)
                    .onTapGesture {
                        if let code = crew?.inviteCode {
                            UIPasteboard.general.string = "onequest://crew/join?code=\(code)"
                        }
                    }
                }
            }
            Spacer()
            Button("닫기") { dismiss() }.font(F.reg(15)).foregroundColor(.oqSub).padding(.bottom, 24)
        }
        .padding(.horizontal, 20)
        .presentationDetents([.height(340)])
    }
}

struct JoinCrewSheet: View {
    @EnvironmentObject var crewVM: CrewViewModel
    @EnvironmentObject var authVM: AuthViewModel
    @Binding var isPresented: Bool
    @State private var code = ""
    @State private var joining = false
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                Text("초대 코드 6자리를 입력하세요").font(F.reg(14)).foregroundColor(.oqSub)
                TextField("ABC123", text: $code)
                    .font(F.bold(28)).multilineTextAlignment(.center).textCase(.uppercase)
                    .padding(16).background(Color(hex: "F0EFE9")).cornerRadius(12)
                    .onChange(of: code) { code = String($0.prefix(6)).uppercased() }
                if let err = crewVM.joinError {
                    Text(err).font(F.reg(12)).foregroundColor(.red)
                }
                Spacer()
                Button {
                    guard let uid = authVM.currentUser?.id else { return }
                    joining = true
                    Task {
                        await crewVM.joinCrew(inviteCode: code, userId: uid)
                        joining = false
                        if crewVM.joinError == nil { isPresented = false }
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
        }
    }
}

// MARK: - Feed View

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

struct FeedGridCell: View {
    let status: CrewMemberStatus
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack {
                if let url = status.cert?.imageUrl {
                    AsyncImage(url: URL(string: url)) { img in
                        img.resizable().scaledToFill()
                    } placeholder: { Color(hex: status.avatarColor).opacity(0.25) }
                    .aspectRatio(1, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14).fill(Color(hex: "EDECEA")).aspectRatio(1, contentMode: .fit)
                        VStack(spacing: 6) {
                            Avatar(name: String(status.nickname.prefix(1)), color: Color(hex: status.avatarColor), size: 32)
                            Text("아직 미완료").font(F.reg(11)).foregroundColor(Color(hex: "C0BFBA"))
                        }
                    }
                }
            }
            HStack(spacing: 4) {
                Avatar(name: String(status.nickname.prefix(1)), color: Color(hex: status.avatarColor), size: 20)
                Text(status.nickname).font(F.med(12)).foregroundColor(.oqText)
            }
            Text(status.cert?.note ?? "오늘 퀘스트 대기 중").font(F.reg(11)).foregroundColor(.oqSub).lineLimit(1)
        }
    }
}

// MARK: - Profile View

struct ProfileView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var crewVM: CrewViewModel
    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    Card {
                        VStack(spacing: 16) {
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
                            SettingRow(icon: "bell",                label: "알림 설정")
                            Divider().padding(.leading, 50)
                            SettingRow(icon: "lock.shield",         label: "개인정보 처리방침")
                            Divider().padding(.leading, 50)
                            SettingRow(icon: "square.and.arrow.up", label: "앱 공유하기")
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
                        }
                    }
                    Spacer(minLength: 100)
                }
                .padding(.horizontal, 16).padding(.top, 12)
            }
            .background(Color.oqBg.ignoresSafeArea())
            .navigationTitle("내 정보").navigationBarTitleDisplayMode(.large)
        }
    }
}

struct ProfileStat: View {
    let value: String; let label: String
    var body: some View {
        VStack(spacing: 4) {
            Text(value).font(F.bold(20)).foregroundColor(.oqText)
            Text(label).font(F.reg(11)).foregroundColor(.oqSub)
        }
        .frame(maxWidth: .infinity)
    }
}

struct SettingRow: View {
    let icon: String; let label: String
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.system(size: 16)).foregroundColor(.oqGreen).frame(width: 26)
            Text(label).font(F.reg(14)).foregroundColor(.oqText)
            Spacer()
            Image(systemName: "chevron.right").font(.system(size: 12)).foregroundColor(Color(hex: "C8C6C0"))
        }
        .padding(.horizontal, 16).padding(.vertical, 15)
    }
}
