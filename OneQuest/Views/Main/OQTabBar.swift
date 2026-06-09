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
