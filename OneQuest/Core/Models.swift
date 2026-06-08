import Foundation

// MARK: - User

struct OQUser: Codable, Identifiable {
    let id: String              // kakao_12345678
    var nickname: String
    var profileImage: String?
    var deviceToken: String?
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id, nickname
        case profileImage  = "profile_image"
        case deviceToken   = "device_token"
        case createdAt     = "created_at"
    }
}

// MARK: - Quest

struct OQQuest: Codable, Identifiable {
    let id: String
    let title: String
    let emoji: String
    let subtitle: String
    let date: String            // "yyyy-MM-dd"
    var expiresAt: Date

    enum CodingKeys: String, CodingKey {
        case id, title, emoji, subtitle, date
        case expiresAt = "expires_at"
    }
}

// MARK: - Crew

struct OQCrew: Codable, Identifiable {
    let id: String
    var name: String
    let inviteCode: String
    let createdBy: String
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id, name
        case inviteCode = "invite_code"
        case createdBy  = "created_by"
        case createdAt  = "created_at"
    }
}

// MARK: - CrewMember

struct OQCrewMember: Codable {
    let crewId: String
    let userId: String
    let joinedAt: Date

    enum CodingKeys: String, CodingKey {
        case crewId   = "crew_id"
        case userId   = "user_id"
        case joinedAt = "joined_at"
    }
}

// MARK: - Certification

struct OQCertification: Codable, Identifiable {
    let id: String
    let crewId: String
    let userId: String
    let questId: String
    var imageUrl: String?
    var note: String?
    let certifiedAt: Date
    let date: String

    enum CodingKeys: String, CodingKey {
        case id
        case crewId      = "crew_id"
        case userId      = "user_id"
        case questId     = "quest_id"
        case imageUrl    = "image_url"
        case note
        case certifiedAt = "certified_at"
        case date
    }
}

// MARK: - UI 합성 모델

struct CrewMemberStatus: Identifiable {
    let id: String              // userId
    let nickname: String
    let profileImage: String?
    let avatarColor: String     // hex
    var cert: OQCertification?

    var isDone: Bool { cert != nil }
}
