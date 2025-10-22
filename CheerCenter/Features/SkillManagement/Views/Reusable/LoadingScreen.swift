import SwiftUI

struct LoadingScreen: View {
    @State private var progress: Double = 0.0
    @State private var loadingText: String = "Initializing..."
    @State private var isAnimating = false
    
    let onComplete: () -> Void
    
    private let loadingSteps = [
        "Initializing...",
        "Loading Core Data...",
        "Setting up services...",
        "Preparing interface...",
        "Almost ready...",
    ]
    
    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                gradient: Gradient(colors: [
                    Color.blue.opacity(0.8),
                    Color.purple.opacity(0.6),
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            VStack(spacing: 30) {
                // App Logo/Icon area
                VStack(spacing: 20) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 80))
                        .foregroundColor(.white)
                        .scaleEffect(isAnimating ? 1.1 : 1.0)
                        .animation(
                            Animation.easeInOut(duration: 1.0)
                                .repeatForever(autoreverses: true),
                            value: isAnimating
                        )
                    
                    Text("CheerCenter")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                }
                
                // Progress section
                VStack(spacing: 20) {
                    // Progress bar
                    VStack(spacing: 10) {
                        ProgressView(value: progress, total: 1.0)
                            .progressViewStyle(LinearProgressViewStyle(tint: .white))
                            .scaleEffect(x: 1, y: 2, anchor: .center)
                            .frame(width: 250)
                        
                        Text("\(Int(progress * 100))%")
                            .font(.headline)
                            .foregroundColor(.white)
                    }
                    
                    // Loading text
                    Text(loadingText)
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.9))
                        .multilineTextAlignment(.center)
                        .animation(.easeInOut(duration: 0.5), value: loadingText)
                }
                
                // Spinning indicator
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    .scaleEffect(1.2)
            }
        }
        .onAppear {
            startLoadingSequence()
        }
    }
    
    private func startLoadingSequence() {
        isAnimating = true
        
        // Simulate loading steps with realistic timing
        let stepDuration: Double = 0.8
        let totalSteps = loadingSteps.count
        
        for (index, step) in loadingSteps.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(index) * stepDuration) {
                withAnimation(.easeInOut(duration: 0.3)) {
                    loadingText = step
                    progress = Double(index + 1) / Double(totalSteps)
                }
            }
        }
        
        // Complete loading after all steps
        DispatchQueue.main.asyncAfter(deadline: .now() + Double(totalSteps) * stepDuration + 0.5) {
            withAnimation(.easeInOut(duration: 0.5)) {
                progress = 1.0
                loadingText = "Ready!"
            }
            
            // Call completion after a brief delay
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                onComplete()
            }
        }
    }
}

// Preview
struct LoadingScreen_Previews: PreviewProvider {
    static var previews: some View {
        LoadingScreen {
            print("Loading complete!")
        }
    }
}
