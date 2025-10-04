//
//  ButtonStyles.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import SwiftUI

// MARK: - Button Styles

/// Quantity button style for quantity controls
struct QuantityButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.title2)
            .fontWeight(.bold)
            .foregroundColor(.blue)
            .frame(width: 44, height: 44)
            .background(
                Circle()
                    .fill(Color.blue.opacity(0.1))
                    .overlay(
                        Circle()
                            .stroke(Color.blue, lineWidth: 2)
                    )
            )
            .scaleEffect(configuration.isPressed ? 0.9 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}
