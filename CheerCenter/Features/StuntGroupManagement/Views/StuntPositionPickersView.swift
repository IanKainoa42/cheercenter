//
//  StuntPositionPickersView.swift
//  CheerCenter
//
//  Created during refactoring on 10/18/25.
//

import CoreData
import SwiftUI

/// Displays interactive pickers that assign athletes to stunt group positions.
struct StuntPositionPickersView: View {
    let athletes: [Athlete]
    @Binding var assignmentState: StuntGroupState
    let safeAthlete: (NSManagedObjectID?) -> Athlete?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            groupNameSection
            
            VStack(alignment: .leading, spacing: 16) {
                ForEach(PositionConfig.allCases, id: \.self) { config in
                    positionPicker(for: config)
                }
            }
            
            assignmentSummary
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                .fill(Color.gray.opacity(0.1))
        )
        .onChange(of: assignmentState.flyerId) { updateGroupName(with: $0) }
    }
    
    private var groupNameSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(NSLocalizedString("Group Name", comment: "Header for stunt group name section"))
                .font(.headline)
            TextField(
                NSLocalizedString("Enter group name", comment: "Placeholder for stunt group name"),
                text: $assignmentState.groupName
            )
            .textFieldStyle(.roundedBorder)
            .autocorrectionDisabled()
        }
    }
    
    private func positionPicker(for config: PositionConfig) -> some View {
        let binding = binding(for: config)
        return VStack(alignment: .leading, spacing: 10) {
            positionHeader(for: config)
            positionMenu(for: config, binding: binding)
        }
    }
    
    private var assignmentSummary: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(NSLocalizedString("Current Assignments", comment: "Header for current stunt assignments summary"))
                .font(.headline)
            ForEach(PositionConfig.allCases, id: \.self) { config in
                if let id = selectedId(for: config), let athlete = safeAthlete(id) {
                    HStack {
                        Circle()
                            .fill(config.color)
                            .frame(width: 8, height: 8)
                        Text("\(config.title): \(displayName(for: athlete))")
                            .font(.subheadline)
                        Spacer()
                    }
                }
            }
        }
    }
    
    private func updateGroupName(with flyerId: NSManagedObjectID?) {
        guard let flyer = safeAthlete(flyerId) else {
            assignmentState.groupName = StuntGroupState.defaultGroupName
            return
        }
        
        if let trimmedName = flyer.name?.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines),
           !trimmedName.isEmpty {
            assignmentState.groupName = trimmedName
        } else {
            assignmentState.groupName = StuntGroupState.defaultGroupName
        }
    }
    
    private func selectionLabel(for config: PositionConfig) -> String {
        guard let athlete = safeAthlete(selectedId(for: config)) else {
            let format = NSLocalizedString("Select %@", comment: "Prompt to select athlete for specified stunt role")
            return String(format: format, config.title)
        }
        return displayName(for: athlete)
    }
    
    private func displayName(for athlete: Athlete) -> String {
        (athlete.name?.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)).flatMap { !$0.isEmpty ? $0 : nil } ?? NSLocalizedString("Unknown Athlete", comment: "Fallback when athlete has no name")
    }
    
    private func binding(for config: PositionConfig) -> Binding<NSManagedObjectID?> {
        switch config {
        case .flyer:
            return $assignmentState.flyerId
        case .spotter:
            return $assignmentState.spotterId
        case .mainBase:
            return $assignmentState.mainBaseId
        case .sideBase:
            return $assignmentState.sideBaseId
        case .frontSpot:
            return $assignmentState.frontSpotId
        }
    }
    
    private func selectedId(for config: PositionConfig) -> NSManagedObjectID? {
        binding(for: config).wrappedValue
    }
    
    private func positionHeader(for config: PositionConfig) -> some View {
        HStack(spacing: 8) {
            Circle()
                .fill(config.color)
                .frame(width: 12, height: 12)
            Text(config.title)
                .font(.subheadline)
                .fontWeight(.semibold)
            if config.isRequired {
                Text(NSLocalizedString("Required", comment: "Required position badge"))
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        Capsule()
                            .fill(Color.accentColor.opacity(0.15))
                    )
            }
            Spacer()
        }
    }
    
    private func positionMenu(for config: PositionConfig, binding: Binding<NSManagedObjectID?>) -> some View {
        Menu {
            Button(role: .destructive) {
                binding.wrappedValue = nil
            } label: {
                Label(
                    NSLocalizedString("Clear Selection", comment: "Menu action to clear selected athlete"),
                    systemImage: "xmark.circle"
                )
            }
            
            if !athletes.isEmpty {
                Divider()
            }
            
            ForEach(athletes, id: \.objectID) { athlete in
                if let athleteId = CoreDataSafetyUtils.safeGetObjectID(athlete) {
                    let name = displayName(for: athlete)
                    Button {
                        binding.wrappedValue = athleteId
                    } label: {
                        Label(name, systemImage: "person.fill")
                    }
                    .disabled(
                        assignmentState.isAthleteSelectedInOtherPosition(athleteId, excluding: config.role)
                    )
                }
            }
        } label: {
            HStack {
                Text(selectionLabel(for: config))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                Spacer()
                Image(systemName: "chevron.down")
                    .foregroundColor(.secondary)
                    .font(.caption)
            }
            .padding(.horizontal)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                    .fill(Color.secondary.opacity(0.1))
            )
        }
    }
}

// MARK: - Supporting Types

private enum PositionConfig: CaseIterable {
    case flyer
    case spotter
    case mainBase
    case sideBase
    case frontSpot
    
    var role: StuntRole {
        switch self {
        case .flyer: return .flyer
        case .spotter: return .spotter
        case .mainBase: return .mainBase
        case .sideBase: return .sideBase
        case .frontSpot: return .frontSpot
        }
    }
    
    var title: String {
        switch self {
        case .flyer: return NSLocalizedString("Flyer", comment: "Stunt role name")
        case .spotter: return NSLocalizedString("Spotter", comment: "Stunt role name")
        case .mainBase: return NSLocalizedString("Main Base", comment: "Stunt role name")
        case .sideBase: return NSLocalizedString("Side Base", comment: "Stunt role name")
        case .frontSpot: return NSLocalizedString("Front Spot", comment: "Stunt role name")
        }
    }
    
    var color: Color {
        switch self {
        case .flyer: return .blue
        case .spotter: return .green
        case .mainBase: return .orange
        case .sideBase: return .purple
        case .frontSpot: return .red
        }
    }
    
    var isRequired: Bool {
        switch self {
        case .flyer, .spotter, .mainBase:
            return true
        case .sideBase, .frontSpot:
            return false
        }
    }
}
