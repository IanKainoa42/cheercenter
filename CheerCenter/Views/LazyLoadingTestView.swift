import SwiftUI

/// Test view to verify lazy loading is working
struct LazyLoadingTestView: View {
    @State private var skills: [OfficialSkill] = []
    @State private var isLoading = false
    @State private var loadTime: TimeInterval = 0
    @State private var selectedLevel = 1
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                Text("Lazy Loading Test")
                    .font(.title)
                    .fontWeight(.bold)
                
                Picker("Level", selection: $selectedLevel) {
                    ForEach(1...7, id: \.self) { level in
                        Text("Level \(level)")
                            .tag(level)
                    }
                }
                .pickerStyle(SegmentedPickerStyle())
                .padding()
                
                Button("Load Skills for Level \(selectedLevel)") {
                    loadSkillsForLevel(selectedLevel)
                }
                .buttonStyle(.borderedProminent)
                .disabled(isLoading)
                
                if isLoading {
                    VStack {
                        ProgressView()
                        Text("Loading skills...")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                if !skills.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Loaded \(skills.count) skills")
                            .font(.headline)
                        
                        if loadTime > 0 {
                            Text("Load time: \(String(format: "%.3f", loadTime))s")
                                .font(.caption)
                                .foregroundColor(loadTime > 1.0 ? .red : .green)
                        }
                        
                        Text("Categories:")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                        
                        let categories = Set(skills.map { $0.category }).sorted()
                        ForEach(categories, id: \.self) { category in
                            let count = skills.filter { $0.category == category }.count
                            Text("• \(category): \(count) skills")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color(.secondarySystemBackground))
                    )
                }
                
                Spacer()
            }
            .padding()
            .navigationTitle("Lazy Loading Test")
        }
    }
    
    private func loadSkillsForLevel(_ level: Int) {
        isLoading = true
        skills = []
        loadTime = 0
        
        let startTime = Date()
        
        OfficialSkillsData.shared.getSkillsForLevel(level) { loadedSkills in
            let endTime = Date()
            let duration = endTime.timeIntervalSince(startTime)
            
            DispatchQueue.main.async {
                self.skills = loadedSkills
                self.isLoading = false
                self.loadTime = duration
                print("📚 Test: Loaded \(loadedSkills.count) skills for level \(level) in \(String(format: "%.3f", duration))s")
            }
        }
    }
}

#Preview {
    LazyLoadingTestView()
}
