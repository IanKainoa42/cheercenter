//
//  ScoreboardRootView.swift
//  CheerCenter
//

import CheerRulesKit
import SwiftUI

struct ScoreboardRootView: View {
    @StateObject private var store = ScoreboardStore()
    @ObservedObject private var entitlement = ScoreboardEntitlement.shared

    var body: some View {
        Group {
            if store.teams.isEmpty {
                TeamSetupView(
                    mode: .onboarding,
                    onSave: { name, level, count in
                        store.createTeam(name: name, level: level, athleteCount: count)
                    },
                    onLoadSample: {
                        store.loadSampleTeam()
                    }
                )
            } else {
                ScoreboardHomeView(store: store, entitlement: entitlement)
            }
        }
        .preferredColorScheme(.light)
        .onAppear {
            BrandAppearance.configure()
        }
        .task {
            await entitlement.start()
        }
    }
}

// MARK: - Team Setup / Editor View

struct TeamSetupView: View {
    enum Mode {
        case onboarding
        case createAdditional
        case edit(ScoreboardTeam)
    }

    let mode: Mode
    let onSave: (String, Int, Int) -> Void
    var onLoadSample: (() -> Void)?

    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var level: Int
    @State private var athleteCount: Int

    init(
        mode: Mode,
        onSave: @escaping (String, Int, Int) -> Void,
        onLoadSample: (() -> Void)? = nil
    ) {
        self.mode = mode
        self.onSave = onSave
        self.onLoadSample = onLoadSample
        switch mode {
        case .onboarding, .createAdditional:
            _name = State(initialValue: "")
            _level = State(initialValue: 4)
            _athleteCount = State(initialValue: 19)
        case .edit(let team):
            _name = State(initialValue: team.name)
            _level = State(initialValue: team.level)
            _athleteCount = State(initialValue: team.athleteCount)
        }
    }

    private var thresholds: TeamThresholds {
        TeamThresholds.forTeamSize(athleteCount)
    }

    private var isOnboarding: Bool {
        if case .onboarding = mode { return true }
        return false
    }

    private var headerTitle: String {
        switch mode {
        case .onboarding: return "Build Your Scoresheet"
        case .createAdditional: return "New Team"
        case .edit: return "Edit Team"
        }
    }

    private var ctaTitle: String {
        switch mode {
        case .onboarding: return "Start Building Routine"
        case .createAdditional: return "Create Team"
        case .edit: return "Save Changes"
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if isOnboarding {
                        onboardingHero
                    }
                    teamNameWell
                    levelWell
                    teamSizeWell
                    actionButtons
                }
                .padding(20)
            }
            .background(ScoreboardBackdrop().ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if !isOnboarding {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                            .foregroundStyle(ScoreboardTheme.label2)
                    }
                }
            }
        }
    }

    private var onboardingHero: some View {
        VStack(alignment: .leading, spacing: 8) {
            BrandWordmarkView(size: 28)
            Text(BrandTheme.tagline)
                .font(BrandTypography.tagline(size: 11))
                .kerning(1.5)
                .foregroundStyle(ScoreboardTheme.accent)
            Text(headerTitle)
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(ScoreboardTheme.label)
                .padding(.top, 2)
            Text("Set your level and roster size. We'll calculate your exact MAJ / MOST / MAX thresholds and live Difficulty score as you add skills.")
                .font(.system(size: 14))
                .foregroundStyle(ScoreboardTheme.label2)
        }
        .padding(.top, 8)
    }

    private var teamNameWell: some View {
        VStack(alignment: .leading, spacing: 10) {
            ScoreboardTheme.kicker("TEAM NAME")
            TextField("e.g. Senior Black, Junior 3", text: $name)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(ScoreboardTheme.label)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(ScoreboardTheme.surface2)
                )
        }
        .padding(16)
        .wellCard()
    }

    private var levelWell: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                ScoreboardTheme.kicker("DIVISION LEVEL")
                Spacer()
                if level == 1 {
                    Text("No Tosses on L1")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(ScoreboardTheme.amber)
                }
            }
            HStack(spacing: 8) {
                ForEach(1...6, id: \.self) { lvl in
                    let selected = level == lvl
                    Button {
                        level = lvl
                    } label: {
                        Text("L\(lvl)")
                            .font(ScoreboardTheme.numeral(22, weight: .bold))
                            .foregroundStyle(selected ? ScoreboardTheme.accentText : ScoreboardTheme.label)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .fill(selected ? ScoreboardTheme.accent : ScoreboardTheme.surface2)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .wellCard()
    }

    private var teamSizeWell: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                ScoreboardTheme.kicker("ATHLETES ON THE FLOOR")
                Spacer()
                HStack(spacing: 12) {
                    stepperButton(systemName: "minus") {
                        athleteCount = max(5, athleteCount - 1)
                    }
                    Text("\(athleteCount)")
                        .font(ScoreboardTheme.numeral(34, weight: .heavy))
                        .foregroundStyle(ScoreboardTheme.label)
                        .contentTransition(.numericText(value: Double(athleteCount)))
                        .frame(minWidth: 42)
                    stepperButton(systemName: "plus") {
                        athleteCount = min(38, athleteCount + 1)
                    }
                }
            }

            Slider(
                value: Binding(
                    get: { Double(athleteCount) },
                    set: { athleteCount = Int($0.rounded()) }
                ),
                in: 5...38,
                step: 1
            )
            .tint(ScoreboardTheme.accent)
            .accessibilityLabel("Athletes on the floor")

            Divider().overlay(ScoreboardTheme.separator)

            VStack(spacing: 8) {
                thresholdRow(
                    title: "BUILDING (GROUPS)",
                    maj: thresholds.buildingMajority,
                    most: thresholds.buildingMost,
                    maxVal: thresholds.buildingMax
                )
                thresholdRow(
                    title: "TUMBLING (ATHLETES)",
                    maj: thresholds.tumblingMajority,
                    most: thresholds.tumblingMost,
                    maxVal: thresholds.tumblingMax
                )
            }
        }
        .padding(16)
        .wellCard()
    }

    private func stepperButton(systemName: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(ScoreboardTheme.label)
                .frame(width: 34, height: 34)
                .background(ScoreboardTheme.surface2, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func thresholdRow(title: String, maj: Int, most: Int, maxVal: Int) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 10, weight: .bold))
                .tracking(1.1)
                .foregroundStyle(ScoreboardTheme.label3)
            Spacer()
            HStack(spacing: 12) {
                thresholdChip(label: "MAJ", value: maj)
                thresholdChip(label: "MOST", value: most)
                thresholdChip(label: "MAX", value: maxVal, highlight: true)
            }
        }
    }

    private func thresholdChip(label: String, value: Int, highlight: Bool = false) -> some View {
        HStack(spacing: 4) {
            Text(label)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(ScoreboardTheme.label2)
            Text("\(value)")
                .font(ScoreboardTheme.numeral(16, weight: .bold))
                .foregroundStyle(highlight ? ScoreboardTheme.accent : ScoreboardTheme.label)
        }
    }

    private var actionButtons: some View {
        VStack(spacing: 10) {
            Button {
                onSave(name, level, athleteCount)
                if !isOnboarding { dismiss() }
            } label: {
                Text(ctaTitle)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(ScoreboardTheme.accentText)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(ScoreboardTheme.accent, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)

            if let onLoadSample {
                Button {
                    onLoadSample()
                } label: {
                    Text("Or load a Level 4 sample routine to explore")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(ScoreboardTheme.label2)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.top, 4)
    }
}
