//
//  CategoryScoreRow.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import SwiftUI

struct CategoryScoreRow: View {
    let title: String
    let score: Double
    let teamSize: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                    .font(.headline)
                Spacer()
                Text(String(format: "%.2f", score))
                    .font(.headline)
                    .fontWeight(.bold)
            }
            ProgressView(value: score, total: Double(teamSize) * 10)
                .progressViewStyle(LinearProgressViewStyle(tint: .accentColor))
        }
    }
}
