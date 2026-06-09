//
//  PaywallView.swift
//  OneQuest
//
//  Created by 박윤수 on 5/27/26.
//

import SwiftUI

struct PaywallView: View {
    @EnvironmentObject var subVM:   SubscriptionManager
    @EnvironmentObject var authVM:  AuthViewModel
    @Environment(\.dismiss) private var dismiss

    private let features: [(icon: String, title: String, desc: String)] = [
        ("person.3.fill",  "크루 인원 무제한",     "3명 제한 없이 친구 모두와 함께"),
        ("flag.fill",      "크루 자체 퀘스트",      "크루만의 특별한 퀘스트 만들기"),
        ("chart.bar.fill", "인증 히스토리 & 통계",  "내 달성 기록을 한눈에 확인"),
        ("shield.fill",    "스트릭 보호권",          "하루 빠져도 연속 기록 유지"),
    ]

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    featureList
                    subscribeButton
                    if let err = subVM.purchaseError {
                        Text(err)
                            .font(F.reg(12)).foregroundColor(.red)
                            .multilineTextAlignment(.center)
                    }
                    disclaimer
                    Spacer(minLength: 40)
                }
                .padding(.horizontal, 16).padding(.top, 14)
            }
        }
        .background(Color.oqBg.ignoresSafeArea())
        .overlay(alignment: .topTrailing) {
            Button { dismiss() } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 28))
                    .foregroundColor(Color(hex: "C8C6C0"))
                    .padding(16)
            }
        }
    }

    // MARK: - 헤더

    private var header: some View {
        VStack(spacing: 12) {
            Mascot(size: 72)
            Text("OneQuest 프리미엄").font(F.bold(24)).foregroundColor(.oqText)
            Text("친구들과 더 깊게, 더 오래").font(F.reg(15)).foregroundColor(.oqSub)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
        .background(Color.oqYellow)
    }

    // MARK: - 기능 목록

    private var featureList: some View {
        Card {
            VStack(spacing: 0) {
                ForEach(Array(features.enumerated()), id: \.offset) { i, f in
                    HStack(spacing: 14) {
                        Image(systemName: f.icon)
                            .font(.system(size: 18))
                            .foregroundColor(.oqGreen)
                            .frame(width: 36)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(f.title).font(F.semi(14)).foregroundColor(.oqText)
                            Text(f.desc).font(F.reg(12)).foregroundColor(.oqSub)
                        }
                        Spacer()
                        Image(systemName: "checkmark")
                            .font(F.semi(13)).foregroundColor(.oqGreen)
                    }
                    .padding(.horizontal, 16).padding(.vertical, 14)
                    if i < features.count - 1 {
                        Divider().padding(.leading, 66)
                    }
                }
            }
        }
    }

    // MARK: - 구독 버튼

    private var subscribeButton: some View {
        VStack(spacing: 10) {
            Button {
                let uid = authVM.currentUser?.id ?? ""
                Task { await subVM.purchase(userId: uid) }
            } label: {
                Group {
                    if subVM.isLoading {
                        ProgressView().tint(.white)
                    } else {
                        Text("월 2,900원으로 시작하기")
                            .font(F.bold(16)).foregroundColor(.white)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Color.oqGreen)
                .cornerRadius(14)
            }
            .disabled(subVM.isLoading)

            Button {
                Task { await subVM.restorePurchases() }
            } label: {
                Text("구매 복원").font(F.reg(13)).foregroundColor(.oqSub)
            }
        }
    }

    // MARK: - 안내 문구

    private var disclaimer: some View {
        Text("구독은 언제든지 취소할 수 있어요.\n구독 관리는 App Store → 계정에서 가능합니다.")
            .font(F.reg(11))
            .foregroundColor(Color(hex: "C8C6C0"))
            .multilineTextAlignment(.center)
    }
}

#Preview {
    PaywallView()
        .environmentObject(SubscriptionManager())
}
