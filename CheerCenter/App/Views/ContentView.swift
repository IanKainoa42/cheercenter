import SwiftUI

/// Main content view that handles team selection and workspace navigation
struct ContentView: View {
    @EnvironmentObject private var appState: AppStateManager
    @AppStorage("OnboardingCompleted") private var onboardingCompleted = false
    @AppStorage("OnboardingResetPending") private var onboardingResetPending = false
    @AppStorage("OnboardingPresenting") private var onboardingPresenting = false
    @AppStorage("useRedesignedUI") private var useRedesignedUI = false
    @State private var shouldShowOnboarding = false

    // Deferred ViewModel loading for faster app launch
    @State private var viewModelsLoaded = false

    var body: some View {
        if useRedesignedUI {
            RedesignedRootView()
        } else {
            Group {
                if let selectedTeam = appState.selectedTeam {
                    TeamWorkspaceView(team: selectedTeam)
                } else {
                    TeamSelectionView { [weak appState] team in
                        appState?.switchTeam(team)
                    }
                }
            }
            .brandScreenBackground()
            .brandAccentTint()
            .environmentObject(appState.globalUIState)
            // Only inject ViewModels after initial render for faster launch
            .modifier(DeferredViewModelInjection(isLoaded: viewModelsLoaded))
            .fullScreenCover(isPresented: $shouldShowOnboarding) {
                OnboardingView {
                    onboardingCompleted = true
                    onboardingResetPending = false
                    shouldShowOnboarding = false
                }
            }
            .alert("Error", isPresented: $appState.globalUIState.showingError) {
                Button("OK") { appState.globalUIState.dismissError() }
            } message: {
                Text(appState.globalUIState.error?.localizedDescription ?? "An unknown error occurred")
            }
            .onAppear {
                updateOnboardingState()
            }
            .onChange(of: onboardingResetPending) { _, newValue in
                if newValue {
                    onboardingResetPending = false
                    shouldShowOnboarding = true
                    return
                }
                updateOnboardingState()
            }
            .onChange(of: onboardingCompleted) { _, _ in
                updateOnboardingState()
            }
            .onChange(of: shouldShowOnboarding) { _, newValue in
                onboardingPresenting = newValue
            }
            .task {
                // Defer ViewModel loading to after first frame renders
                if !viewModelsLoaded {
                    // Small delay to let UI render first
                    try? await Task.sleep(nanoseconds: 50_000_000)  // 50ms
                    viewModelsLoaded = true
                }
            }
        }
    }

    private func updateOnboardingState() {
        shouldShowOnboarding = !onboardingCompleted || onboardingResetPending
        onboardingPresenting = shouldShowOnboarding
    }
}

/// ViewModifier that injects ViewModels only after they're needed
private struct DeferredViewModelInjection: ViewModifier {
    let isLoaded: Bool

    func body(content: Content) -> some View {
        if isLoaded {
            content
                .environmentObject(DependencyContainer.shared.athleteViewModel)
                .environmentObject(DependencyContainer.shared.stuntGroupViewModel)
                .environmentObject(DependencyContainer.shared.routineViewModel)
                .environmentObject(DependencyContainer.shared.practiceTrackerViewModel)
                .environmentObject(DependencyContainer.shared.skillViewModel)
        } else {
            content
        }
    }
}

// MARK: - View Extensions

extension View {
    // environmentObjects(from:) removed as it's no longer needed
}

#Preview {
    ContentView()
        .environmentObject(AppStateManager())
}
