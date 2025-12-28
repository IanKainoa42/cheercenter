import CoreData
import Foundation
import SwiftUI
import Combine

@MainActor
private class TickerCoordinator: ObservableObject {
    @Published var scrollOffset: CGFloat = 0
    private var contentWidth: CGFloat = 0
    private var cancellables = Set<AnyCancellable>()
    
    func updateContentWidth(_ width: CGFloat) {
        contentWidth = width
        if width > 0 {
            start()
        } else {
            stop()
        }
    }
    
    func start() {
        stop()
        guard contentWidth > 0 else { return }
        
        Timer.publish(every: 0.02, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                guard let self = self else { return }
                if self.contentWidth > 0 {
                    self.scrollOffset -= 0.5
                    if self.scrollOffset <= -self.contentWidth {
                        self.scrollOffset = 0
                    }
                }
            }
            .store(in: &cancellables)
    }
    
    func stop() {
        cancellables.removeAll()
    }
}

struct ScoringTickerView: View {
    let score: RoutineScore
    @StateObject private var coordinator = TickerCoordinator()
    @State private var contentWidth: CGFloat = 0
    
    var body: some View {
        VStack(spacing: 0) {
            Divider()
            
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    HStack(spacing: 50) {
                        tickerContent
                        tickerContent
                    }
                    .fixedSize(horizontal: true, vertical: false)
                    .background(
                        GeometryReader { contentGeo in
                            Color.clear
                                .preference(
                                    key: ContentWidthPreferenceKey.self,
                                    value: contentGeo.size.width / 2)
                        }
                    )
                    .onPreferenceChange(ContentWidthPreferenceKey.self) { newHalfWidth in
                        contentWidth = newHalfWidth
                        coordinator.updateContentWidth(newHalfWidth)
                    }
                    .offset(x: coordinator.scrollOffset)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .onAppear {
                    coordinator.start()
                }
                .onDisappear {
                    coordinator.stop()
                }
                .onChange(of: contentWidth) { newValue in
                    coordinator.updateContentWidth(newValue)
                }
            }
            .frame(height: 60)
            .background(
                ZStack {
                    Color.black
                    ScoreboardGrid()
                        .stroke(Color.white.opacity(0.05), lineWidth: 1)
                }
            )
            .overlay(
                Rectangle()
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
                    .padding(.top, -1)
            )
            .clipped()
        }
    }
    
    private var tickerContent: some View {
        HStack(spacing: 80) {
            categoryItem(name: "STUNTS", score: score.stunts)
            categoryItem(name: "PYRAMID", score: score.pyramid)
            categoryItem(name: "STANDING", score: score.standingTumbling)
            categoryItem(name: "RUNNING", score: score.runningTumbling)
            categoryItem(name: "TOSSES", score: score.tosses)
            categoryItem(name: "JUMPS", score: score.jumps)
            
            HStack(spacing: 16) {
                Text("TOTAL SCORE")
                    .font(.system(size: 11, weight: .black, design: .monospaced))
                    .foregroundColor(.cyan.opacity(0.8))
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                
                HStack(spacing: 4) {
                    Text(String(format: "%.1f", score.totalScore))
                        .font(.system(size: 28, weight: .black, design: .monospaced))
                        .foregroundColor(.cyan)
                        .shadow(color: .cyan.opacity(0.6), radius: 8)
                        .lineLimit(1)
                    
                    Text("/")
                        .font(.system(size: 16, weight: .light, design: .monospaced))
                        .foregroundColor(.white.opacity(0.3))
                    
                    Text(String(format: "%.1f", score.maxPossibleScore))
                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                        .foregroundColor(.white.opacity(0.5))
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.cyan.opacity(0.1))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color.cyan.opacity(0.3), lineWidth: 1)
            )
            .fixedSize(horizontal: true, vertical: false)
        }
    }
    
    private func categoryItem(name: String, score: CategoryScore) -> some View {
        HStack(spacing: 20) {
            Text(name)
                .font(.system(size: 13, weight: .black, design: .monospaced))
                .foregroundColor(.white)
                .padding(.trailing, 5)
                .lineLimit(1)
            
            scoreMetric(label: "DIFF", value: score.difficulty, maxValue: score.maxDifficulty)
            
            if name != "TOSSES" && name != "JUMPS" {
                scoreMetric(
                    label: "DOD", value: score.degreeOfDifficulty,
                    maxValue: score.maxDegreeOfDifficulty
                )
                scoreMetric(
                    label: "MP", value: score.maxParticipationBonus,
                    maxValue: score.maxParticipationBonusPossible)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(Color.white.opacity(0.05))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
        )
        .fixedSize(horizontal: true, vertical: false)
    }
    
    private func scoreMetric(label: String, value: Double, maxValue: Double) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label)
                .font(.system(size: 8, weight: .bold, design: .monospaced))
                .foregroundColor(.white.opacity(0.5))
                .lineLimit(1)
            
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(String(format: "%.1f", value))
                    .font(.system(size: 20, weight: .bold, design: .monospaced))
                    .foregroundColor(colorForScore(value, max: maxValue))
                    .shadow(color: colorForScore(value, max: maxValue).opacity(0.7), radius: 5)
                    .lineLimit(1)
                
                Text("/")
                    .font(.system(size: 9, weight: .light, design: .monospaced))
                    .foregroundColor(.white.opacity(0.2))
                
                Text(String(format: "%.1f", maxValue))
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(.white.opacity(0.4))
                    .lineLimit(1)
            }
        }
    }
    
    private func colorForScore(_ value: Double, max: Double) -> Color {
        guard max > 0 else { return .white }
        let percent = value / max
        if percent >= 0.95 { return .green }
        if percent >= 0.7 { return .blue }
        if percent >= 0.4 { return .orange }
        return .red
    }
    
    // MARK: - Supporting Views
    
    struct ScoreboardGrid: Shape {
        func path(in rect: CGRect) -> Path {
            var path = Path()
            let step: CGFloat = 10
            
            for x in stride(from: 0, through: rect.width, by: step) {
                path.move(to: CGPoint(x: x, y: 0))
                path.addLine(to: CGPoint(x: x, y: rect.height))
            }
            
            for y in stride(from: 0, through: rect.height, by: step) {
                path.move(to: CGPoint(x: 0, y: y))
                path.addLine(to: CGPoint(x: rect.width, y: y))
            }
            
            return path
        }
    }
    
    private struct ContentWidthPreferenceKey: PreferenceKey {
        static var defaultValue: CGFloat = 0
        static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
            value = nextValue()
        }
    }
}

// MARK: - Preview

#Preview {
    ScoringTickerView(
        score: RoutineScore(
            standingTumbling: CategoryScore(
                difficulty: 3.5, degreeOfDifficulty: 0.4, maxParticipationBonus: 0.3,
                maxDifficulty: 5.0, maxDegreeOfDifficulty: 1.0, maxParticipationBonusPossible: 0.5),
            runningTumbling: CategoryScore(
                difficulty: 3.5, degreeOfDifficulty: 0.4, maxParticipationBonus: 0.3,
                maxDifficulty: 5.0, maxDegreeOfDifficulty: 1.0, maxParticipationBonusPossible: 0.5),
            stunts: CategoryScore(
                difficulty: 3.5, degreeOfDifficulty: 0.4, maxParticipationBonus: 0.3,
                maxDifficulty: 5.0, maxDegreeOfDifficulty: 1.0, maxParticipationBonusPossible: 0.5),
            tosses: CategoryScore(
                difficulty: 3.5, degreeOfDifficulty: 0.4, maxParticipationBonus: 0.3,
                maxDifficulty: 5.0, maxDegreeOfDifficulty: 1.0, maxParticipationBonusPossible: 0.5),
            jumps: CategoryScore(
                difficulty: 3.5, degreeOfDifficulty: 0.4, maxParticipationBonus: 0.3,
                maxDifficulty: 5.0, maxDegreeOfDifficulty: 1.0, maxParticipationBonusPossible: 0.5),
            pyramid: CategoryScore(
                difficulty: 3.5, degreeOfDifficulty: 0.4, maxParticipationBonus: 0.3,
                maxDifficulty: 5.0, maxDegreeOfDifficulty: 1.0, maxParticipationBonusPossible: 0.5)
        ))
}
