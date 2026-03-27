import SwiftUI

struct RoutineDifficultySnapshot: Identifiable {
    struct Skill: Identifiable {
        let id = UUID()
        let name: String
        let detail: String?
    }

    struct ParticipationSummary {
        let requirement: String
        let highlightedSkill: String?
    }

    let id: UUID
    let type: RoutineDifficultyCategoryType
    let title: String
    let overview: String
    let completionLabel: String
    let completionProgress: Double
    let skills: [Skill]
    let participationSummary: ParticipationSummary?
    let notes: String?

    init(plan: RoutineDifficultyCategoryPlan) {
        id = plan.id
        type = plan.type
        title = plan.type.displayName
        overview = plan.overview
        notes = plan.notes.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty

        let skillResult = RoutineDifficultySnapshot.processSkills(from: plan)
        completionLabel = skillResult.label
        completionProgress = skillResult.progress
        skills = skillResult.skills

        if let driver = plan.participationDriver {
            let requirementText =
                "\(driver.selectedRequirement.displayName) · \(driver.selectedRequirement.detail)"
            let highlightedSkill = driver.skillName.trimmingCharacters(in: .whitespacesAndNewlines)
                .nilIfEmpty
            participationSummary = ParticipationSummary(
                requirement: requirementText, highlightedSkill: highlightedSkill)
        } else {
            participationSummary = nil
        }
    }

    private static func processSkills(from plan: RoutineDifficultyCategoryPlan) -> (
        skills: [Skill], progress: Double, label: String
    ) {
        if !plan.skillGroups.isEmpty {
            let total = plan.skillGroups.count
            let entries: [Skill] = plan.skillGroups.enumerated().compactMap { index, entry in
                let displayName = entry.skillName.trimmingCharacters(in: .whitespacesAndNewlines)
                let hasName = !displayName.isEmpty
                let hasCount = entry.participantCount > 0
                guard hasName || hasCount else { return nil }

                // For stunt/toss/pyramid categories, participantCount represents group count
                // For tumbling/jump categories, participantCount represents athlete count
                // The descriptiveUnitsLabel provides the correct label: "stunt groups" or "athletes"
                let detail =
                    hasCount
                    ? isStuntTossOrPyramidCategory(plan.type)
                        ? formatGroupDisplay(entry.participantCount, categoryType: plan.type)
                        : "\(entry.participantCount) athletes"
                    : nil
                return Skill(
                    name: hasName ? displayName : "Skill \(index + 1)",
                    detail: detail
                )
            }

            let filled = plan.skillGroups.filter {
                !$0.skillName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            }.count
            let progress = total > 0 ? Double(filled) / Double(total) : 0
            let label = total > 0 ? "\(filled)/\(total) skills locked" : "No skills yet"
            return (entries, progress, label)
        }

        if !plan.skillSlots.isEmpty {
            let total = plan.skillSlots.count
            let entries: [Skill] = plan.skillSlots.enumerated().compactMap { _, slot in
                let displayName = slot.skillName.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !displayName.isEmpty else { return nil }

                var detailParts: [String] = [slot.requiredTier.label]
                if let requirement = slot.requiredParticipation {
                    detailParts.append(requirement.displayName)
                }

                return Skill(name: displayName, detail: detailParts.joined(separator: " · "))
            }

            let filled = plan.skillSlots.filter {
                !$0.skillName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            }.count
            let progress = total > 0 ? Double(filled) / Double(total) : 0
            let label = total > 0 ? "\(filled)/\(total) slots filled" : "No skill slots"
            return (entries, progress, label)
        }

        return ([], 0, "No skills yet")
    }

    /// Determines if the category type uses stunt groups (stunts, tosses, pyramids)
    private static func isStuntTossOrPyramidCategory(_ type: RoutineDifficultyCategoryType) -> Bool {
        switch type {
        case .stunts, .tosses, .pyramid:
            return true
        case .standingTumbling, .runningTumbling, .jumps:
            return false
        }
    }

    /// Formats the group count display for stunt/toss/pyramid categories
    /// Converts athlete count to estimated group count for display
    private static func formatGroupDisplay(
        _ athleteCount: Int, categoryType: RoutineDifficultyCategoryType
    ) -> String {
        // participantCount is total athletes (e.g., 20 athletes)
        // For display, we convert to approximate group count
        let athletesPerGroup: Int = {
            switch categoryType {
            case .stunts, .pyramid:
                return 4  // Stunt groups typically have 4-5 athletes
            case .tosses:
                return 5  // Toss groups typically have 5 athletes
            default:
                return 1  // Shouldn't reach here, but fallback
            }
        }()

        let groupCount = max(1, athleteCount / athletesPerGroup)
        let groupLabel = groupCount == 1 ? "group" : "groups"
        return "\(groupCount) \(groupLabel) (\(athleteCount) athletes)"
    }
}

enum RoutineDifficultySnapshotBuilder {
    static func build(from plans: [RoutineDifficultyCategoryPlan]) -> [RoutineDifficultySnapshot] {
        let ordering = RoutineDifficultyCategoryType.allCases
        return
            plans
            .sorted { lhs, rhs in
                (ordering.firstIndex(of: lhs.type) ?? 0) < (ordering.firstIndex(of: rhs.type) ?? 0)
            }
            .map(RoutineDifficultySnapshot.init(plan:))
    }
}

struct RoutineDifficultyRundownView: View {
    let snapshots: [RoutineDifficultySnapshot]
    let lastSynced: Date?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Routine Rundown")
                        .font(.title3.weight(.semibold))
                    Text("Mirrors the Routine tab's United score sheet checklist.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if let lastSynced {
                    Text("Synced \(lastSynced.formatted(date: .omitted, time: .shortened))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.bottom, 8)

            if snapshots.isEmpty {
                CompactEmptyStateView(
                    message: "No difficulty checklist entries yet. Add skills in the Routine tab to populate this view.",
                    style: .card
                )
            } else {
                VStack(spacing: 24) {
                    ForEach(snapshots) { snapshot in
                        RoutineDifficultySnapshotCard(snapshot: snapshot)
                    }
                }
            }
        }
        .padding()
    }
}

private struct RoutineDifficultySnapshotCard: View {
    let snapshot: RoutineDifficultySnapshot
    @State private var isExpanded: Bool = true

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button(action: {
                withAnimation {
                    isExpanded.toggle()
                }
            }) {
                HStack(spacing: 10) {
                    Circle()
                        .fill(snapshot.type.accentColor.opacity(0.18))
                        .frame(width: 38, height: 38)
                        .overlay(
                            Image(systemName: snapshot.type.iconName)
                                .foregroundStyle(snapshot.type.accentColor)
                        )

                    VStack(alignment: .leading, spacing: 2) {
                        Text(snapshot.title)
                            .font(.headline)
                        Text(snapshot.overview)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer()

                    Text(snapshot.completionLabel)
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                        .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(snapshot.title), \(snapshot.overview)")
            .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")
            .accessibilityHint(isExpanded ? "Collapse details" : "Expand details")

            if isExpanded {
                Divider()

                ProgressView(value: snapshot.completionProgress, total: 1.0)
                    .progressViewStyle(.linear)

                if let participation = snapshot.participationSummary {
                    HStack(spacing: 6) {
                        Image(systemName: "person.3.sequence.fill")
                            .foregroundStyle(snapshot.type.accentColor)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(participation.requirement)
                                .font(.caption.weight(.semibold))
                            if let highlightedSkill = participation.highlightedSkill {
                                Text(highlightedSkill)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }

                if snapshot.skills.isEmpty {
                    CompactEmptyStateView(message: "No skills selected yet.")
                } else {
                    VStack(spacing: 8) {
                        ForEach(snapshot.skills) { skill in
                            HStack {
                                Text(skill.name)
                                    .font(.subheadline)
                                Spacer()
                                if let detail = skill.detail {
                                    Text(detail)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(.vertical, 4)
                            .padding(.horizontal, 8)
                            .background(
                                RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius, style: .continuous)
                                    .fill(snapshot.type.accentColor.opacity(0.08))
                            )
                        }
                    }
                }

                if let notes = snapshot.notes {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Notes")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(snapshot.type.accentColor)
                        Text(notes)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .padding(AppConfiguration.UI.mediumPadding)
        .background(AppConfiguration.Colors.cardBackground)
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
        .shadow(
            color: AppConfiguration.UI.Shadow.color,
            radius: AppConfiguration.UI.Shadow.radius,
            x: AppConfiguration.UI.Shadow.x,
            y: AppConfiguration.UI.Shadow.y
        )
    }
}

extension String {
    fileprivate var nilIfEmpty: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
