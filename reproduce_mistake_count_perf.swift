import Foundation

// Mocking Core Data Object
class MockSkill: Hashable, Identifiable {
    let id = UUID()
    let name: String

    init(name: String) {
        self.name = name
    }

    static func == (lhs: MockSkill, rhs: MockSkill) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

// Mocking the Report
struct PartialMistakeReport {
    let id = UUID()
    var skill: MockSkill?
}

// Original Logic
class OriginalViewModel {
    var partialMistakes: [PartialMistakeReport] = []

    func mistakeCount(for skill: MockSkill) -> Int {
        partialMistakes.filter { mistake in
            guard let mistakeSkill = mistake.skill else { return false }
            return mistakeSkill.id == skill.id
        }.count
    }
}

// Optimized Logic
class OptimizedViewModel {
    var partialMistakes: [PartialMistakeReport] = [] {
        didSet {
            recalculateMistakeCounts()
        }
    }

    private var mistakeCounts: [UUID: Int] = [:]

    private func recalculateMistakeCounts() {
        var counts: [UUID: Int] = [:]
        for mistake in partialMistakes {
            if let skillID = mistake.skill?.id {
                counts[skillID, default: 0] += 1
            }
        }
        mistakeCounts = counts
    }

    func mistakeCount(for skill: MockSkill) -> Int {
        mistakeCounts[skill.id] ?? 0
    }
}

// Benchmark
func benchmark() {
    let numSkills = 100
    let numMistakes = 1000
    let iterations = 1000 // Simulating 1000 renders

    print("Generating data...")
    let skills = (0..<numSkills).map { MockSkill(name: "Skill \($0)") }
    var mistakes: [PartialMistakeReport] = []

    for _ in 0..<numMistakes {
        let randomSkill = skills.randomElement()!
        mistakes.append(PartialMistakeReport(skill: randomSkill))
    }

    print("Benchmarking Original...")
    let originalVM = OriginalViewModel()
    originalVM.partialMistakes = mistakes

    let startOriginal = CFAbsoluteTimeGetCurrent()
    for _ in 0..<iterations {
        for skill in skills {
            _ = originalVM.mistakeCount(for: skill)
        }
    }
    let endOriginal = CFAbsoluteTimeGetCurrent()
    let timeOriginal = endOriginal - startOriginal
    print("Original Time: \(timeOriginal) seconds")

    print("Benchmarking Optimized...")
    let optimizedVM = OptimizedViewModel()
    optimizedVM.partialMistakes = mistakes // Triggers recalculateMistakeCounts once

    let startOptimized = CFAbsoluteTimeGetCurrent()
    for _ in 0..<iterations {
        for skill in skills {
            _ = optimizedVM.mistakeCount(for: skill)
        }
    }
    let endOptimized = CFAbsoluteTimeGetCurrent()
    let timeOptimized = endOptimized - startOptimized
    print("Optimized Time: \(timeOptimized) seconds")

    let improvement = timeOriginal / timeOptimized
    print("Improvement: \(String(format: "%.2f", improvement))x faster")
}

benchmark()
