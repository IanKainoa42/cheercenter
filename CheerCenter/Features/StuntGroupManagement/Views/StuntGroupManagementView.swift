import CoreData
import Foundation
import SwiftUI

struct StuntGroupManagementView: View {
    let team: Team
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showingAddStuntGroup = false
    
    var body: some View {
        VStack {
            if stuntGroupViewModel.isLoading {
                VStack(spacing: 16) {
                    ProgressView()
                        .scaleEffect(1.2)
                    Text("Loading stunt groups...")
                        .font(.body)
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 48)
            } else if stuntGroupViewModel.getCachedStuntGroups(for: team).isEmpty {
                VStack(spacing: 20) {
                    Image(systemName: "person.3.fill")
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
                        ForEach(stuntGroupViewModel.getCachedStuntGroups(for: team), id: \.objectID) { stuntGroup in
                            StuntGroupManagementRowView(stuntGroup: stuntGroup, team: team)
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
                AddStuntGroupView(team: team)
                    .environmentObject(stuntGroupViewModel)
            }
            .onAppear {
                // Ensure data is loaded for this team
                stuntGroupViewModel.setTeam(team)
            }
    }
    
    private func deleteStuntGroups(offsets: IndexSet) {
        let stuntGroups = stuntGroupViewModel.getCachedStuntGroups(for: team)
        Task {
            for index in offsets {
                await stuntGroupViewModel.deleteStuntGroup(stuntGroups[index])
            }
        }
    }
}

struct StuntGroupManagementRowView: View {
    let stuntGroup: StuntGroup
    let team: Team
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @State private var showingEditSheet = false
    
    // Define all possible positions with their display properties
    private let positions = [
        ("flyer", "Flyer", "person.fill", Color.blue),
        ("spotter", "Spotter", "person.fill", Color.green),
        ("mainBase", "Main Base", "person.fill", Color.orange),
        ("sideBase", "Side Base", "person.fill", Color.purple),
        ("frontSpot", "Front Spot", "person.fill", Color.red),
    ]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(stuntGroup.name ?? "Unnamed Group")
                        .font(.headline)
                    
                    // Show completion status
                    let filledPositions = positions.filter { position in
                        switch position.0 {
                        case "flyer": return stuntGroup.flyer != nil
                        case "spotter": return stuntGroup.spotter != nil
                        case "mainBase": return stuntGroup.mainBase != nil
                        case "sideBase": return stuntGroup.sideBase != nil
                        case "frontSpot": return stuntGroup.frontSpot != nil
                        default: return false
                        }
                    }.count
                    
                    Text("\(filledPositions)/\(positions.count) positions filled")
                        .font(.caption)
                        .foregroundColor(filledPositions == positions.count ? .green : .orange)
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
                ForEach(positions, id: \.0) { position in
                    PositionSlotView(
                        positionKey: position.0,
                        positionName: position.1,
                        iconName: position.2,
                        color: position.3,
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
            EditStuntGroupView(stuntGroup: stuntGroup, team: team)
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
        let relationship: Athlete?
        switch positionKey {
        case "flyer": relationship = stuntGroup.flyer
        case "spotter": relationship = stuntGroup.spotter
        case "mainBase": relationship = stuntGroup.mainBase
        case "sideBase": relationship = stuntGroup.sideBase
        case "frontSpot": relationship = stuntGroup.frontSpot
        default: return nil
        }
        
        // Safety check to prevent NSNumber member selector crashes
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
    
    private let positions = ["flyer", "spotter", "mainBase", "sideBase", "frontSpot"]
    
    private var stuntGroups: [StuntGroup] {
        stuntGroupViewModel.getCachedStuntGroups(for: team)
    }
    
    private var totalPositions: Int {
        stuntGroups.count * positions.count
    }
    
    private var filledPositions: Int {
        stuntGroups.reduce(0) { total, stuntGroup in
            let filled = positions.filter { position in
                switch position {
                case "flyer": return stuntGroup.flyer != nil
                case "spotter": return stuntGroup.spotter != nil
                case "mainBase": return stuntGroup.mainBase != nil
                case "sideBase": return stuntGroup.sideBase != nil
                case "frontSpot": return stuntGroup.frontSpot != nil
                default: return false
                }
            }.count
            return total + filled
        }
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
    PreviewWrapper()
}

struct PreviewWrapper: View {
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
