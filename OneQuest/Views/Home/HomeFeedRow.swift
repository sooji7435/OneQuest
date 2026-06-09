//
//  HomeFeedLow.swift
//  OneQuest
//
//  Created by 박윤수 on 5/27/26.
//

import SwiftUI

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
                        NavigationLink(value: s) {
                            CertThumb(status: s)
                        }
                        .buttonStyle(.plain)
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

#Preview {
    HomeFeedRow(showCert: .constant(false), myDone: false)
        .environmentObject(CrewViewModel())
        .padding()
}
