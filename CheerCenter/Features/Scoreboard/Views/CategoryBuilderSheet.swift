//
//  CategoryBuilderSheet.swift
//  CheerCenter
//

import CheerRulesKit
import SwiftUI

struct CategoryBuilderSheet: View {
    @ObservedObject var store: ScoreboardStore
    @ObservedObject var entitlement: ScoreboardEntitlement
    let category: ScoreboardCategory

    @Environment(\.dismiss) private var dismiss
    @State private var catalogSkills: [OfficialSkill] = []
    @State private var searchText = ""
    @State private var selectedTierFilter: SkillTier?
    @State private var customSkillName = ""
    @State private var customSkillTier: SkillTier = .level
    @State private var showCustomInput = false

    private var team: ScoreboardTeam? { store.selectedTeam }
    private var evaluation: ScoreboardEvaluation? { store.evaluation }
    private var categoryEval: CategoryEvaluation? { evaluation?.category(category) }

    private var thresholds: TeamThresholds {
        evaluation?.thresholds ?? TeamThresholds.forTeamSize(team?.athleteCount ?? 18)
    }

    private var filteredCatalog: [OfficialSkill] {
        catalogSkills.filter { skill in
            let matchesTier: Bool
            if let filter = selectedTierFilter {
                matchesTier = SkillTier.from(difficulty: skill.difficulty) == filter
            } else {
                matchesTier = true
            }
            let matchesSearch = searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                || skill.name.localizedCaseInsensitiveContains(searchText)
            return matchesTier && matchesSearch
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                pinnedHeader
                ScrollView {
                    if category == .jumps {
                        jumpsBuilderBody
                            .padding(16)
                    } else {
                        standardBuilderBody
                            .padding(16)
                    }
                }
            }
            .background(ScoreboardBackdrop().ignoresSafeArea())
            .navigationTitle(category.displayName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .fontWeight(.bold)
                        .foregroundStyle(ScoreboardTheme.accent)
                }
            }
            .task(id: team?.level) {
                await loadCatalog()
            }
        }
    }

    // MARK: - Pinned Live Category Header

    private var pinnedHeader: some View {
        let score = categoryEval?.score
        let maj = thresholds.majority(for: category)
        let most = thresholds.most(for: category)
        let maxVal = thresholds.maxCount(for: category)
        let unit = thresholds.unitLabel(for: category)

        return VStack(spacing: 10) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    ScoreboardTheme.kicker("\(category.displayName) LIVE SCORE")
                    HStack(alignment: .lastTextBaseline, spacing: 4) {
                        Text(String(format: "%.1f", score?.total ?? 0))
                            .font(ScoreboardTheme.numeral(36, weight: .heavy))
                            .foregroundStyle(ScoreboardTheme.accent)
                            .contentTransition(.numericText(value: score?.total ?? 0))
                            .animation(.spring(duration: 0.25), value: score?.total ?? 0)
                        Text(String(format: "/ %.1f", score?.maxTotal ?? 0))
                            .font(ScoreboardTheme.numeral(18, weight: .semibold))
                            .foregroundStyle(ScoreboardTheme.label2)
                    }
                }
                Spacer()
                if let total = evaluation {
                    VStack(alignment: .trailing, spacing: 2) {
                        ScoreboardTheme.kicker("ROUTINE TOTAL")
                        Text(String(format: "%.1f / %.1f", total.totalScore, total.maxPossibleScore))
                            .font(ScoreboardTheme.numeral(22, weight: .bold))
                            .foregroundStyle(ScoreboardTheme.label)
                            .contentTransition(.numericText(value: total.totalScore))
                    }
                }
            }

            HStack {
                Text("L\(team?.level ?? 4) · \(thresholds.athleteCount) athletes")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(ScoreboardTheme.label2)
                Spacer()
                Text("MAJ \(maj) · MOST \(most) · MAX \(maxVal) \(unit)")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(ScoreboardTheme.label)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(ScoreboardTheme.surface2, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(ScoreboardTheme.well)
        .overlay(alignment: .bottom) {
            Divider().overlay(ScoreboardTheme.separator)
        }
    }

    // MARK: - Standard Category Builder

    private var standardBuilderBody: some View {
        let added = team?.skills(in: category) ?? []

        return VStack(alignment: .leading, spacing: 18) {
            // In Your Routine
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    ScoreboardTheme.kicker("IN YOUR ROUTINE (\(added.count))")
                    Spacer()
                    if let hint = categoryEval?.topUpgrade, entitlement.isPro {
                        Text(String(format: "+%.1f available", hint.potentialGain))
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(ScoreboardTheme.amber)
                    }
                }

                if added.isEmpty {
                    Text("Tap skills below from the Level \(team?.level ?? 4) rubric to add them. Counts default to \(category == .tosses ? "MAJORITY" : "MOST") so your score updates immediately.")
                        .font(.system(size: 13))
                        .foregroundStyle(ScoreboardTheme.label2)
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .wellCard(cornerRadius: 12)
                } else {
                    ForEach(added) { entry in
                        addedSkillRow(entry)
                    }
                }
            }

            // Custom Skill Quick Add
            VStack(alignment: .leading, spacing: 10) {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        showCustomInput.toggle()
                    }
                } label: {
                    HStack {
                        Label("Add Custom Skill", systemImage: showCustomInput ? "chevron.down" : "plus.circle.fill")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(ScoreboardTheme.accent)
                        Spacer()
                    }
                }
                .buttonStyle(.plain)

                if showCustomInput {
                    VStack(spacing: 10) {
                        TextField("Skill name...", text: $customSkillName)
                            .font(.system(size: 15))
                            .foregroundStyle(ScoreboardTheme.label)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(ScoreboardTheme.surface2, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                        HStack(spacing: 8) {
                            ForEach(SkillTier.allCases, id: \.self) { tier in
                                let selected = customSkillTier == tier
                                Button {
                                    customSkillTier = tier
                                } label: {
                                    Text(tier.rawValue)
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundStyle(selected ? ScoreboardTheme.accentText : ScoreboardTheme.label2)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 8)
                                        .background(
                                            selected ? ScoreboardTheme.tierColor(tier) : ScoreboardTheme.surface2,
                                            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        Button {
                            let trimmed = customSkillName.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !trimmed.isEmpty else { return }
                            store.addSkill(name: trimmed, category: category, tier: customSkillTier)
                            customSkillName = ""
                            showCustomInput = false
                        } label: {
                            Text("Add to Routine")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(ScoreboardTheme.accentText)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                                .background(ScoreboardTheme.accent, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(12)
                    .wellCard(cornerRadius: 12)
                }
            }

            // Official Catalog
            VStack(alignment: .leading, spacing: 10) {
                ScoreboardTheme.kicker("LEVEL \(team?.level ?? 4) RUBRIC CATALOG")

                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 13))
                        .foregroundStyle(ScoreboardTheme.label3)
                    TextField("Search \(category.displayName.lowercased())...", text: $searchText)
                        .font(.system(size: 14))
                        .foregroundStyle(ScoreboardTheme.label)
                    if !searchText.isEmpty {
                        Button { searchText = "" } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(ScoreboardTheme.label3)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(ScoreboardTheme.well, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(ScoreboardTheme.separator, lineWidth: 1)
                )

                // Tier filter pills
                HStack(spacing: 8) {
                    tierFilterChip(label: "All", tier: nil)
                    tierFilterChip(label: "Elite", tier: .elite)
                    tierFilterChip(label: "Advanced", tier: .advanced)
                    tierFilterChip(label: "Level", tier: .level)
                }

                if filteredCatalog.isEmpty {
                    Text("No matching skills found. Try clearing the filter or add a custom skill above.")
                        .font(.system(size: 13))
                        .foregroundStyle(ScoreboardTheme.label2)
                        .padding(.vertical, 12)
                } else {
                    LazyVStack(spacing: 8) {
                        ForEach(filteredCatalog) { skill in
                            catalogSkillRow(skill)
                        }
                    }
                }
            }
        }
    }

    private func addedSkillRow(_ entry: RoutineSkillEntry) -> some View {
        let maj = thresholds.majority(for: category)
        let most = thresholds.most(for: category)
        let maxVal = thresholds.maxCount(for: category)
        let unit = thresholds.unitLabel(for: category, plural: entry.count != 1)
        let upperBound = category.isGroupBased ? 10 : thresholds.athleteCount

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(entry.name)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(ScoreboardTheme.label)
                    tierBadge(entry.tier)
                }
                Spacer()
                Button {
                    store.removeSkill(id: entry.id)
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(ScoreboardTheme.label3)
                        .frame(width: 28, height: 28)
                        .background(ScoreboardTheme.surface2, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Remove \(entry.name)")
            }

            // Quick MAJ / MOST / MAX presets + stepper
            HStack(spacing: 6) {
                presetButton(label: "MAJ \(maj)", active: entry.count == maj) {
                    var updated = entry
                    updated.count = maj
                    store.updateSkill(updated)
                }
                presetButton(label: "MOST \(most)", active: entry.count == most) {
                    var updated = entry
                    updated.count = most
                    store.updateSkill(updated)
                }
                if category != .tosses {
                    presetButton(label: "MAX \(maxVal)", active: entry.count == maxVal) {
                        var updated = entry
                        updated.count = maxVal
                        store.updateSkill(updated)
                    }
                }

                Spacer()

                HStack(spacing: 8) {
                    miniStepButton(systemName: "minus") {
                        var updated = entry
                        updated.count = max(1, updated.count - 1)
                        store.updateSkill(updated)
                    }
                    Text("\(entry.count) \(unit)")
                        .font(ScoreboardTheme.numeral(14, weight: .bold))
                        .foregroundStyle(ScoreboardTheme.label)
                        .frame(minWidth: 58)
                    miniStepButton(systemName: "plus") {
                        var updated = entry
                        updated.count = min(upperBound, updated.count + 1)
                        store.updateSkill(updated)
                    }
                }
            }

            if category == .tosses {
                Toggle(
                    isOn: Binding(
                        get: { entry.tossInSameSection },
                        set: { newVal in
                            var updated = entry
                            updated.tossInSameSection = newVal
                            store.updateSkill(updated)
                        }
                    )
                ) {
                    Text("Performed in same toss section (2.0 vs 1.5)")
                        .font(.system(size: 12))
                        .foregroundStyle(ScoreboardTheme.label2)
                }
                .tint(ScoreboardTheme.accent)
            }
        }
        .padding(12)
        .wellCard(cornerRadius: 13)
    }

    private func presetButton(label: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 10, weight: .heavy))
                .foregroundStyle(active ? ScoreboardTheme.accentText : ScoreboardTheme.label2)
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .background(
                    active ? ScoreboardTheme.accent : ScoreboardTheme.surface2,
                    in: RoundedRectangle(cornerRadius: 7, style: .continuous)
                )
        }
        .buttonStyle(.plain)
    }

    private func miniStepButton(systemName: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(ScoreboardTheme.label)
                .frame(width: 26, height: 26)
                .background(ScoreboardTheme.surface2, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func tierFilterChip(label: String, tier: SkillTier?) -> some View {
        let selected = selectedTierFilter == tier
        return Button {
            selectedTierFilter = tier
        } label: {
            Text(label)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(selected ? ScoreboardTheme.accentText : ScoreboardTheme.label2)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(
                    selected ? ScoreboardTheme.accent : ScoreboardTheme.surface2,
                    in: Capsule()
                )
        }
        .buttonStyle(.plain)
    }

    private func catalogSkillRow(_ skill: OfficialSkill) -> some View {
        let tier = SkillTier.from(difficulty: skill.difficulty)
        let alreadyAdded = team?.skills(in: category).contains(where: {
            $0.name.caseInsensitiveCompare(skill.name) == .orderedSame
        }) ?? false

        return Button {
            store.addSkill(name: skill.name, category: category, tier: tier)
        } label: {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(skill.name)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(ScoreboardTheme.label)
                        .multilineTextAlignment(.leading)
                    HStack(spacing: 6) {
                        tierBadge(tier)
                        Text(skill.category)
                            .font(.system(size: 11))
                            .foregroundStyle(ScoreboardTheme.label3)
                            .lineLimit(1)
                    }
                }
                Spacer()
                Image(systemName: alreadyAdded ? "checkmark.circle.fill" : "plus.circle.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(alreadyAdded ? ScoreboardTheme.accent : ScoreboardTheme.label2)
            }
            .padding(12)
            .wellCard(cornerRadius: 12)
        }
        .buttonStyle(.plain)
    }

    private func tierBadge(_ tier: SkillTier) -> some View {
        let color = ScoreboardTheme.tierColor(tier)
        return Text(tier.rawValue.uppercased())
            .font(.system(size: 9, weight: .heavy))
            .tracking(0.8)
            .foregroundStyle(color)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color.opacity(0.15), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
    }

    // MARK: - Jumps Block Builder

    private var jumpsBuilderBody: some View {
        let block = team?.jumpBlock ?? JumpBlockConfiguration()
        return VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 10) {
                ScoreboardTheme.kicker("JUMP BLOCK STRUCTURE")
                ForEach(JumpBlockType.allCases, id: \.self) { blockType in
                    let selected = block.blockType == blockType
                    Button {
                        var updated = block
                        updated.blockType = blockType
                        if blockType == .doubleOnly {
                            updated.jump3 = nil
                        } else if updated.jump3 == nil || updated.jump3?.isEmpty == true {
                            updated.jump3 = "Pike Jump"
                        }
                        if updated.jump1.isEmpty { updated.jump1 = "Toe Touch" }
                        if updated.jump2.isEmpty { updated.jump2 = "Toe Touch" }
                        store.updateJumpBlock(updated)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(blockType.rawValue)
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundStyle(ScoreboardTheme.label)
                                Text(blockType.description)
                                    .font(.system(size: 12))
                                    .foregroundStyle(ScoreboardTheme.label2)
                            }
                            Spacer()
                            Text(String(format: "up to %.1f", blockType.maxPossibleScore))
                                .font(ScoreboardTheme.numeral(16, weight: .bold))
                                .foregroundStyle(selected ? ScoreboardTheme.accent : ScoreboardTheme.label2)
                            Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(selected ? ScoreboardTheme.accent : ScoreboardTheme.label3)
                        }
                        .padding(14)
                        .wellCard(cornerRadius: 13)
                    }
                    .buttonStyle(.plain)
                }
            }

            VStack(alignment: .leading, spacing: 12) {
                ScoreboardTheme.kicker("SELECT JUMPS (BY MAX: \(thresholds.tumblingMax) ATHLETES)")

                jumpPickerRow(title: "Jump 1", selection: block.jump1) { choice in
                    var updated = block
                    updated.jump1 = choice
                    store.updateJumpBlock(updated)
                }
                jumpPickerRow(title: "Jump 2", selection: block.jump2) { choice in
                    var updated = block
                    updated.jump2 = choice
                    store.updateJumpBlock(updated)
                }
                if block.blockType != .doubleOnly {
                    jumpPickerRow(title: "Jump 3", selection: block.jump3 ?? "") { choice in
                        var updated = block
                        updated.jump3 = choice
                        store.updateJumpBlock(updated)
                    }
                }

                if let warning = block.warningMessage {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(ScoreboardTheme.amber)
                        Text(warning)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(ScoreboardTheme.amber)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(ScoreboardTheme.amber.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                } else if block.isComplete && block.hasVariety && block.blockType != .doubleOnly {
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.seal.fill")
                            .foregroundStyle(ScoreboardTheme.accent)
                        Text("Variety met (\(block.uniqueJumpTypes) jump types) — Maxed at 2.0!")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(ScoreboardTheme.accent)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(ScoreboardTheme.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
            }
        }
    }

    private func jumpPickerRow(
        title: String,
        selection: String,
        onSelect: @escaping (String) -> Void
    ) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(ScoreboardTheme.label)
            Spacer()
            Menu {
                ForEach(JumpOptions.standardJumps, id: \.self) { jump in
                    Button(jump) { onSelect(jump) }
                }
            } label: {
                HStack(spacing: 6) {
                    Text(selection.isEmpty ? "Pick jump" : selection)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(selection.isEmpty ? ScoreboardTheme.accent : ScoreboardTheme.label)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 11))
                        .foregroundStyle(ScoreboardTheme.label2)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(ScoreboardTheme.surface2, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            }
        }
        .padding(12)
        .wellCard(cornerRadius: 12)
    }

    // MARK: - Catalog Loading

    private func loadCatalog() async {
        guard category != .jumps else { return }
        let level = team?.level ?? 4
        let allForLevel = await OfficialSkillsData.shared.getSkillsForLevel(level)

        let matched = allForLevel.filter { skill in
            switch category {
            case .stunts:
                return skill.category.localizedCaseInsensitiveContains("stunt")
                    || (skill.tags.contains(.stunt) && !skill.tags.contains(.toss))
            case .pyramid:
                return skill.category.localizedCaseInsensitiveContains("pyramid")
                    || skill.category.localizedCaseInsensitiveContains("stunt")
                    || skill.tags.contains(.stunt)
            case .tosses:
                return skill.category.localizedCaseInsensitiveContains("toss")
                    || skill.tags.contains(.toss)
            case .standingTumbling:
                return skill.category.localizedCaseInsensitiveContains("standing")
                    || (skill.tags.contains(.standing) && skill.tags.contains(.tumbling))
            case .runningTumbling:
                return skill.category.localizedCaseInsensitiveContains("running")
                    || (skill.tags.contains(.running) && skill.tags.contains(.tumbling))
            case .jumps:
                return false
            }
        }

        // Prioritize Elite -> Advanced -> Level so the most valuable upgrades sit at the top
        let sorted = matched.sorted { lhs, rhs in
            let lRank = tierSortRank(SkillTier.from(difficulty: lhs.difficulty))
            let rRank = tierSortRank(SkillTier.from(difficulty: rhs.difficulty))
            if lRank != rRank { return lRank < rRank }
            return lhs.name < rhs.name
        }

        if category == .pyramid {
            let pyramidPresets: [OfficialSkill] = [
                OfficialSkill(
                    name: "Braced flip to extended stunt",
                    difficulty: "Elite Level Appropriate",
                    isSequence: false,
                    category: "Pyramid",
                    level: level
                ),
                OfficialSkill(
                    name: "Braced release to extended 1-leg stunt",
                    difficulty: "Elite Level Appropriate",
                    isSequence: false,
                    category: "Pyramid",
                    level: level
                ),
                OfficialSkill(
                    name: "Connected tic-toc structure",
                    difficulty: "Advanced Level Appropriate",
                    isSequence: false,
                    category: "Pyramid",
                    level: level
                ),
                OfficialSkill(
                    name: "Braced inversion to extended stunt",
                    difficulty: "Level Appropriate",
                    isSequence: false,
                    category: "Pyramid",
                    level: level
                ),
            ]
            catalogSkills = pyramidPresets + sorted
        } else {
            catalogSkills = sorted
        }
    }

    private func tierSortRank(_ tier: SkillTier) -> Int {
        switch tier {
        case .elite: return 0
        case .advanced: return 1
        case .level: return 2
        }
    }
}
