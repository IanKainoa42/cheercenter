//
//  ScoreboardPaywallView.swift
//  CheerCenter
//

import StoreKit
import SwiftUI

struct ScoreboardPaywallView: View {
    enum Reason: Identifiable {
        case upgrades
        case whatIf
        case pdfExport
        case multipleTeams
        case general

        var id: Self { self }
    }

    let reason: Reason
    let team: ScoreboardTeam?
    let evaluation: ScoreboardEvaluation?
    @ObservedObject var entitlement: ScoreboardEntitlement

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    private let privacyURL = URL(string: "https://iankainoa42.github.io/CheerCenter/privacy-policy.html")!
    private let termsURL = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!

    private var headline: String {
        if let team, let eval = evaluation, eval.pointsLeftOnTable >= 0.05 {
            switch reason {
            case .upgrades:
                return String(format: "Unlock %@'s +%.1f pts", team.name, eval.pointsLeftOnTable)
            case .whatIf:
                return "Simulate injuries before comp day"
            case .pdfExport:
                return "Export \(team.name)'s scoresheet PDF"
            case .multipleTeams:
                return "Score every team in your gym"
            case .general:
                return "CheerCenter Pro"
            }
        }
        switch reason {
        case .upgrades: return "Unlock your full upgrade playbook"
        case .whatIf: return "Simulate injuries before comp day"
        case .pdfExport: return "Export a printable scoresheet PDF"
        case .multipleTeams: return "Score every team in your gym"
        case .general: return "CheerCenter Pro"
        }
    }

    private var subtitle: String {
        if let team, let eval = evaluation, team.totalSkillEntries > 0 {
            let upgradesCount = eval.upgrades.count
            return "You already put in \(team.totalSkillEntries) skills for \(team.name). Unlock \(upgradesCount) exact upgrade \(upgradesCount == 1 ? "fix" : "fixes"), full DIFF/DoD/MP sub-scores, and unlimited teams — pay once, keep forever."
        }
        return "One-time purchase. No subscription. Unlock every team, every upgrade fix, and printable PDF scoresheets."
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                if let team, let eval = evaluation, team.totalSkillEntries > 0 {
                    investedSummaryCard(team: team, eval: eval)
                }
                featuresCard
                purchaseSection
                legalFooter
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 28)
        }
        .background(ScoreboardBackdrop().ignoresSafeArea())
        .task {
            await entitlement.loadProduct()
        }
        .onChange(of: entitlement.isPro) { _, isPro in
            if isPro {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                    dismiss()
                }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                HStack(spacing: 8) {
                    BrandWordmarkView(size: 20)
                    Text("PRO")
                        .font(.system(size: 10, weight: .heavy))
                        .tracking(1.1)
                        .foregroundStyle(ScoreboardTheme.accentText)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(ScoreboardTheme.accent, in: Capsule())
                }
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(ScoreboardTheme.label2)
                        .frame(width: 32, height: 32)
                        .wellCard(cornerRadius: 16)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close")
            }

            Text(headline)
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(ScoreboardTheme.label)

            Text(subtitle)
                .font(.system(size: 14))
                .foregroundStyle(ScoreboardTheme.label2)
        }
    }

    private func investedSummaryCard(team: ScoreboardTeam, eval: ScoreboardEvaluation) -> some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                ScoreboardTheme.kicker(team.name)
                HStack(alignment: .lastTextBaseline, spacing: 4) {
                    Text(String(format: "%.1f", eval.totalScore))
                        .font(ScoreboardTheme.numeral(34, weight: .heavy))
                        .foregroundStyle(ScoreboardTheme.label)
                    Text(String(format: "/ %.1f", eval.maxPossibleScore))
                        .font(ScoreboardTheme.numeral(18, weight: .semibold))
                        .foregroundStyle(ScoreboardTheme.label2)
                }
            }
            Spacer()
            if eval.pointsLeftOnTable >= 0.05 {
                VStack(alignment: .trailing, spacing: 2) {
                    ScoreboardTheme.kicker("AVAILABLE GAIN")
                    Text(String(format: "+%.1f pts", eval.pointsLeftOnTable))
                        .font(ScoreboardTheme.numeral(28, weight: .heavy))
                        .foregroundStyle(ScoreboardTheme.accent)
                }
            }
        }
        .padding(16)
        .wellCard(cornerRadius: 16)
    }

    private var featuresCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            featureRow(
                icon: "sparkles",
                title: "Exact \"How to Max Out\" Playbook",
                detail: "See the exact skill tier and group/athlete count needed to capture every remaining point."
            )
            featureRow(
                icon: "chart.bar.doc.horizontal.fill",
                title: "Full DIFF · DoD · Max Participation Breakdown",
                detail: "Inspect every category's sub-scores against United Scoring System thresholds."
            )
            featureRow(
                icon: "bandage.fill",
                title: "Injury & Roster-Drop What-If Simulator",
                detail: "Drop your floor size by 1–2 athletes and see instantly if MOST/MAX thresholds break."
            )
            featureRow(
                icon: "doc.richtext.fill",
                title: "1-Page Printable PDF Scoresheet",
                detail: "Export and text your projected scoresheet to gym owners, choreographers, and staff."
            )
            featureRow(
                icon: "square.stack.3d.up.fill",
                title: "Unlimited Teams & Option A/B Copies",
                detail: "Build every team in your program and duplicate routines to compare choreo options."
            )
        }
        .padding(16)
        .wellCard(cornerRadius: 16)
    }

    private func featureRow(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(ScoreboardTheme.accent)
                .frame(width: 34, height: 34)
                .background(ScoreboardTheme.surface2, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(ScoreboardTheme.label)
                Text(detail)
                    .font(.system(size: 12))
                    .foregroundStyle(ScoreboardTheme.label2)
            }
        }
    }

    private var purchaseSection: some View {
        VStack(spacing: 10) {
            Button {
                Task {
                    _ = await entitlement.purchase()
                }
            } label: {
                HStack {
                    if entitlement.isPurchasing {
                        ProgressView()
                            .tint(ScoreboardTheme.accentText)
                    } else {
                        Text("Unlock Pro — \(entitlement.displayPrice) Once")
                            .font(.system(size: 16, weight: .bold))
                    }
                }
                .foregroundStyle(ScoreboardTheme.accentText)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(ScoreboardTheme.accent, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)
            .disabled(entitlement.isPurchasing)

            Text("One-time purchase · No subscription · Works offline")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(ScoreboardTheme.label2)

            if let error = entitlement.errorMessage {
                Text(error)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(ScoreboardTheme.coral)
                    .multilineTextAlignment(.center)
                    .padding(.top, 2)
            }

            Button("Restore Purchases") {
                Task { await entitlement.restore() }
            }
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(ScoreboardTheme.label2)
            .padding(.top, 4)
            .buttonStyle(.plain)

            #if DEBUG
            Button {
                entitlement.debugSetPro(!entitlement.isPro)
            } label: {
                Text(entitlement.isPro ? "DEBUG: Lock Pro Again" : "DEBUG: Unlock Pro Instantly")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(ScoreboardTheme.amber)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(ScoreboardTheme.amber.opacity(0.14), in: Capsule())
            }
            .buttonStyle(.plain)
            .padding(.top, 6)
            #endif
        }
    }

    private var legalFooter: some View {
        HStack(spacing: 16) {
            Spacer()
            Button("Privacy Policy") { openURL(privacyURL) }
                .font(.system(size: 11))
                .foregroundStyle(ScoreboardTheme.label3)
            Button("Terms of Use") { openURL(termsURL) }
                .font(.system(size: 11))
                .foregroundStyle(ScoreboardTheme.label3)
            Spacer()
        }
        .buttonStyle(.plain)
    }
}
