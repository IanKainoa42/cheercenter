//
//  OnboardingView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import SwiftUI

/// A lightweight onboarding screen for first-time users.
struct OnboardingView: View {
    let onComplete: () -> Void

    @Environment(\.dismiss) private var dismiss

    private let steps: [OnboardingStep] = [
        OnboardingStep(
            id: "team",
            icon: "person.3.fill",
            title: "Add your team",
            subtitle: "Set the roster and level."
        ),
        OnboardingStep(
            id: "skills",
            icon: "star.circle.fill",
            title: "Track skills",
            subtitle: "Log progress as they learn."
        ),
        OnboardingStep(
            id: "routines",
            icon: "list.bullet.rectangle",
            title: "Build routines",
            subtitle: "Keep sections organized."
        ),
    ]

    var body: some View {
        ZStack {
            AppConfiguration.Colors.background
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: AppConfiguration.UI.largePadding) {
                    headerSection

                    VStack(spacing: AppConfiguration.UI.mediumPadding) {
                        ForEach(steps) { step in
                            OnboardingStepRow(step: step)
                        }
                    }

                    Spacer(minLength: AppConfiguration.UI.largePadding)

                    VStack(spacing: AppConfiguration.UI.smallPadding) {
                        Button("Get Started") {
                            completeOnboarding()
                        }
                        .appPrimaryButtonStyle()

                        Button("Skip for now") {
                            completeOnboarding()
                        }
                        .appSecondaryButtonStyle()
                    }
                }
                .padding(.horizontal, AppConfiguration.UI.largePadding)
                .padding(.top, AppConfiguration.UI.largePadding)
                .padding(.bottom, AppConfiguration.UI.largePadding * 2)
            }
        }
        .interactiveDismissDisabled()
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: AppConfiguration.UI.smallPadding) {
            Text("Welcome to CheerCenter")
                .font(.largeTitle.weight(.semibold))

            Text("Three quick things to get started.")
                .font(.body)
                .foregroundColor(.secondary)
        }
    }

    private func completeOnboarding() {
        onComplete()
        dismiss()
    }
}

private struct OnboardingStep: Identifiable {
    let id: String
    let icon: String
    let title: String
    let subtitle: String
}

private struct OnboardingStepRow: View {
    let step: OnboardingStep

    var body: some View {
        HStack(alignment: .top, spacing: AppConfiguration.UI.mediumPadding) {
            Image(systemName: step.icon)
                .font(.title2)
                .foregroundColor(AppConfiguration.Colors.primary)
                .frame(width: 36, height: 36)
                .background(AppConfiguration.Colors.secondaryBackground)
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: AppConfiguration.UI.smallPadding / 2) {
                Text(step.title)
                    .font(.headline)
                    .foregroundColor(AppConfiguration.Colors.text)

                Text(step.subtitle)
                    .font(.subheadline)
                    .foregroundColor(AppConfiguration.Colors.secondaryText)
            }
        }
        .padding(AppConfiguration.UI.mediumPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppConfiguration.Colors.cardBackground)
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
        .overlay(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                .stroke(AppConfiguration.Colors.border, lineWidth: 1)
        )
    }
}

#Preview {
    OnboardingView {}
}
