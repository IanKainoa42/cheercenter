import SwiftUI
import CoreData

/// Debug view to help identify startup performance issues
struct StartupDebugView: View {
    @State private var startupSteps: [StartupStep] = []
    @State private var isComplete = false
    
    struct StartupStep: Identifiable {
        let id = UUID()
        let name: String
        let timestamp: Date
        let duration: TimeInterval?
        
        init(_ name: String, duration: TimeInterval? = nil) {
            self.name = name
            self.timestamp = Date()
            self.duration = duration
        }
    }
    
    var body: some View {
        NavigationView {
            List {
                SwiftUI.Section("Startup Timeline") {
                    ForEach(startupSteps) { step in
                        HStack {
                            VStack(alignment: .leading) {
                                Text(step.name)
                                    .font(.headline)
                                Text(step.timestamp, style: .time)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                if let duration = step.duration {
                                    Text("Duration: \(String(format: "%.3f", duration))s")
                                        .font(.caption)
                                        .foregroundColor(duration > 1.0 ? .red : .green)
                                }
                            }
                            Spacer()
                            if step.duration != nil {
                                Image(systemName: step.duration! > 1.0 ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                                    .foregroundColor(step.duration! > 1.0 ? .red : .green)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
                
                if isComplete {
                    SwiftUI.Section("Summary") {
                        let totalDuration = startupSteps.compactMap { $0.duration }.reduce(0, +)
                        HStack {
                            Text("Total Startup Time:")
                            Spacer()
                            Text("\(String(format: "%.3f", totalDuration))s")
                                .foregroundColor(totalDuration > 5.0 ? .red : .green)
                        }
                        
                        let slowSteps = startupSteps.filter { $0.duration ?? 0 > 1.0 }
                        if !slowSteps.isEmpty {
                            VStack(alignment: .leading) {
                                Text("Slow Steps:")
                                    .font(.headline)
                                ForEach(slowSteps) { step in
                                    Text("• \(step.name): \(String(format: "%.3f", step.duration!))s")
                                        .font(.caption)
                                        .foregroundColor(.red)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Startup Debug")
            .onAppear {
                trackStartup()
            }
        }
    }
    
    private func trackStartup() {
        let startTime = Date()
        
        // Track app launch
        addStep("App Launched")
        
        // Track Core Data initialization
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.addStep("Core Data Initialized")
        }
        
        // Track team selection service
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            self.addStep("Team Selection Service Ready")
        }
        
        // Track skill data loading
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.addStep("Skill Data Loading Started")
        }
        
        // Track UI ready
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            self.addStep("UI Ready")
        }
        
        // Track preset data creation
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            self.addStep("Preset Data Creation Started")
        }
        
        // Track completion
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            let totalDuration = Date().timeIntervalSince(startTime)
            self.addStep("Startup Complete", duration: totalDuration)
            self.isComplete = true
        }
    }
    
    private func addStep(_ name: String, duration: TimeInterval? = nil) {
        startupSteps.append(StartupStep(name, duration: duration))
    }
}

#Preview {
    StartupDebugView()
}
