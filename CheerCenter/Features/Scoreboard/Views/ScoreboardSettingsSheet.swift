//
//  ScoreboardSettingsSheet.swift
//  CheerCenter
//

import SwiftUI

struct ScoreboardSettingsSheet: View {
    @ObservedObject var store: ScoreboardStore
    @ObservedObject var entitlement: ScoreboardEntitlement
    let onOpenPaywall: () -> Void
    let onEditTeam: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @AppStorage("useLegacyCheerCenterUI") private var useLegacyUI = false

    private struct CompanionApp: Identifiable {
        let id: String
        let name: String
        let tagline: String
        let icon: String
        let price: String
        var url: URL { URL(string: "https://apps.apple.com/app/id\(id)")! }
    }

    private let companionApps: [CompanionApp] = [
        CompanionApp(
            id: "6763865456",
            name: "HitRate",
            tagline: "Track practice reps, full-outs, execution drivers, and share Stunt Cards.",
            icon: "chart.line.uptrend.xyaxis",
            price: "Free"
        ),
        CompanionApp(
            id: "6823235453",
            name: "StuntScope",
            tagline: "Record a stunt or tumbling pass. Instant replay opens the moment you stop.",
            icon: "video.badge.waveform",
            price: "Free"
        ),
        CompanionApp(
            id: "6759989262",
            name: "FormationFlow",
            tagline: "Plan formations and transitions, animate them, export a printable playbook.",
            icon: "circle.grid.3x3",
            price: "Free"
        ),
        CompanionApp(
            id: "6760259826",
            name: "CoachCard",
            tagline: "Silent coaching whiteboard for iPad. Flash scores and cues across a loud gym.",
            icon: "rectangle.on.rectangle.angled",
            price: "$4.99"
        ),
        CompanionApp(
            id: "6766343275",
            name: "PracticeMix",
            tagline: "Turn your competition mix into timed practice blocks with reps and rest.",
            icon: "music.note.list",
            price: "$7.99"
        ),
        CompanionApp(
            id: "6763985604",
            name: "Vid-e-Note",
            tagline: "Draw on any video with Apple Pencil. Mark up stunts and tumbling frame by frame.",
            icon: "pencil.and.scribble",
            price: "$4.99"
        ),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    proStatusCard
                    teamActionsCard
                    moreAppsSection
                    #if DEBUG
                    debugCard
                    #endif
                }
                .padding(16)
            }
            .background(ScoreboardBackdrop().ignoresSafeArea())
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .fontWeight(.bold)
                        .foregroundStyle(ScoreboardTheme.accent)
                }
            }
        }
    }

    private var proStatusCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            ScoreboardTheme.kicker("CHEERCENTER PRO")
            if entitlement.isPro {
                HStack(spacing: 10) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(ScoreboardTheme.accent)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Pro Unlocked")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(ScoreboardTheme.label)
                        Text("Unlimited teams, full upgrade playbooks, What-If simulator, and PDF export.")
                            .font(.system(size: 12))
                            .foregroundStyle(ScoreboardTheme.label2)
                    }
                }
            } else {
                Text("Unlock your full upgrade playbook, DIFF/DoD/MP breakdowns, What-If simulator, PDF export, and unlimited teams.")
                    .font(.system(size: 13))
                    .foregroundStyle(ScoreboardTheme.label2)
                Button {
                    onOpenPaywall()
                } label: {
                    Text("Unlock Pro — \(entitlement.displayPrice) Once")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(ScoreboardTheme.accentText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(ScoreboardTheme.accent, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .wellCard()
    }

    private var teamActionsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            ScoreboardTheme.kicker("CURRENT TEAM")
            Button {
                onEditTeam()
            } label: {
                HStack {
                    Label("Edit Team Name, Level & Size", systemImage: "slider.horizontal.3")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(ScoreboardTheme.label)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(ScoreboardTheme.label3)
                }
                .padding(.vertical, 4)
            }
            .buttonStyle(.plain)

            Divider().overlay(ScoreboardTheme.separator)

            Button {
                store.loadSampleTeam()
                dismiss()
            } label: {
                HStack {
                    Label("Load Sample Level 4 Routine", systemImage: "sparkles")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(ScoreboardTheme.label)
                    Spacer()
                }
                .padding(.vertical, 4)
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .wellCard()
    }

    private var moreAppsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            ScoreboardTheme.kicker("MORE COACHING TOOLS · PRACTICE ON THE FLOOR")
                .padding(.horizontal, 4)
            ForEach(companionApps) { app in
                Button {
                    openURL(app.url)
                } label: {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: app.icon)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(ScoreboardTheme.accent)
                            .frame(width: 36, height: 36)
                            .background(ScoreboardTheme.surface2, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Text(app.name)
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(ScoreboardTheme.label)
                                Spacer()
                                Text(app.price)
                                    .font(ScoreboardTheme.numeral(14, weight: .semibold))
                                    .foregroundStyle(ScoreboardTheme.label2)
                            }
                            Text(app.tagline)
                                .font(.system(size: 12))
                                .foregroundStyle(ScoreboardTheme.label2)
                                .multilineTextAlignment(.leading)
                        }
                    }
                    .padding(12)
                    .wellCard(cornerRadius: 13)
                }
                .buttonStyle(.plain)
            }
        }
    }

    #if DEBUG
    private var debugCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            ScoreboardTheme.kicker("DEBUG CONTROLS")
            Toggle(
                "Pro Unlocked (Preview State)",
                isOn: Binding(
                    get: { entitlement.isPro },
                    set: { entitlement.debugSetPro($0) }
                )
            )
            .tint(ScoreboardTheme.accent)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(ScoreboardTheme.label)

            Toggle("Use Legacy 7-Tab UI", isOn: $useLegacyUI)
                .tint(ScoreboardTheme.amber)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(ScoreboardTheme.label)
        }
        .padding(16)
        .wellCard()
    }
    #endif
}
