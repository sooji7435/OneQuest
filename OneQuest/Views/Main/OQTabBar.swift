//
//  OQTabBar.swift
//  OneQuest
//
//  Created by 박윤수 on 5/27/26.
//

import SwiftUI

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

#Preview {
    OQTabBar(selected: .constant(.home))
}
