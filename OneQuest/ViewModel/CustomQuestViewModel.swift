//
//  CustomQuestViewModel.swift
//  OneQuest
//
//  Created by 박윤수 on 5/27/26.
//

import Foundation
import Combine
internal import PostgREST
import Supabase

@MainActor
class CustomQuestViewModel: ObservableObject {
    @Published var activeQuest: OQCustomQuest?
    @Published var isLoading   = false
    @Published var createError: String?

    // MARK: - 활성 퀘스트 로드

    func loadActiveQuest(crewId: String) async {
        isLoading = true
        defer { isLoading = false }
        activeQuest = try? await supabase
            .from("custom_quests")
            .select()
            .eq("crew_id", value: crewId)
            .eq("active", value: true)
            .order("created_at", ascending: false)
            .limit(1)
            .single()
            .execute()
            .value
    }

    // MARK: - 자체 퀘스트 생성

    func createQuest(crewId: String, userId: String,
                     emoji: String, title: String, subtitle: String) async {
        guard !title.trimmingCharacters(in: .whitespaces).isEmpty, title.count <= 50 else { return }
        createError = nil
        isLoading   = true
        defer { isLoading = false }

        do {
            // 기존 활성 퀘스트 비활성화
            try await supabase
                .from("custom_quests")
                .update(["active": false])
                .eq("crew_id", value: crewId)
                .eq("active", value: true)
                .execute()

            let quest = OQCustomQuest(
                id:        UUID().uuidString,
                crewId:    crewId,
                createdBy: userId,
                title:     title,
                emoji:     emoji,
                subtitle:  subtitle.isEmpty ? nil : subtitle,
                active:    true,
                createdAt: Date()
            )
            try await supabase
                .from("custom_quests")
                .insert(quest)
                .execute()

            activeQuest = quest
        } catch {
            createError = "퀘스트 생성에 실패했어요."
        }
    }

    // MARK: - 퀘스트 종료

    func deactivateQuest() async {
        guard let id = activeQuest?.id else { return }
        do {
            try await supabase
                .from("custom_quests")
                .update(["active": false])
                .eq("id", value: id)
                .execute()
            activeQuest = nil
        } catch {
            dlog("퀘스트 종료 실패: \(error)")
        }
    }
}
