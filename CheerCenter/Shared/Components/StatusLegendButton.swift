//
//  StatusLegendButton.swift
//  CheerCenter
//
//  Created by Ian Richardson on 4/9/26.
//

import SwiftUI

/// A reusable info button that presents a status color legend as a sheet.
/// Use this wherever colored status dots appear without an inline legend.
struct StatusLegendButton<Legend: View>: View {
    @State private var showingLegend = false
    let legend: () -> Legend

    init(@ViewBuilder legend: @escaping () -> Legend) {
        self.legend = legend
    }

    var body: some View {
        Button {
            showingLegend = true
        } label: {
            Image(systemName: "info.circle")
                .accessibilityHidden(true)
                .font(.body)
                .foregroundColor(.secondary)
        }
        .accessibilityLabel("Show color legend")
        .sheet(isPresented: $showingLegend) {
            NavigationStack {
                ScrollView {
                    legend()
                        .padding()
                }
                .navigationTitle("Legend")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") {
                            showingLegend = false
                        }
                        .fontWeight(.bold)
                    }
                }
            }
            .presentationDetents([.medium])
        }
    }
}

#Preview {
    StatusLegendButton {
        PerformanceStatusLegendView()
    }
}
