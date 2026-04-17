import CheerRulesKit
import SwiftUI

/// A card view for displaying and editing jump block configuration within the routine editor
/// Shows the current jump configuration with a button to edit it
struct JumpSectionCard: View {
    @ObservedObject var routine: Routine
    @Environment(\.managedObjectContext) private var viewContext
    @State private var showingConfiguration = false
    @State private var editableConfig: JumpBlockConfiguration

    init(routine: Routine) {
        self.routine = routine
        self._editableConfig = State(
            initialValue: routine.jumpBlockConfiguration ?? JumpBlockConfiguration()
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                Label("Jumps", systemImage: "figure.jumprope")
                    .font(.headline)
                    .foregroundColor(.primary)

                Spacer()

                Button(action: { showingConfiguration = true }) {
                    Label("Configure", systemImage: "slider.horizontal.3")
                        .font(.caption)
                        .foregroundColor(.accentColor)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }

            // Current configuration summary
            if routine.jumpBlockConfiguration != nil {
                configurationSummary
            } else {
                emptyState
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                .fill(AppConfiguration.Colors.secondaryBackground)
                .shadow(
                    color: AppConfiguration.UI.Shadow.color,
                    radius: AppConfiguration.UI.Shadow.radius,
                    x: AppConfiguration.UI.Shadow.x,
                    y: AppConfiguration.UI.Shadow.y
                )
        )
        .sheet(isPresented: $showingConfiguration) {
            NavigationStack {
                ScrollView {
                    JumpBlockConfigurationView(configuration: $editableConfig)
                        .padding()
                }
                .navigationTitle("Configure Jumps")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") {
                            // Reset to saved configuration
                            editableConfig =
                                routine.jumpBlockConfiguration ?? JumpBlockConfiguration()
                            showingConfiguration = false
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save Configuration") {
                            routine.jumpBlockConfiguration = editableConfig
                            try? viewContext.save()
                            showingConfiguration = false
                        }
                        .fontWeight(.bold)
                    }
                }
            }
            .interactiveDismissDisabled()
            .presentationDetents([.medium, .large])
        }
    }

    private var configurationSummary: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(editableConfig.blockType.rawValue)
                    .font(.subheadline)
                    .fontWeight(.medium)

                Text(editableConfig.selectedJumps.joined(separator: " → "))
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            // Score badge
            VStack(alignment: .trailing, spacing: 2) {
                Text(String(format: "%.1f", editableConfig.expectedScore))
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(scoreColor)

                Text("/ 2.0")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                    .fill(scoreColor.opacity(0.1))
            )
        }
    }

    private var emptyState: some View {
        HStack {
            Text("No jump configuration set")
                .font(.caption)
                .foregroundColor(.secondary)

            Spacer()

            Text("0.5 / 2.0")
                .font(.caption)
                .foregroundColor(.red)
        }
    }

    private var scoreColor: Color {
        switch editableConfig.expectedScore {
        case 2.0:
            return .green
        case 1.5:
            return .orange
        default:
            return .red
        }
    }
}

// MARK: - Preview

#if DEBUG
    #Preview("Jump Section Card") {
        let controller = PersistenceController(inMemory: true)
        let context = controller.container.viewContext

        let routine = Routine(context: context)
        routine.id = UUID()
        routine.createdDate = Date()
        routine.jumpBlockConfiguration = JumpBlockConfiguration(
            blockType: .triple,
            jump1: "Toe Touch",
            jump2: "Pike Jump",
            jump3: "Hurdler"
        )

        return JumpSectionCard(routine: routine)
            .environment(\.managedObjectContext, context)
            .padding()
    }

    #Preview("Jump Section Card - Empty") {
        let controller = PersistenceController(inMemory: true)
        let context = controller.container.viewContext

        let routine = Routine(context: context)
        routine.id = UUID()
        routine.createdDate = Date()

        return JumpSectionCard(routine: routine)
            .environment(\.managedObjectContext, context)
            .padding()
    }
#endif
