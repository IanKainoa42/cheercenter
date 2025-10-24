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
    @ObservedObject var assignmentState: StuntGroupState
    let safeAthlete: (NSManagedObjectID?) -> Athlete?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            groupNameSection
            
            VStack(alignment: .leading, spacing: 16) {
                ForEach(StuntPosition.all) { configuration in
                    positionPicker(for: configuration) // Pass configuration
                }
            }
            
            assignmentSummary
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                .fill(Color.gray.opacity(0.1))
        )
        .onChange(of: assignmentState.selectedFlyerId) { updateGroupName(with: $0) }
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
    
    private func positionPicker(for position: StuntPosition.Configuration) -> some View {
        let binding = binding(for: position.id)
        return VStack(alignment: .leading, spacing: 10) {
            positionHeader(for: position)
            positionMenu(for: position, binding: binding)
        }
    }
    
    private var assignmentSummary: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(NSLocalizedString("Current Assignments", comment: "Header for current stunt assignments summary"))
                .font(.headline)
            ForEach(StuntPosition.all) { config in
                if let id = selectedId(for: config.id), let athlete = safeAthlete(id) {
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
        let flyer = safeAthlete(flyerId)
        assignmentState.updateGroupName(from: flyer)
    }
    
    private func selectionLabel(for position: StuntPosition.Configuration) -> String {
        guard let athlete = safeAthlete(selectedId(for: position.id)) else {
            let format = NSLocalizedString("Select %@", comment: "Prompt to select athlete for specified stunt role")
            return String(format: format, position.title)
        }
        return displayName(for: athlete)
    }
    
    private func displayName(for athlete: Athlete) -> String {
        (athlete.name?.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)).flatMap { !$0.isEmpty ? $0 : nil } ?? NSLocalizedString("Unknown Athlete", comment: "Fallback when athlete has no name")
    }
    
    private func binding(for role: StuntRole) -> Binding<NSManagedObjectID?> {
        switch role {
        case .flyer:
            return $assignmentState.selectedFlyerId
        case .spotter:
            return $assignmentState.selectedSpotterId
        case .mainBase:
            return $assignmentState.selectedMainBaseId
        case .sideBase:
            return $assignmentState.selectedSideBaseId
        case .frontSpot:
            return $assignmentState.selectedFrontSpotId
        }
    }
    
    private func selectedId(for role: StuntRole) -> NSManagedObjectID? {
        binding(for: role).wrappedValue
    }
    
    private func positionHeader(for position: StuntPosition.Configuration) -> some View {
        HStack(spacing: 8) {
            Circle()
                .fill(position.color)
                .frame(width: 12, height: 12)
            Text(position.title)
                .font(.subheadline)
                .fontWeight(.semibold)
            if position.isRequired {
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
    
    private func positionMenu(for position: StuntPosition.Configuration, binding: Binding<NSManagedObjectID?>) -> some View {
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
                        assignmentState.isAthleteSelectedInOtherPosition(athleteId, excluding: position.id)
                    )
                }
            }
        } label: {
            HStack {
                Text(selectionLabel(for: position))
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
