//
//  ScoreboardEntitlement.swift
//  CheerCenter
//

import Foundation
import StoreKit
import SwiftUI

/// One-time Pro unlock for CheerCenter ($9.99 non-consumable).
/// Free users can build a full team & routine and see their live overall total;
/// Pro unlocks the "How to Max Out" upgrade playbook, detailed DIFF/DoD/MP
/// sub-scores, Injury/Size What-If simulator, PDF scoresheet export, and
/// unlimited teams/copies.
@MainActor
final class ScoreboardEntitlement: ObservableObject {
    static let shared = ScoreboardEntitlement()

    static let proProductID = "com.IanRichardson.CheerCenter.pro.unlock"

    @Published private(set) var isPro: Bool
    @Published private(set) var product: Product?
    @Published private(set) var isLoading = false
    @Published private(set) var isPurchasing = false
    @Published private(set) var errorMessage: String?

    private let defaults = UserDefaults.standard
    private let cachedProKey = "scoreboard.pro.unlocked"
    private let debugOverrideKey = "scoreboard.pro.debugOverride"
    private var updatesTask: Task<Void, Never>?

    private init() {
        #if DEBUG
        if UserDefaults.standard.object(forKey: "scoreboard.pro.debugOverride") != nil {
            self.isPro = UserDefaults.standard.bool(forKey: "scoreboard.pro.debugOverride")
        } else {
            self.isPro = UserDefaults.standard.bool(forKey: "scoreboard.pro.unlocked")
        }
        #else
        self.isPro = UserDefaults.standard.bool(forKey: "scoreboard.pro.unlocked")
        #endif

        updatesTask = Task { [weak self] in
            for await result in Transaction.updates {
                guard let self else { return }
                if case .verified(let tx) = result {
                    await tx.finish()
                    await self.refreshEntitlement()
                }
            }
        }
    }

    deinit {
        updatesTask?.cancel()
    }

    var displayPrice: String {
        product?.displayPrice ?? "$9.99"
    }

    func start() async {
        await refreshEntitlement()
        await loadProduct()
    }

    func loadProduct() async {
        guard product == nil, !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let loaded = try await Product.products(for: [Self.proProductID])
            product = loaded.first
        } catch {
            AppLogger.error("StoreKit product load failed: \(error.localizedDescription)", category: .ui)
        }
    }

    func refreshEntitlement() async {
        #if DEBUG
        if defaults.object(forKey: debugOverrideKey) != nil {
            isPro = defaults.bool(forKey: debugOverrideKey)
            return
        }
        #endif

        var unlocked = false
        for await result in Transaction.currentEntitlements {
            guard case .verified(let tx) = result,
                  tx.productID == Self.proProductID,
                  tx.revocationDate == nil
            else { continue }
            unlocked = true
        }
        // The App Store's entitlement list is the source of truth: it is readable
        // offline, and a refunded or revoked purchase drops out of it. Applying
        // the result both ways keeps the cached flag from outliving a refund.
        setPro(unlocked)
    }

    func purchase() async -> Bool {
        errorMessage = nil
        isPurchasing = true
        defer { isPurchasing = false }

        if product == nil {
            await loadProduct()
        }

        guard let product else {
            errorMessage = "StoreKit product isn't configured in App Store Connect yet."
            return false
        }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                guard case .verified(let tx) = verification else {
                    errorMessage = "Purchase could not be verified."
                    return false
                }
                await tx.finish()
                setPro(true)
                return true
            case .userCancelled:
                return false
            case .pending:
                errorMessage = "Purchase is pending approval."
                return false
            @unknown default:
                return false
            }
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func restore() async {
        errorMessage = nil
        isPurchasing = true
        defer { isPurchasing = false }
        do {
            try await AppStore.sync()
            await refreshEntitlement()
            if !isPro {
                errorMessage = "No previous Pro unlock found for this Apple Account."
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Applies the Pro state and mirrors it to the launch-time cache.
    private func setPro(_ unlocked: Bool) {
        if isPro != unlocked {
            isPro = unlocked
        }
        defaults.set(unlocked, forKey: cachedProKey)
    }

    #if DEBUG
    func debugSetPro(_ enabled: Bool) {
        defaults.set(enabled, forKey: debugOverrideKey)
        isPro = enabled
    }
    #endif
}
