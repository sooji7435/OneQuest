//
//  CustomQuestSheet.swift
//  OneQuest
//
//  Created by 박윤수 on 5/27/26.
//

import SwiftUI

struct CustomQuestSheet: View {
    @EnvironmentObject var customQuestVM: CustomQuestViewModel
    @EnvironmentObject var crewVM: CrewViewModel
    @EnvironmentObject var authVM: AuthViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var emoji    = ""
    @State private var title    = ""
    @State private var subtitle = ""

    private var isValid: Bool { !emoji.isEmpty && !title.isEmpty }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    // 이모지 입력
                    VStack(alignment: .leading, spacing: 8) {
                        Text("이모지").font(F.semi(13)).foregroundColor(.oqSub)
                        TextField("🏃", text: $emoji)
                            .font(.system(size: 44))
                            .multilineTextAlignment(.center)
                            .frame(width: 80, height: 80)
                            .background(Color.oqYellow)
                            .cornerRadius(16)
                            .onChange(of: emoji) { newVal in
                                // 이모지 한 글자만 허용
                                emoji = String(newVal.filter { $0.isEmoji }.prefix(1))
                            }
                            .frame(maxWidth: .infinity)
                    }

                    // 제목 입력
                    VStack(alignment: .leading, spacing: 8) {
                        Text("퀘스트 제목").font(F.semi(13)).foregroundColor(.oqSub)
                        TextField("예: 오늘 계단 이용하기", text: $title)
                            .font(F.reg(15))
                            .padding(14)
                            .background(Color(hex: "F0EFEA"))
                            .cornerRadius(12)
                    }

                    // 부제목 입력
                    VStack(alignment: .leading, spacing: 8) {
                        Text("부제목 (선택)").font(F.semi(13)).foregroundColor(.oqSub)
                        TextField("예: 엘리베이터 대신 계단으로!", text: $subtitle)
                            .font(F.reg(15))
                            .padding(14)
                            .background(Color(hex: "F0EFEA"))
                            .cornerRadius(12)
                    }

                    if let err = customQuestVM.createError {
                        Text(err).font(F.reg(12)).foregroundColor(.red)
                    }

                    Spacer()

                    Button {
                        guard let crewId = crewVM.crew?.id,
                              let uid    = authVM.currentUser?.id else { return }
                        Task {
                            await customQuestVM.createQuest(
                                crewId:   crewId,
                                userId:   uid,
                                emoji:    emoji,
                                title:    title,
                                subtitle: subtitle
                            )
                            if customQuestVM.createError == nil { dismiss() }
                        }
                    } label: {
                        Group {
                            if customQuestVM.isLoading {
                                ProgressView().tint(.white)
                            } else {
                                Text("퀘스트 시작하기").font(F.bold(16)).foregroundColor(.white)
                            }
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 16)
                        .background(isValid ? Color.oqGreen : Color.oqSub)
                        .cornerRadius(14)
                    }
                    .disabled(!isValid || customQuestVM.isLoading)
                }
                .padding(24)
            }
            .background(Color.oqBg.ignoresSafeArea())
            .navigationTitle("크루 퀘스트 만들기")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }.foregroundColor(.oqSub)
                }
            }
        }
    }
}

// MARK: - 이모지 감지 익스텐션

private extension Character {
    var isEmoji: Bool {
        guard let scalar = unicodeScalars.first else { return false }
        return scalar.properties.isEmoji && (scalar.value > 0x238C || unicodeScalars.count > 1)
    }
}

#Preview {
    CustomQuestSheet()
        .environmentObject(CustomQuestViewModel())
        .environmentObject(CrewViewModel())
        .environmentObject(AuthViewModel())
}
