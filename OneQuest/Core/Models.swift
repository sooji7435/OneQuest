import Foundation

// MARK: - User

struct OQUser: Codable, Identifiable {
    let id: String              // Supabase auth UUID
    var nickname: String
    var profileImage: String?
    var deviceToken: String?
    var streakShields: Int
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id, nickname
        case profileImage  = "profile_image"
        case deviceToken   = "device_token"
        case streakShields = "streak_shields"
        case createdAt     = "created_at"
    }

    init(id: String, nickname: String, profileImage: String?,
         deviceToken: String?, streakShields: Int = 0, createdAt: Date) {
        self.id            = id
        self.nickname      = nickname
        self.profileImage  = profileImage
        self.deviceToken   = deviceToken
        self.streakShields = streakShields
        self.createdAt     = createdAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id            = try c.decode(String.self,  forKey: .id)
        nickname      = try c.decode(String.self,  forKey: .nickname)
        profileImage  = try c.decodeIfPresent(String.self, forKey: .profileImage)
        deviceToken   = try c.decodeIfPresent(String.self, forKey: .deviceToken)
        streakShields = (try? c.decodeIfPresent(Int.self,  forKey: .streakShields)) ?? 0
        createdAt     = try c.decode(Date.self,    forKey: .createdAt)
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

struct OQCertification: Codable, Identifiable, Hashable {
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

// MARK: - CustomQuest

struct OQCustomQuest: Codable, Identifiable {
    let id: String
    let crewId: String
    let createdBy: String
    var title: String
    var emoji: String
    var subtitle: String?
    var active: Bool
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id, title, emoji, subtitle, active
        case crewId    = "crew_id"
        case createdBy = "created_by"
        case createdAt = "created_at"
    }
}

// MARK: - Comment

struct OQComment: Codable, Identifiable {
    let id: String
    let certId: String
    let userId: String
    let nickname: String
    let content: String
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case certId    = "cert_id"
        case userId    = "user_id"
        case nickname
        case content
        case createdAt = "created_at"
    }
}

// MARK: - UI 합성 모델

struct CrewMemberStatus: Identifiable, Hashable {
    let id: String              // userId
    let nickname: String
    let profileImage: String?
    let avatarColor: String     // hex
    var cert: OQCertification?

    var isDone: Bool { cert != nil }
}
