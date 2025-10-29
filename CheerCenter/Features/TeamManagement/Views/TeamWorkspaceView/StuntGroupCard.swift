import CoreData
import SwiftUI

// MARK: - Stunt Group Card

struct StuntGroupCard: View {
    let stuntGroup: StuntGroup
    let routine: Routine?
    let team: Team
    
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @EnvironmentObject var skillViewModel: SkillViewModel
    @State private var showingEditSheet = false
    @State private var showingDeleteConfirmation = false
    
    private var assignedSkills: [Skill] {
        guard let skills = stuntGroup.skills as? Set<Skill> else { return [] }
        return Array(skills).sorted { ($0.name ?? "") < ($1.name ?? "") }
    }
    
    private var memberCount: Int {
        stuntGroup.filledPositionsCount
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            StuntGroupHeader(stuntGroup: stuntGroup, memberCount: memberCount)
            
            StuntGroupMembers(stuntGroup: stuntGroup)
            
            StuntGroupAssignedSkills(assignedSkills: assignedSkills)
            
            // Actions
            HStack {
                Button(action: { showingEditSheet = true }) {
                    Label("Edit", systemImage: "pencil")
                        .font(.caption)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .accessibilityLabel("Edit Stunt Group")
                .accessibilityHint("Edit this stunt group's members and assignments")
                
                Spacer()
                
                Button(role: .destructive) {
                    showingDeleteConfirmation = true
                } label: {
                    Label("Delete", systemImage: "trash")
                        .font(.caption)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(UIColor.systemBackground))
                .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
        )
        .sheet(isPresented: $showingEditSheet) {
            EditStuntGroupView(stuntGroup: stuntGroup, stuntGroupViewModel: stuntGroupViewModel)
                .environmentObject(stuntGroupViewModel)
        }
        .confirmationDialog(
            "Delete Stunt Group",
            isPresented: $showingDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                deleteGroup()
            }
        } message: {
            Text("Are you sure you want to delete '\(stuntGroup.name ?? "this group")'? This action cannot be undone.")
        }
    }
    
    private func deleteGroup() {
        Task {
            do {
                try await stuntGroupViewModel.deleteStuntGroup(stuntGroup)
            } catch {
                print("Error deleting stunt group: \(error.localizedDescription)")
            }
        }
    }
}

// MARK: - Stunt Group Card Components

private struct StuntGroupHeader: View {
    let stuntGroup: StuntGroup
    let memberCount: Int
    
    var body: some View {
        HStack {
            Image(systemName: "person.3.fill")
                .foregroundColor(.blue)
            
            Text(stuntGroup.name ?? "Unnamed Group")
                .font(.headline)
            
            Spacer()
            
            Text("\(memberCount)/5")
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}

private struct StuntGroupMembers: View {
    let stuntGroup: StuntGroup
    
    var body: some View {
        if stuntGroup.filledPositionsCount > 0 {
            VStack(alignment: .leading, spacing: 4) {
                if let flyer = stuntGroup.flyer {
                    memberRow(role: "Flyer", athlete: flyer)
                }
                if let spotter = stuntGroup.spotter {
                    memberRow(role: "Spotter", athlete: spotter)
                }
                if let mainBase = stuntGroup.mainBase {
                    memberRow(role: "Main Base", athlete: mainBase)
                }
                if let sideBase = stuntGroup.sideBase {
                    memberRow(role: "Side Base", athlete: sideBase)
                }
                if let frontSpot = stuntGroup.frontSpot {
                    memberRow(role: "Front Spot", athlete: frontSpot)
                }
            }
            .font(.caption)
        }
    }
    
    private func memberRow(role: String, athlete: Athlete) -> some View {
        HStack {
            Text(role + ":")
                .foregroundColor(.secondary)
            Text(athlete.name ?? "Unknown")
        }
    }
}

private struct StuntGroupAssignedSkills: View {
    let assignedSkills: [Skill]
    
    var body: some View {
        if !assignedSkills.isEmpty {
            Divider()
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Assigned Skills")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                ForEach(assignedSkills, id: \.objectID) { skill in
                    Text("• \(skill.name ?? "Unknown")")
                        .font(.caption)
                }
            }
        }
    }
}