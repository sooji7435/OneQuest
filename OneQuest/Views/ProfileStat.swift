//
//  ProfileStat.swift
//  OneQuest
//
//  Created by 박윤수 on 5/27/26.
//

import SwiftUI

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
#Preview {
    ProfileStat(value: "23개", label: "완료한 퀘스트")
        .padding()
}
