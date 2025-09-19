import SwiftUI
import CoreData

struct RoutineListView: View {
    let team: Team
    @StateObject private var routineViewModel = RoutineViewModel()
    @EnvironmentObject var skillViewModel: SkillViewModel
    @StateObject private var teamDataService = TeamDataService()
    @State private var showingEditRoutine = false
    @State private var showingScoring = false
    
    @Environment(\.managedObjectContext) private var viewContext
    
    // Computed property to get the team's routine
    private var teamRoutine: Routine? {
        return team.routine
    }
    
    // Use teamDataService for cached data
    private var skills: [Skill] {
        teamDataService.skills
    }
    
    // Cached computed properties to avoid repeated calculations
    private var totalSkillInstances: Int {
        skillViewModel.getTotalSkillInstances(for: skills)
    }
    
    private var skillCount: Int {
        teamDataService.skillCount
    }
    
    // Check if skill cache is still loading
    private var isSkillCacheLoading: Bool {
        // This is a simple check - in a real app you might want to expose this from SkillViewModel
        return totalSkillInstances == 0 && !skills.isEmpty
    }
    
    // Computed properties for enhanced UI
    private var uniqueSections: Int {
        teamDataService.uniqueSections
    }
    
    private var routineStatusColor: Color {
        teamDataService.routineStatusColor
    }
    
    private var routineStatusText: String {
        if skills.isEmpty {
            return "Empty"
        } else if totalSkillInstances >= 20 {
            return "Complete"
        } else if totalSkillInstances >= 10 {
            return "In Progress"
        } else {
            return "Getting Started"
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
    
    init(team: Team) {
        self.team = team
    }
    
    var body: some View {
        VStack(spacing: 0) {
            if let routine = teamRoutine {
                routineView(routine: routine)
            } else {
                noRoutineView
            }
        }
        .navigationTitle(team.name ?? "Team")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button("Edit Routine") {
                        showingEditRoutine = true
                    }
                    
                    Button("View Scoring") {
                        showingScoring = true
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .sheet(isPresented: $showingEditRoutine) {
            if let routine = teamRoutine {
                EditRoutineSheetView(routine: routine)
            }
        }
        .sheet(isPresented: $showingScoring) {
            RoutineScoringView(team: team)
        }
        .onAppear {
            teamDataService.loadDataForTeam(team)
        }
    }
    
    private func routineView(routine: Routine) -> some View {
        ScrollView {
            VStack(spacing: 24) {
                // Enhanced routine header with progress indicator
                VStack(spacing: 16) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Routine")
                                .font(.title2)
                                .fontWeight(.bold)
                            
                            Text("Created: \(formatDate(routine.createdDate ?? Date()))")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        Spacer()
                        
                        // Routine status indicator
                        HStack(spacing: 4) {
                            Circle()
                                .fill(routineStatusColor)
                                .frame(width: 8, height: 8)
                            Text(routineStatusText)
                                .font(.caption)
                                .fontWeight(.medium)
                                .foregroundColor(routineStatusColor)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(routineStatusColor.opacity(0.1))
                        .cornerRadius(8)
                    }
                    
                    // Progress overview
                    VStack(spacing: 12) {
                        HStack(spacing: 20) {
                            RoutineStatCard(
                                title: "Skills",
                                value: "\(skillCount)",
                                subtitle: "different types",
                                icon: "star.fill",
                                color: .blue
                            )
                            
                            RoutineStatCard(
                                title: "Attempts",
                                value: "\(totalSkillInstances)",
                                subtitle: "total attempts",
                                icon: "target",
                                color: .green
                            )
                            
                            RoutineStatCard(
                                title: "Sections",
                                value: "\(uniqueSections)",
                                subtitle: "routine parts",
                                icon: "rectangle.stack",
                                color: .orange
                            )
                        }
                    }
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color(.secondarySystemBackground))
                        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
                )
                .padding(.horizontal)
                
                // Quick actions section
                VStack(alignment: .leading, spacing: 12) {
                    Text("Quick Actions")
                        .font(.headline)
                        .padding(.horizontal)
                    
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 12) {
                        QuickActionButton(
                            title: "View Routine",
                            subtitle: "Edit skills & sections",
                            icon: "list.bullet.rectangle",
                            color: .blue,
                            destination: AnyView(FlexibleRoutineView(routine: routine))
                        )
                        
                        QuickActionButton(
                            title: "Routine Scoring",
                            subtitle: "Check performance",
                            icon: "star.circle",
                            color: .purple,
                            destination: AnyView(RoutineScoringView(team: team))
                        )
                        
                        QuickActionButton(
                            title: "Add Skills",
                            subtitle: "Bulk add skills",
                            icon: "plus.square.on.square",
                            color: .green,
                            action: {
                                showingEditRoutine = true
                            }
                        )
                        
                        QuickActionButton(
                            title: "Routine Overview",
                            subtitle: "See all sections",
                            icon: "chart.bar.doc.horizontal",
                            color: .orange,
                            destination: AnyView(RoutineOverviewView(team: team))
                        )
                    }
                    .padding(.horizontal)
                }
                
                // Recent activity or tips section
                if !skills.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Routine Tips")
                            .font(.headline)
                            .padding(.horizontal)
                        
                        VStack(spacing: 8) {
                            RoutineTipCard(
                                icon: "lightbulb.fill",
                                text: "Organize skills by routine sections for better flow",
                                color: .yellow
                            )
                            
                            RoutineTipCard(
                                icon: "person.2.fill",
                                text: "Assign athletes to skills to track who's performing what",
                                color: .blue
                            )
                            
                            RoutineTipCard(
                                icon: "chart.line.uptrend.xyaxis",
                                text: "Use routine scoring to identify areas for improvement",
                                color: .green
                            )
                        }
                        .padding(.horizontal)
                    }
                }
            }
        }
    }
    
    private var noRoutineView: some View {
        VStack(spacing: 24) {
            Image(systemName: "list.bullet.rectangle")
                .font(.system(size: 64))
                .foregroundColor(.secondary.opacity(0.7))

            VStack(spacing: 8) {
                Text("No Routine Yet")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)

                Text("Create a routine to start building your team's performance")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }

            Button(action: {
                Task {
                    await routineViewModel.addRoutine(to: team)
                }
            }) {
                Label("Create Routine", systemImage: "plus")
                    .font(.headline)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding(.vertical, 48)
        .padding(.horizontal)
    }
}

// MARK: - Helper Views

struct RoutineStatCard: View {
    let title: String
    let value: String
    let subtitle: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
            
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.primary)
            
            VStack(spacing: 2) {
                Text(title)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.primary)
                
                Text(subtitle)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.tertiarySystemBackground))
        )
    }
}

struct QuickActionButton: View {
    let title: String
    let subtitle: String
    let icon: String
    let color: Color
    let destination: AnyView?
    let action: (() -> Void)?
    
    init(title: String, subtitle: String, icon: String, color: Color, destination: AnyView) {
        self.title = title
        self.subtitle = subtitle
        self.icon = icon
        self.color = color
        self.destination = destination
        self.action = nil
    }
    
    init(title: String, subtitle: String, icon: String, color: Color, action: @escaping () -> Void) {
        self.title = title
        self.subtitle = subtitle
        self.icon = icon
        self.color = color
        self.destination = nil
        self.action = action
    }
    
    var body: some View {
        Group {
            if let destination = destination {
                NavigationLink(destination: destination) {
                    buttonContent
                }
                .buttonStyle(PlainButtonStyle())
            } else if let action = action {
                Button(action: action) {
                    buttonContent
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
    }
    
    private var buttonContent: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
            
            VStack(spacing: 2) {
                Text(title)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                
                Text(subtitle)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(height: 80)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.tertiarySystemBackground))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(color.opacity(0.3), lineWidth: 1)
                )
        )
    }
}

struct RoutineTipCard: View {
    let icon: String
    let text: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(color)
                .frame(width: 24)
            
            Text(text)
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.leading)
            
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(color.opacity(0.1))
        )
    }
}

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let team = Team(context: context)
    team.id = UUID()
    team.name = "Preview Team"
    
    return RoutineListView(team: team)
}
