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
    @State private var selectedStepIndex = 0

    private let steps: [OnboardingStep] = [
        OnboardingStep(
            id: "welcome",
            icon: .checkmark,
            title: "Welcome to CheerCenter",
            subtitle: "Everything you need for team setup, skills, and routine tracking.",
            accentColor: AppConfiguration.Colors.primary,
            details: [
                "Start fast with a clean setup flow.",
                "Use one workspace for roster and routine progress.",
            ]
        ),
        OnboardingStep(
            id: "team",
            icon: .emptyTeam,
            title: "Add your team",
            subtitle: "Set your roster and level first so reports stay organized.",
            accentColor: BrandTheme.ColorToken.ink,
            details: [
                "Create athletes in seconds.",
                "Assign levels and keep roster data consistent.",
            ]
        ),
        OnboardingStep(
            id: "skills",
            icon: .skills,
            title: "Track skills",
            subtitle: "Log attempts and progress while athletes are fresh from reps.",
            accentColor: BrandTheme.ColorToken.gold,
            details: [
                "Capture clean reps and misses quickly.",
                "Spot trends before comp day.",
            ]
        ),
        OnboardingStep(
            id: "routines",
            icon: .routine,
            title: "Build routines",
            subtitle: "Organize sections, update counts, and keep everyone in sync.",
            accentColor: BrandTheme.ColorToken.success,
            details: [
                "Review sections with clear structure.",
                "See what changed at a glance.",
            ]
        ),
    ]

    var body: some View {
        ZStack {
            AppConfiguration.Colors.background
                .ignoresSafeArea()

            VStack(spacing: AppConfiguration.UI.largePadding) {
                BrandLockupView(style: .horizontal, markHeight: 44, wordmarkSize: 24, showsTagline: true)
                    .frame(maxWidth: .infinity, alignment: .leading)

                headerSection

                tutorialPager

                pageIndicator

                actionSection
            }
            .padding(.horizontal, AppConfiguration.UI.largePadding)
            .padding(.vertical, AppConfiguration.UI.largePadding)
        }
        .interactiveDismissDisabled()
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: AppConfiguration.UI.smallPadding) {
            Text("Get set up in under a minute")
                .font(.title2.weight(.semibold))
                .foregroundColor(AppConfiguration.Colors.text)

            Text("Swipe through the quick tutorial, then start coaching.")
                .font(.body)
                .foregroundColor(AppConfiguration.Colors.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var tutorialPager: some View {
        TabView(selection: $selectedStepIndex) {
            ForEach(Array(steps.enumerated()), id: \.element.id) { index, step in
                OnboardingStepCard(step: step)
                    .tag(index)
                    .padding(.bottom, AppConfiguration.UI.smallPadding)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .frame(maxWidth: .infinity)
        .frame(height: 330)
    }

    private var pageIndicator: some View {
        HStack(spacing: AppConfiguration.UI.smallPadding) {
            ForEach(steps.indices, id: \.self) { index in
                Capsule()
                    .fill(index == selectedStepIndex ? AppConfiguration.Colors.primary : AppConfiguration.Colors.border)
                    .frame(width: index == selectedStepIndex ? 24 : 10, height: 10)
                    .animation(.easeInOut(duration: 0.2), value: selectedStepIndex)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Tutorial progress")
        .accessibilityValue("Step \(selectedStepIndex + 1) of \(steps.count)")
    }

    private var actionSection: some View {
        VStack(spacing: AppConfiguration.UI.smallPadding) {
            Button(selectedStepIndex == steps.count - 1 ? "Get Started" : "Next") {
                handlePrimaryAction()
            }
            .font(.headline)
            .frame(minHeight: 52)
            .appPrimaryButtonStyle()
            .accessibilityHint(selectedStepIndex == steps.count - 1 ? "Completes onboarding" : "Shows next tutorial step")

            Button("Skip for now") {
                completeOnboarding()
            }
            .font(.subheadline.weight(.medium))
            .frame(minHeight: 48)
            .appSecondaryButtonStyle()
            .accessibilityHint("Skips onboarding and opens the app")
        }
    }

    private func handlePrimaryAction() {
        let nextIndex = selectedStepIndex + 1
        guard nextIndex < steps.count else {
            completeOnboarding()
            return
        }

        withAnimation(.easeInOut(duration: 0.25)) {
            selectedStepIndex = nextIndex
        }
    }

    private func completeOnboarding() {
        onComplete()
        dismiss()
    }
}

private struct OnboardingStep: Identifiable {
    let id: String
    let icon: BrandIcon
    let title: String
    let subtitle: String
    let accentColor: Color
    let details: [String]
}

private struct OnboardingStepCard: View {
    let step: OnboardingStep

    var body: some View {
        VStack(alignment: .leading, spacing: AppConfiguration.UI.mediumPadding) {
            HStack(spacing: AppConfiguration.UI.mediumPadding) {
                BrandIconView(icon: step.icon, size: 26)
                    .frame(width: 48, height: 48)
                    .background(AppConfiguration.Colors.secondaryBackground)
                    .clipShape(RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius))

                Text(step.title)
                    .font(.headline)
                    .foregroundColor(AppConfiguration.Colors.text)
                    .multilineTextAlignment(.leading)
            }

            Text(step.subtitle)
                .font(.body)
                .foregroundColor(AppConfiguration.Colors.secondaryText)

            Divider()
                .overlay(AppConfiguration.Colors.border)

            VStack(alignment: .leading, spacing: AppConfiguration.UI.smallPadding) {
                ForEach(step.details, id: \.self) { detail in
                    Label {
                        Text(detail)
                            .foregroundColor(AppConfiguration.Colors.text)
                            .font(.subheadline.weight(.medium))
                    } icon: {
                        BrandIconView(icon: .checkmark, size: 16)
                    }
                        .labelStyle(.titleAndIcon)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(AppConfiguration.UI.largePadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(AppConfiguration.Colors.cardBackground)
        .overlay(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.largeCornerRadius)
                .stroke(AppConfiguration.Colors.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: AppConfiguration.UI.largeCornerRadius))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(step.title)
        .accessibilityValue(step.subtitle)
    }
}

#Preview {
    OnboardingView {}
}
