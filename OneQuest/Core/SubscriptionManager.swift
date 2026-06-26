//
//  SubscriptionManager.swift
//  OneQuest
//
//  Created by 박윤수 on 5/27/26.
//

import StoreKit
import SwiftUI
import Combine
internal import PostgREST
import Supabase

@MainActor
class SubscriptionManager: ObservableObject {
    static let productId     = "onequest.premium.monthly"
    static let freeCrewLimit = 3

    @Published var isPremium     = false
    @Published var product: Product?
    @Published var isLoading     = false
    @Published var purchaseError: String?

    private var updateListenerTask: Task<Void, Error>?

    init() {
        updateListenerTask = listenForTransactions()
        Task {
            await loadProduct()
            await checkSubscriptionStatus()
        }
    }

    deinit {
        updateListenerTask?.cancel()
    }

    // MARK: - 상품 로드

    func loadProduct() async {
        do {
            let products = try await Product.products(for: [Self.productId])
            product = products.first
        } catch {
            dlog("상품 로드 실패: \(error)")
        }
    }

    // MARK: - 구매

    func purchase(userId: String) async {
        guard let product else { return }
        isLoading = true
        purchaseError = nil
        defer { isLoading = false }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                let transaction = try checkVerified(verification)
                await transaction.finish()
                await checkSubscriptionStatus()
                await grantShields(userId: userId, count: 3)
            case .userCancelled, .pending:
                break
            @unknown default:
                break
            }
        } catch {
            purchaseError = "구매 중 오류가 발생했어요. 다시 시도해주세요."
        }
    }

    // MARK: - 보호권 지급

    private func grantShields(userId: String, count: Int) async {
        _ = try? await supabase
            .from("users")
            .update(["streak_shields": count])
            .eq("id", value: userId)
            .execute()
    }

    // MARK: - 구매 복원

    func restorePurchases() async {
        isLoading = true
        defer { isLoading = false }
        try? await AppStore.sync()
        await checkSubscriptionStatus()
    }

    // MARK: - 구독 상태 확인

    func checkSubscriptionStatus(userId: String? = nil) async {
        var hasPremium = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               transaction.productID == Self.productId,
               transaction.revocationDate == nil {
                hasPremium = true
                break
            }
        }

        if !hasPremium, let userId {
            hasPremium = await checkServerPremium(userId: userId)
        }

        isPremium = hasPremium
    }

    private func checkServerPremium(userId: String) async -> Bool {
        struct Row: Decodable { let isPremium: Bool
            enum CodingKeys: String, CodingKey { case isPremium = "is_premium" }
        }
        guard let row: Row = try? await supabase
            .from("users").select("is_premium").eq("id", value: userId)
            .single().execute().value else { return false }
        return row.isPremium
    }

    // MARK: - 트랜잭션 리스너

    private func listenForTransactions() -> Task<Void, Error> {
        Task.detached { [weak self] in
            for await result in Transaction.updates {
                guard case .verified(let transaction) = result else { continue }
                await transaction.finish()
                await self?.checkSubscriptionStatus()
            }
        }
    }

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified(_, let error): throw error
        case .verified(let value):      return value
        }
    }
}
