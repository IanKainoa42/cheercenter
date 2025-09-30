import SwiftUI

struct PositionWarningView: View {
    let athlete: Athlete?
    let role: StuntRole
    let groups: Set<StuntGroup>?
    
    init(athlete: Athlete?, role: StuntRole, groups: Set<StuntGroup>?) {
        self.athlete = athlete
        self.role = role
        self.groups = groups
    }
    
    var body: some View {
        Group {
            if let athlete = athlete {
                // Additional safety check for Core Data object validity
                if !athlete.isFault && !athlete.isDeleted {
                    let conflict = hasConflict(for: athlete, in: role)
                    if conflict.hasConflict {
                        ConflictWarningView(
                            message: conflictMessage(for: athlete, in: role, conflictCount: conflict.conflictCount)
                        )
                    }
                }
            }
        }
    }
    
    // MARK: - Helper Methods
    
    /// Checks if athlete has conflicts in the given role
    private func hasConflict(for athlete: Athlete, in role: StuntRole) -> (hasConflict: Bool, conflictCount: Int) {
        // Safely access Core Data relationships with proper validation
        guard !athlete.isFault && !athlete.isDeleted else { return (false, 0) }
        
        let existingGroups: Set<StuntGroup>?
        
        // Safely access the relationship with validation
        switch role {
        case .flyer:
            existingGroups = athlete.stuntGroupsAsFlyer as? Set<StuntGroup>
        case .spotter:
            existingGroups = athlete.stuntGroupsAsSpotter as? Set<StuntGroup>
        case .mainBase:
            existingGroups = athlete.stuntGroupsAsMainBase as? Set<StuntGroup>
        case .sideBase:
            existingGroups = athlete.stuntGroupsAsSideBase as? Set<StuntGroup>
        case .frontSpot:
            existingGroups = athlete.stuntGroupsAsFrontSpot as? Set<StuntGroup>
        }
        
        guard let existingGroups = existingGroups else { return (false, 0) }
        
        // Filter out the current group being edited (if provided)
        let conflictingGroups = existingGroups.filter { group in
            // Validate the group object before using it
            guard !group.isFault && !group.isDeleted else { return false }
            
            // If groups parameter is provided, exclude the current group being edited
            if let groups = groups {
                return !groups.contains(group)
            }
            return true
        }
        
        return (conflictingGroups.count > 0, conflictingGroups.count)
    }
    
    /// Generates conflict warning message
    private func conflictMessage(for athlete: Athlete, in role: StuntRole, conflictCount: Int) -> String {
        // Safety check for Core Data object validity
        guard !athlete.isFault && !athlete.isDeleted else {
            return NSLocalizedString("This athlete", comment: "Fallback text for athlete name in conflict message")
        }
        
        let roleName = roleName(for: role)
        let athleteName = athlete.name ?? NSLocalizedString("This athlete", comment: "Fallback text for athlete name in conflict message")
        let groupText = conflictCount == 1 ? NSLocalizedString("group", comment: "Singular form of group") : NSLocalizedString("groups", comment: "Plural form of group")
        return "\(athleteName) is already a \(roleName) in \(conflictCount) other stunt \(groupText)"
    }
    
    /// Returns localized role name
    private func roleName(for role: StuntRole) -> String {
        switch role {
        case .flyer:
            return NSLocalizedString("Flyer", comment: "Stunt position name")
        case .spotter:
            return NSLocalizedString("Spotter", comment: "Stunt position name")
        case .mainBase:
            return NSLocalizedString("Main Base", comment: "Stunt position name")
        case .sideBase:
            return NSLocalizedString("Side Base", comment: "Stunt position name")
        case .frontSpot:
            return NSLocalizedString("Front Spot", comment: "Stunt position name")
        }
    }
}

#Preview {
    VStack(spacing: 16) {
        // Preview with conflict
        PositionWarningView(
            athlete: nil, // Would be a real athlete in practice
            role: .flyer,
            groups: nil
        )
        
        // Preview without conflict
        PositionWarningView(
            athlete: nil,
            role: .spotter,
            groups: nil
        )
    }
    .padding()
}
