//
//  ScoreboardHomeView.swift
//  CheerCenter
//

import CheerRulesKit
import SwiftUI

struct ScoreboardHomeView: View {
    @ObservedObject var store: ScoreboardStore
    @ObservedObject var entitlement: ScoreboardEntitlement

    @State private var editingCategory: ScoreboardCategory?
    @State private var paywallReason: ScoreboardPaywallView.Reason?
    @State private var showTeamSwitcher = false
    @State private var showCreateTeam = false
    @State private var showEditTeam = false
    @State private var showSettings = false
    @State private var exportedPDFURL: URL?

    var body: some View {
        NavigationStack {
            ScrollView {
                if let team = store.selectedTeam, let eval = store.evaluation {
                    VStack(spacing: 14) {
                        topBar(team: team, eval: eval)
                        heroScoreboard(team: team, eval: eval)
                        whatIfStrip(team: team, eval: eval)
                        if team.totalSkillEntries > 0 && !eval.upgrades.isEmpty {
                            upgradesCard(team: team, eval: eval)
                        }
                        categoriesSection(team: team, eval: eval)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 32)
                }
            }
            .background(ScoreboardBackdrop().ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .sheet(item: $editingCategory) { category in
                CategoryBuilderSheet(
                    store: store,
                    entitlement: entitlement,
                    category: category
                )
            }
            .sheet(item: $paywallReason) { reason in
                ScoreboardPaywallView(
                    reason: reason,
                    team: store.selectedTeam,
                    evaluation: store.evaluation,
                    entitlement: entitlement
                )
            }
            .sheet(isPresented: $showTeamSwitcher) {
                teamSwitcherSheet
            }
            .sheet(isPresented: $showCreateTeam) {
                TeamSetupView(mode: .createAdditional) { name, level, count in
                    store.createTeam(name: name, level: level, athleteCount: count)
                }
            }
            .sheet(isPresented: $showEditTeam) {
                if let team = store.selectedTeam {
                    TeamSetupView(mode: .edit(team)) { name, level, count in
                        store.updateTeamMeta(name: name, level: level, athleteCount: count)
                    }
                }
            }
            .sheet(isPresented: $showSettings) {
                ScoreboardSettingsSheet(
                    store: store,
                    entitlement: entitlement,
                    onOpenPaywall: {
                        showSettings = false
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                            paywallReason = .general
                        }
                    },
                    onEditTeam: {
                        showSettings = false
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                            showEditTeam = true
                        }
                    }
                )
            }
            .sheet(
                isPresented: Binding(
                    get: { exportedPDFURL != nil },
                    set: { if !$0 { exportedPDFURL = nil } }
                )
            ) {
                if let url = exportedPDFURL {
                    PDFShareSheet(url: url)
                }
            }
        }
    }

    // MARK: - Top Bar

    private func topBar(team: ScoreboardTeam, eval: ScoreboardEvaluation) -> some View {
        HStack(spacing: 10) {
            Button {
                showTeamSwitcher = true
            } label: {
                HStack(spacing: 8) {
                    Text("L\(team.level)")
                        .font(ScoreboardTheme.numeral(14, weight: .bold))
                        .foregroundStyle(ScoreboardTheme.accentText)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(ScoreboardTheme.accent, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                    Text(team.name)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(ScoreboardTheme.label)
                        .lineLimit(1)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(ScoreboardTheme.label2)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .wellCard(cornerRadius: 12)
            }
            .buttonStyle(.plain)

            Spacer()

            Button {
                if entitlement.isPro {
                    exportedPDFURL = ScoresheetPDFExporter.export(team: team, evaluation: eval)
                } else {
                    paywallReason = .pdfExport
                }
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: entitlement.isPro ? "square.and.arrow.up" : "lock.fill")
                        .font(.system(size: 12, weight: .bold))
                    Text("PDF")
                        .font(.system(size: 12, weight: .bold))
                }
                .foregroundStyle(entitlement.isPro ? ScoreboardTheme.label : ScoreboardTheme.accent)
                .padding(.horizontal, 11)
                .padding(.vertical, 9)
                .wellCard(cornerRadius: 12)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Export Scoresheet PDF")

            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(ScoreboardTheme.label2)
                    .frame(width: 36, height: 36)
                    .wellCard(cornerRadius: 12)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Settings")
        }
    }

    // MARK: - Hero Scoreboard

    private func heroScoreboard(team: ScoreboardTeam, eval: ScoreboardEvaluation) -> some View {
        let hasSkills = team.totalSkillEntries > 0
        let scoreColor = ScoreboardTheme.scoreColor(percentage: eval.percentage, hasSkills: hasSkills)

        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    ScoreboardTheme.kicker("PROJECTED DIFFICULTY SCORE")
                    HStack(alignment: .lastTextBaseline, spacing: 6) {
                        Text(String(format: "%.1f", eval.totalScore))
                            .font(ScoreboardTheme.numeral(62, weight: .heavy))
                            .foregroundStyle(scoreColor)
                            .contentTransition(.numericText(value: eval.totalScore))
                            .animation(.spring(duration: 0.3), value: eval.totalScore)
                        Text(String(format: "/ %.1f", eval.maxPossibleScore))
                            .font(ScoreboardTheme.numeral(26, weight: .semibold))
                            .foregroundStyle(ScoreboardTheme.label2)
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 6) {
                    if hasSkills {
                        Text(String(format: "%.0f%%", eval.percentage))
                            .font(ScoreboardTheme.numeral(26, weight: .bold))
                            .foregroundStyle(ScoreboardTheme.label)
                            .contentTransition(.numericText(value: eval.percentage))
                        if eval.pointsLeftOnTable >= 0.05 {
                            Text(String(format: "+%.1f AVAILABLE", eval.pointsLeftOnTable))
                                .font(.system(size: 10, weight: .heavy))
                                .tracking(0.8)
                                .foregroundStyle(ScoreboardTheme.amber)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(
                                    ScoreboardTheme.amber.opacity(0.14),
                                    in: Capsule()
                                )
                        } else {
                            Text("MAXED OUT")
                                .font(.system(size: 10, weight: .heavy))
                                .tracking(0.8)
                                .foregroundStyle(ScoreboardTheme.accentText)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(ScoreboardTheme.accent, in: Capsule())
                        }
                    } else {
                        Text("0 SKILLS")
                            .font(.system(size: 10, weight: .heavy))
                            .tracking(0.8)
                            .foregroundStyle(ScoreboardTheme.label2)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(ScoreboardTheme.surface2, in: Capsule())
                    }
                }
            }

            // Progress bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(ScoreboardTheme.fill)
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(scoreColor)
                        .frame(width: max(0, geo.size.width * min(eval.percentage / 100.0, 1.0)))
                        .animation(.spring(duration: 0.35), value: eval.percentage)
                }
            }
            .frame(height: 8)

            // Live threshold matrix
            HStack(spacing: 10) {
                thresholdPill(
                    title: "BLDG GROUPS",
                    values: "\(eval.thresholds.buildingMajority) / \(eval.thresholds.buildingMost) / \(eval.thresholds.buildingMax)"
                )
                thresholdPill(
                    title: "TUMB ATHLETES",
                    values: "\(eval.thresholds.tumblingMajority) / \(eval.thresholds.tumblingMost) / \(eval.thresholds.tumblingMax)"
                )
            }
        }
        .padding(18)
        .wellCard(cornerRadius: 18)
    }

    private func thresholdPill(title: String, values: String) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 9, weight: .bold))
                    .tracking(1.1)
                    .foregroundStyle(ScoreboardTheme.label3)
                Text("MAJ · MOST · MAX")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(ScoreboardTheme.label2)
            }
            Spacer()
            Text(values)
                .font(ScoreboardTheme.numeral(17, weight: .bold))
                .foregroundStyle(ScoreboardTheme.label)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(ScoreboardTheme.surface2, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    // MARK: - Injury / Size What-If Strip

    private func whatIfStrip(team: ScoreboardTeam, eval: ScoreboardEvaluation) -> some View {
        let activeSize = store.simulatedAthleteCount ?? team.athleteCount
        let diffFromRoster = activeSize - team.athleteCount
        let baselineScore = store.baselineEvaluation?.totalScore ?? eval.totalScore
        let scoreDelta = eval.totalScore - baselineScore

        return HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(store.isSimulatingSize ? "WHAT-IF SIMULATOR" : "FLOOR SIZE")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.2)
                        .foregroundStyle(store.isSimulatingSize ? ScoreboardTheme.amber : ScoreboardTheme.label2)
                    if !entitlement.isPro {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(ScoreboardTheme.accent)
                    }
                }
                if store.isSimulatingSize {
                    let sign = diffFromRoster > 0 ? "+" : ""
                    let scoreText = abs(scoreDelta) < 0.05
                        ? "No score impact"
                        : String(format: "%@%.1f pts vs roster", scoreDelta > 0 ? "+" : "", scoreDelta)
                    Text("\(activeSize) athletes (\(sign)\(diffFromRoster)) · \(scoreText)")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(scoreDelta < -0.05 ? ScoreboardTheme.coral : ScoreboardTheme.amber)
                } else {
                    Text("\(team.athleteCount) athletes · test an injury or roster drop")
                        .font(.system(size: 12))
                        .foregroundStyle(ScoreboardTheme.label2)
                }
            }

            Spacer()

            if store.isSimulatingSize {
                Button("Reset") {
                    store.simulatedAthleteCount = nil
                }
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(ScoreboardTheme.label)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(ScoreboardTheme.surface2, in: Capsule())
                .buttonStyle(.plain)
            }

            HStack(spacing: 6) {
                sizeAdjustButton(systemName: "minus") {
                    if entitlement.isPro {
                        store.simulatedAthleteCount = max(5, activeSize - 1)
                    } else {
                        paywallReason = .whatIf
                    }
                }
                sizeAdjustButton(systemName: "plus") {
                    if entitlement.isPro {
                        store.simulatedAthleteCount = min(38, activeSize + 1)
                    } else {
                        paywallReason = .whatIf
                    }
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .wellCard(cornerRadius: 14)
    }

    private func sizeAdjustButton(systemName: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(ScoreboardTheme.label)
                .frame(width: 32, height: 32)
                .background(ScoreboardTheme.surface2, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Investment-First Upgrades Card

    private func upgradesCard(team: ScoreboardTeam, eval: ScoreboardEvaluation) -> some View {
        let missingCategories = Set(eval.upgrades.map(\.category)).count

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    ScoreboardTheme.kicker("POINTS LEFT ON THE TABLE")
                    Text(
                        String(
                            format: "+%.1f pts across %d categor%@",
                            eval.pointsLeftOnTable,
                            missingCategories,
                            missingCategories == 1 ? "y" : "ies"
                        )
                    )
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(ScoreboardTheme.label)
                }
                Spacer()
                if !entitlement.isPro {
                    Label("PRO", systemImage: "lock.fill")
                        .font(.system(size: 10, weight: .heavy))
                        .tracking(1.0)
                        .foregroundStyle(ScoreboardTheme.accentText)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(ScoreboardTheme.accent, in: Capsule())
                }
            }

            if entitlement.isPro {
                VStack(spacing: 8) {
                    ForEach(eval.upgrades.prefix(5)) { upgrade in
                        Button {
                            editingCategory = upgrade.category
                        } label: {
                            HStack(alignment: .top, spacing: 10) {
                                Text(String(format: "+%.1f", upgrade.potentialGain))
                                    .font(ScoreboardTheme.numeral(18, weight: .heavy))
                                    .foregroundStyle(ScoreboardTheme.accentText)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(ScoreboardTheme.accent, in: RoundedRectangle(cornerRadius: 7, style: .continuous))

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(upgrade.title)
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(ScoreboardTheme.label)
                                        .multilineTextAlignment(.leading)
                                    Text(upgrade.detail)
                                        .font(.system(size: 12))
                                        .foregroundStyle(ScoreboardTheme.label2)
                                        .multilineTextAlignment(.leading)
                                }
                                Spacer(minLength: 0)
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(ScoreboardTheme.label3)
                                    .padding(.top, 4)
                            }
                            .padding(11)
                            .background(ScoreboardTheme.surface2, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            } else {
                // Investment-first preview: real point gains visible, exact fixes locked
                VStack(spacing: 8) {
                    ForEach(eval.upgrades.prefix(3)) { upgrade in
                        HStack(spacing: 10) {
                            Text(String(format: "+%.1f", upgrade.potentialGain))
                                .font(ScoreboardTheme.numeral(18, weight: .heavy))
                                .foregroundStyle(ScoreboardTheme.accentText)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(ScoreboardTheme.accent, in: RoundedRectangle(cornerRadius: 7, style: .continuous))

                            VStack(alignment: .leading, spacing: 2) {
                                Text(upgrade.category.displayName.uppercased())
                                    .font(.system(size: 10, weight: .bold))
                                    .tracking(1.1)
                                    .foregroundStyle(ScoreboardTheme.categoryColor(upgrade.category))
                                Text(upgrade.title)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(ScoreboardTheme.label)
                                    .redacted(reason: .placeholder)
                                    .blur(radius: 3.5)
                            }
                            Spacer()
                            Image(systemName: "lock.fill")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(ScoreboardTheme.label3)
                        }
                        .padding(11)
                        .background(ScoreboardTheme.surface2, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                    }

                    Button {
                        paywallReason = .upgrades
                    } label: {
                        HStack {
                            Text(
                                String(
                                    format: "Unlock %@'s +%.1f pt Playbook — %@",
                                    team.name,
                                    eval.pointsLeftOnTable,
                                    entitlement.displayPrice
                                )
                            )
                            .font(.system(size: 15, weight: .bold))
                            Spacer()
                            Image(systemName: "arrow.right")
                                .font(.system(size: 14, weight: .bold))
                        }
                        .foregroundStyle(ScoreboardTheme.accentText)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                        .background(ScoreboardTheme.accent, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 4)
                }
            }
        }
        .padding(16)
        .wellCard(cornerRadius: 18)
    }

    // MARK: - Category Cards

    private func categoriesSection(team: ScoreboardTeam, eval: ScoreboardEvaluation) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                ScoreboardTheme.kicker("ROUTINE BUILDER · TAP A CATEGORY")
                Spacer()
                Text("\(team.totalSkillEntries) skills")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(ScoreboardTheme.label2)
            }
            .padding(.horizontal, 4)

            ForEach(eval.categories) { catEval in
                categoryCard(catEval: catEval)
            }
        }
    }

    private func categoryCard(catEval: CategoryEvaluation) -> some View {
        let color = ScoreboardTheme.categoryColor(catEval.category)
        let hasSkills = catEval.skillCount > 0

        return Button {
            editingCategory = catEval.category
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    Image(systemName: ScoreboardTheme.categoryIcon(catEval.category))
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(color)
                        .frame(width: 34, height: 34)
                        .background(color.opacity(0.16), in: RoundedRectangle(cornerRadius: 9, style: .continuous))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(catEval.category.displayName)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(ScoreboardTheme.label)
                        Text(
                            hasSkills
                                ? "\(catEval.skillCount) \(catEval.category == .jumps ? "jumps" : (catEval.skillCount == 1 ? "skill" : "skills"))"
                                : "Tap to add skills"
                        )
                        .font(.system(size: 12))
                        .foregroundStyle(hasSkills ? ScoreboardTheme.label2 : ScoreboardTheme.accent)
                    }

                    Spacer()

                    HStack(alignment: .lastTextBaseline, spacing: 3) {
                        Text(String(format: "%.1f", catEval.score.total))
                            .font(ScoreboardTheme.numeral(28, weight: .heavy))
                            .foregroundStyle(
                                ScoreboardTheme.scoreColor(
                                    percentage: catEval.score.percentage,
                                    hasSkills: hasSkills
                                )
                            )
                            .contentTransition(.numericText(value: catEval.score.total))
                        Text(String(format: "/ %.1f", catEval.score.maxTotal))
                            .font(ScoreboardTheme.numeral(15, weight: .semibold))
                            .foregroundStyle(ScoreboardTheme.label3)
                    }

                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(ScoreboardTheme.label3)
                }

                // Category bar
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .fill(ScoreboardTheme.fill)
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .fill(hasSkills ? color : ScoreboardTheme.fill)
                            .frame(width: max(0, geo.size.width * min(catEval.score.percentage / 100.0, 1.0)))
                            .animation(.spring(duration: 0.3), value: catEval.score.percentage)
                    }
                }
                .frame(height: 5)

                // Sub-metrics or next move
                if hasSkills {
                    HStack(spacing: 8) {
                        if catEval.showsExtendedMetrics {
                            if entitlement.isPro {
                                metricChip("DIFF", value: catEval.score.difficulty, maxVal: catEval.score.maxDifficulty)
                                metricChip("DoD", value: catEval.score.degreeOfDifficulty, maxVal: catEval.score.maxDegreeOfDifficulty)
                                if catEval.score.maxParticipationBonusPossible > 0 {
                                    metricChip("MP", value: catEval.score.maxParticipationBonus, maxVal: catEval.score.maxParticipationBonusPossible)
                                }
                            } else {
                                HStack(spacing: 4) {
                                    Image(systemName: "lock.fill")
                                        .font(.system(size: 9))
                                    Text("DIFF · DoD\(catEval.score.maxParticipationBonusPossible > 0 ? " · MP" : "") breakdown in Pro")
                                        .font(.system(size: 11, weight: .medium))
                                }
                                .foregroundStyle(ScoreboardTheme.label3)
                            }
                        }

                        Spacer()

                        if catEval.isMaxed {
                            Text("MAXED")
                                .font(.system(size: 10, weight: .heavy))
                                .tracking(0.8)
                                .foregroundStyle(ScoreboardTheme.accent)
                        } else if let top = catEval.topUpgrade {
                            Text(String(format: "+%.1f left", top.potentialGain))
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(ScoreboardTheme.amber)
                        }
                    }
                }
            }
            .padding(14)
            .wellCard(cornerRadius: 15)
        }
        .buttonStyle(.plain)
    }

    private func metricChip(_ label: String, value: Double, maxVal: Double) -> some View {
        HStack(spacing: 3) {
            Text(label)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(ScoreboardTheme.label3)
            Text(String(format: "%.1f/%.1f", value, maxVal))
                .font(ScoreboardTheme.numeral(12, weight: .bold))
                .foregroundStyle(value >= maxVal - 0.01 ? ScoreboardTheme.accent : ScoreboardTheme.label2)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(ScoreboardTheme.surface2, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
    }

    // MARK: - Team Switcher Sheet

    private var teamSwitcherSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(store.teams) { team in
                        let isSelected = team.id == store.selectedTeam?.id
                        let eval = ScoreboardEvaluator.evaluate(team: team)
                        HStack(spacing: 12) {
                            Button {
                                store.selectTeam(team)
                                showTeamSwitcher = false
                            } label: {
                                HStack {
                                    Text("L\(team.level)")
                                        .font(ScoreboardTheme.numeral(15, weight: .bold))
                                        .foregroundStyle(isSelected ? ScoreboardTheme.accentText : ScoreboardTheme.label)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 5)
                                        .background(
                                            isSelected ? ScoreboardTheme.accent : ScoreboardTheme.surface2,
                                            in: RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        )
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(team.name)
                                            .font(.system(size: 15, weight: .bold))
                                            .foregroundStyle(ScoreboardTheme.label)
                                        Text("\(team.athleteCount) athletes · \(team.totalSkillEntries) skills")
                                            .font(.system(size: 12))
                                            .foregroundStyle(ScoreboardTheme.label2)
                                    }
                                    Spacer()
                                    Text(String(format: "%.1f", eval.totalScore))
                                        .font(ScoreboardTheme.numeral(22, weight: .heavy))
                                        .foregroundStyle(ScoreboardTheme.label)
                                }
                            }
                            .buttonStyle(.plain)

                            if store.teams.count > 1 {
                                Button(role: .destructive) {
                                    store.deleteTeam(team)
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.system(size: 13))
                                        .foregroundStyle(ScoreboardTheme.coral)
                                        .frame(width: 32, height: 32)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(14)
                        .wellCard(cornerRadius: 14)
                    }

                    HStack(spacing: 10) {
                        Button {
                            showTeamSwitcher = false
                            if entitlement.isPro {
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                                    showCreateTeam = true
                                }
                            } else {
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                                    paywallReason = .multipleTeams
                                }
                            }
                        } label: {
                            Label(
                                entitlement.isPro ? "Add Team" : "Add Team (Pro)",
                                systemImage: entitlement.isPro ? "plus" : "lock.fill"
                            )
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(ScoreboardTheme.accentText)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(ScoreboardTheme.accent, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)

                        Button {
                            showTeamSwitcher = false
                            if entitlement.isPro {
                                _ = store.duplicateSelectedTeam()
                            } else {
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                                    paywallReason = .multipleTeams
                                }
                            }
                        } label: {
                            Label("Duplicate", systemImage: "doc.on.doc")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(ScoreboardTheme.label)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(ScoreboardTheme.surface2, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.top, 4)
                }
                .padding(16)
            }
            .background(ScoreboardBackdrop().ignoresSafeArea())
            .navigationTitle("Your Teams")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { showTeamSwitcher = false }
                        .fontWeight(.bold)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
