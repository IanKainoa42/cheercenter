//
//  ActionButtonView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import SwiftUI

// MARK: - Action Button View

/// Reusable button component with consistent styling, loading states, and optional icons
struct ActionButtonView: View {
    let title: String
    let action: () -> Void
    let style: ButtonStyle
    let isLoading: Bool
    let isDisabled: Bool
    let iconName: String?
    
    enum ButtonStyle {
        case primary
        case secondary
        case destructive
    }
    
    init(
        title: String,
        action: @escaping () -> Void,
        style: ButtonStyle = .primary,
        isLoading: Bool = false,
        isDisabled: Bool = false,
        iconName: String? = nil
    ) {
        self.title = title
        self.action = action
        self.style = style
        self.isLoading = isLoading
        self.isDisabled = isDisabled
        self.iconName = iconName
    }
    
    var body: some View {
        Button(action: action) {
            HStack {
                if isLoading {
                    ProgressView()
                        .scaleEffect(0.8)
                        .progressViewStyle(CircularProgressViewStyle(tint: textColor))
                } else if let iconName = iconName {
                    brandIcon(for: iconName)
                        .accessibilityHidden(true)
                }
                
                Text(isLoading ? "Loading..." : title)
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(backgroundColor)
            .foregroundColor(textColor)
            .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
        }
        .disabled(isDisabled || isLoading)
        .opacity(isDisabled ? 0.6 : 1.0)
        // Ensure screen readers read the action name even when loading
        .accessibilityLabel(title)
        // Inform users of the loading state
        .accessibilityValue(isLoading ? "Loading" : "")
        // Combine traits if needed, though Button trait is automatic
    }
    
    private var backgroundColor: Color {
        switch style {
        case .primary:
            return AppConfiguration.Colors.primary
        case .secondary:
            return AppConfiguration.Colors.tertiaryBackground
        case .destructive:
            return AppConfiguration.Colors.error
        }
    }
    
    private var textColor: Color {
        switch style {
        case .primary, .destructive:
            return BrandIconColor.onBrandFill
        case .secondary:
            return AppConfiguration.Colors.text
        }
    }

    @ViewBuilder
    private func brandIcon(for iconName: String) -> some View {
        let size: CGFloat = 18
        if style == .primary || style == .destructive,
           let mapped = BrandIcon.legacyOrNil(systemName: iconName) {
            BrandIconView(icon: mapped, size: size, tint: BrandIconColor.onBrandFill)
        } else if let mapped = BrandIcon.legacyOrNil(systemName: iconName) {
            BrandIconView(icon: mapped, size: size)
        } else {
            BrandSystemImage(name: iconName, size: size)
        }
    }
}
