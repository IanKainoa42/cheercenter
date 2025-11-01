import CoreData
import Foundation
import SwiftUI

struct StuntGroupManagementView: View {
    let team: Team
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showingAddStuntGroup = false
    @State private var showingDeleteError = false
    @State private var deleteErrorMessage = ""
    
    var body: some View {
        VStack {
            if stuntGroupViewModel.viewState.isLoading {
                VStack(spacing: 16) {
                    ProgressView()
                        .scaleEffect(1.2)
                    Text("Loading stunt groups...")
                        .font(.body)
                        .foregroundColor(.secondary)
                } 
                .padding(.vertical, 48)
            } else if stuntGroupViewModel.items.isEmpty {
                VStack(spacing: 20) {
                    Image(systemName: "person.3.fill") // swiftlint:disable:this accessibility_label_for_image
                        .font(.system(size: 60))
                        .foregroundColor(.gray)
                    
                    Text("No Stunt Groups")
                        .font(.title2)
                        .fontWeight(.semibold)
                    
                    Text("Create stunt groups to organize your athletes for stunting")
                        .font(.body)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                    
                    Button("Add Stunt Group") {
                        showingAddStuntGroup = true
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding()
            } else {
                VStack(spacing: 16) {
                    // Summary view
                    StuntGroupSummaryView(team: team)
                    
                    List {
                        ForEach(stuntGroupViewModel.items, id: \.objectID) { stuntGroup in
                            StuntGroupManagementRowView(stuntGroup: stuntGroup) // Remove redundant team parameter
                        }
                        .onDelete(perform: deleteStuntGroups)
                    }
                }
            }
        }
            .navigationTitle("Stunt Groups")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add") {
                        showingAddStuntGroup = true
                    }
                }
            }
            .sheet(isPresented: $showingAddStuntGroup) {
                AddStuntGroupView(team: team, stuntGroupViewModel: stuntGroupViewModel) // Pass team and VM
            }
            .onAppear {
                // Ensure data is loaded for this team
                stuntGroupViewModel.setTeam(team)
            }
            .alert("Error", isPresented: $showingDeleteError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(deleteErrorMessage)
            }
    }
    
    private func deleteStuntGroups(offsets: IndexSet) {
        let stuntGroups = stuntGroupViewModel.items
        Task {
            for index in offsets {
                do {
                    try await stuntGroupViewModel.deleteStuntGroup(stuntGroups[index])
                } catch {
                    deleteErrorMessage = "Failed to delete stunt group: \(error.localizedDescription)"
                    showingDeleteError = true
                    print("Failed to delete stunt group: \(error.localizedDescription)")
                }
            }
        }
    }
}

struct StuntGroupManagementRowView: View {
    let stuntGroup: StuntGroup
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @State private var showingEditSheet = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(stuntGroup.name ?? "Unnamed Group")
                        .font(.headline)
                    
                    // Show completion status
                    let filledPositions = stuntGroup.filledPositionsCount
                    Text("\(filledPositions)/\(StuntPosition.all.count) positions filled")
                        .font(.caption)
                        .foregroundColor(filledPositions == StuntPosition.all.count ? .green : .orange)
                }
                Spacer()
                Button("Edit") {
                    showingEditSheet = true
                }
                .font(.caption)
                .buttonStyle(.bordered)
            }
            
            // Show all positions with clear visual indicators
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible()),
            ], spacing: 8) {
                ForEach(StuntPosition.all, id: \.key) { position in
                    PositionSlotView(
                        positionKey: position.key,
                        positionName: position.title,
                        iconName: position.icon,
                        color: position.color,
                        stuntGroup: stuntGroup
                    )
                }
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(Color.gray.opacity(0.1))
        .cornerRadius(12)
        .sheet(isPresented: $showingEditSheet) {
            EditStuntGroupView(stuntGroup: stuntGroup, stuntGroupViewModel: stuntGroupViewModel)
                .environmentObject(stuntGroupViewModel)
        }
    }
}

struct PositionSlotView: View {
    let positionKey: String
    let positionName: String
    let iconName: String
    let color: Color
    let stuntGroup: StuntGroup
    
    private var athlete: Athlete? {
        let relationship = stuntGroup.athlete(for: positionKey)
        guard let athlete = relationship else {
            // Only log in debug mode to reduce noise
            #if DEBUG
            print("Warning: Expected Athlete object but got \(type(of: relationship)) in StuntGroupManagementView")
            #endif
            return nil
        }
        
        // Validate the athlete object is safe to use
        guard CoreDataSafetyUtils.isValidObject(athlete) else {
            // Only log in debug mode to reduce noise
            #if DEBUG
            print("Warning: Invalid Athlete object in StuntGroupManagementView")
            #endif
            return nil
        }
        
        return athlete
    }
    
    private var isFilled: Bool {
        athlete != nil
    }
    
    var body: some View {
        VStack(spacing: 4) {
            HStack {
                Image(systemName: isFilled ? iconName : "person.circle.slash")
                    .foregroundColor(isFilled ? color : .red)
                    .font(.system(size: 16, weight: .medium))
                
                Text(positionName)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(isFilled ? .primary : .secondary)
                
                Spacer()
            }
            
            if let athlete = athlete {
                Text(AthleteNameFormatter.shortName(for: athlete))
                    .font(.caption2)
                    .foregroundColor(color)
                    .lineLimit(1)
            } else {
                Text("Missing")
                    .font(.caption2)
                    .foregroundColor(.red)
                    .italic()
            }
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 8)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(isFilled ? color.opacity(0.1) : Color.red.opacity(0.1))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(isFilled ? color.opacity(0.3) : Color.red.opacity(0.3), lineWidth: 1)
        )
    }
}

struct StuntGroupSummaryView: View {
    let team: Team
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    
    private var stuntGroups: [StuntGroup] {
        stuntGroupViewModel.items
    }
    
    private var totalPositions: Int {
        stuntGroups.count * StuntPosition.all.count
    }
    
    private var filledPositions: Int {
        stuntGroups.reduce(0) { $0 + $1.filledPositionsCount }
    }
    
    private var completionPercentage: Double {
        guard totalPositions > 0 else { return 0 }
        return Double(filledPositions) / Double(totalPositions)
    }
    
    private var missingPositions: Int {
        totalPositions - filledPositions
    }
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Team Overview")
                        .font(.headline)
                        .fontWeight(.semibold)
                    
                    Text("\(stuntGroups.count) stunt group\(stuntGroups.count == 1 ? "" : "s")")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text("\(Int(completionPercentage * 100))% Complete")
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(completionPercentage == 1.0 ? .green : .orange)
                    
                    Text("\(filledPositions)/\(totalPositions) positions")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            // Progress bar
            ProgressView(value: completionPercentage)
                .progressViewStyle(LinearProgressViewStyle(tint: completionPercentage == 1.0 ? .green : .orange))
                .scaleEffect(x: 1, y: 2, anchor: .center)
            
            // Missing positions indicator
            if missingPositions > 0 {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                    Text("\(missingPositions) position\(missingPositions == 1 ? "" : "s") still need\(missingPositions == 1 ? "s" : "") to be filled")
                        .font(.caption)
                        .foregroundColor(.orange)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.orange.opacity(0.1))
                .cornerRadius(8)
            } else {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                    Text("All positions filled!")
                        .font(.caption)
                        .foregroundColor(.green)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.green.opacity(0.1))
                .cornerRadius(8)
            }
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .cornerRadius(12)
    }
}

#Preview {
    StuntGroupManagementViewPreview()
}

private struct StuntGroupManagementViewPreview: View {
    let team: Team
    
    init() {
        let context = PersistenceController.shared.container.viewContext
        let team = Team(context: context)
        team.id = UUID()
        team.name = "Sample Team"
        team.createdDate = Date()
        self.team = team
    }
    
    var body: some View {
        StuntGroupManagementView(team: team)
            .environmentObject(StuntGroupViewModel())
    }
}
