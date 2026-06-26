//
//  CreateCrewSheet.swift
//  OneQuest
//
//  Created by 박윤수 on 5/27/26.
//

import SwiftUI

struct CreateCrewSheet: View {
    @EnvironmentObject var crewVM: CrewViewModel
    @EnvironmentObject var authVM: AuthViewModel
    @Binding var isPresented: Bool

    @State private var name    = "우리의 크루"
    @State private var creating = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text("크루 이름을 정해주세요").font(F.reg(14)).foregroundColor(.oqSub)

                TextField("우리의 크루", text: $name)
                    .font(F.bold(22)).multilineTextAlignment(.center)
                    .padding(16)
                    .background(Color(hex: "F0EFEA"))
                    .cornerRadius(12)
                    .onChange(of: name) { _, newVal in name = String(newVal.prefix(20)) }

                Text("\(name.count)/20").font(F.reg(11)).foregroundColor(.oqSub)
                    .frame(maxWidth: .infinity, alignment: .trailing)

                if let error {
                    Text(error).font(F.reg(12)).foregroundColor(.red)
                }

                Spacer()

                Button {
                    guard let uid = authVM.currentUser?.id else { return }
                    let trimmed = name.trimmingCharacters(in: .whitespaces)
                    guard !trimmed.isEmpty else { error = "크루 이름을 입력해주세요."; return }
                    creating = true
                    Task {
                        do {
                            try await crewVM.createCrew(name: trimmed, userId: uid)
                            isPresented = false
                        } catch {
                            self.error = "크루 생성 실패: \(error.localizedDescription)"
                        }
                        creating = false
                    }
                } label: {
                    Group {
                        if creating {
                            ProgressView().tint(.white)
                        } else {
                            Text("크루 만들기").font(F.bold(16)).foregroundColor(.white)
                        }
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 16)
                    .background(!name.trimmingCharacters(in: .whitespaces).isEmpty ? Color.oqGreen : Color.oqSub)
                    .cornerRadius(14)
                }
                .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || creating)
            }
            .padding(24)
            .background(Color.oqBg.ignoresSafeArea())
            .navigationTitle("새 크루 만들기")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { isPresented = false }.foregroundColor(.oqSub)
                }
            }
        }
    }
}

#Preview {
    CreateCrewSheet(isPresented: .constant(true))
        .environmentObject(CrewViewModel())
        .environmentObject(AuthViewModel())
}
