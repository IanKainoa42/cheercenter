//
//  ScoresheetPDFExporter.swift
//  CheerCenter
//

import CheerRulesKit
import SwiftUI
import UIKit

enum ScoresheetPDFExporter {
    static func export(team: ScoreboardTeam, evaluation: ScoreboardEvaluation) -> URL? {
        let pageRect = CGRect(x: 0, y: 0, width: 612, height: 792)  // US Letter
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)

        let sanitizedName = team.name
            .replacingOccurrences(of: " ", with: "_")
            .replacingOccurrences(of: "/", with: "-")
        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("CheerCenter_\(sanitizedName)_L\(team.level).pdf")

        do {
            try renderer.writePDF(to: fileURL) { context in
                context.beginPage()
                drawPage(in: pageRect, team: team, eval: evaluation)
            }
            return fileURL
        } catch {
            AppLogger.error("PDF export failed: \(error.localizedDescription)", category: .ui)
            return nil
        }
    }

    private static func drawPage(
        in rect: CGRect,
        team: ScoreboardTeam,
        eval: ScoreboardEvaluation
    ) {
        let margin: CGFloat = 40
        var y: CGFloat = 40
        let contentWidth = rect.width - margin * 2

        let titleAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 22, weight: .bold),
            .foregroundColor: UIColor.label,
        ]
        let subtitleAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 11, weight: .medium),
            .foregroundColor: UIColor.secondaryLabel,
        ]
        let sectionAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 12, weight: .heavy),
            .foregroundColor: UIColor.label,
        ]
        let bodyAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 10, weight: .regular),
            .foregroundColor: UIColor.label,
        ]
        let boldBodyAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 10, weight: .semibold),
            .foregroundColor: UIColor.label,
        ]
        let accentAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.monospacedDigitSystemFont(ofSize: 24, weight: .heavy),
            .foregroundColor: UIColor(red: 158.0 / 255.0, green: 27.0 / 255.0, blue: 50.0 / 255.0, alpha: 1.0),
        ]

        // Header
        NSString(string: "\(team.name) — Level \(team.level) Difficulty Scoresheet")
            .draw(at: CGPoint(x: margin, y: y), withAttributes: titleAttrs)
        let scoreStr = String(format: "%.1f / %.1f", eval.totalScore, eval.maxPossibleScore)
        let scoreSize = NSString(string: scoreStr).size(withAttributes: accentAttrs)
        NSString(string: scoreStr).draw(
            at: CGPoint(x: rect.width - margin - scoreSize.width, y: y - 2),
            withAttributes: accentAttrs
        )
        y += 30

        let dateString = DateFormatter.localizedString(from: Date(), dateStyle: .medium, timeStyle: .none)
        let thresholdLine = "Floor Size: \(eval.teamSize) athletes  •  "
            + "Building Groups (MAJ/MOST/MAX): \(eval.thresholds.buildingMajority)/\(eval.thresholds.buildingMost)/\(eval.thresholds.buildingMax)  •  "
            + "Tumbling (MAJ/MOST/MAX): \(eval.thresholds.tumblingMajority)/\(eval.thresholds.tumblingMost)/\(eval.thresholds.tumblingMax)  •  "
            + "Generated \(dateString)"
        NSString(string: thresholdLine)
            .draw(in: CGRect(x: margin, y: y, width: contentWidth, height: 28), withAttributes: subtitleAttrs)
        y += 32

        drawDivider(atY: y, margin: margin, width: contentWidth)
        y += 14

        // Category Breakdown Table
        NSString(string: "CATEGORY BREAKDOWN")
            .draw(at: CGPoint(x: margin, y: y), withAttributes: sectionAttrs)
        y += 18

        for catEval in eval.categories {
            let line = "\(catEval.category.displayName)"
            NSString(string: line).draw(at: CGPoint(x: margin, y: y), withAttributes: boldBodyAttrs)

            let detail: String
            if catEval.showsExtendedMetrics {
                detail = String(
                    format: "DIFF %.1f/%.1f   DoD %.1f/%.1f   MP %.1f/%.1f   TOTAL %.1f / %.1f",
                    catEval.score.difficulty, catEval.score.maxDifficulty,
                    catEval.score.degreeOfDifficulty, catEval.score.maxDegreeOfDifficulty,
                    catEval.score.maxParticipationBonus, catEval.score.maxParticipationBonusPossible,
                    catEval.score.total, catEval.score.maxTotal
                )
            } else {
                detail = String(format: "DIFF %.1f / %.1f", catEval.score.total, catEval.score.maxTotal)
            }
            let detailSize = NSString(string: detail).size(withAttributes: bodyAttrs)
            NSString(string: detail).draw(
                at: CGPoint(x: rect.width - margin - detailSize.width, y: y),
                withAttributes: bodyAttrs
            )
            y += 16

            // List skills in category
            if catEval.category == .jumps {
                if team.jumpBlock.isComplete {
                    let jumpDesc = "  • \(team.jumpBlock.blockType.rawValue): \(team.jumpBlock.selectedJumps.joined(separator: " → "))"
                    NSString(string: jumpDesc)
                        .draw(in: CGRect(x: margin, y: y, width: contentWidth, height: 15), withAttributes: subtitleAttrs)
                    y += 14
                }
            } else {
                let unit = eval.thresholds.unitLabel(for: catEval.category)
                for skill in team.skills(in: catEval.category).prefix(6) {
                    let skillLine = "  • [\(skill.tier.rawValue)] \(skill.name) (\(skill.count) \(unit))"
                    NSString(string: skillLine)
                        .draw(in: CGRect(x: margin, y: y, width: contentWidth, height: 15), withAttributes: subtitleAttrs)
                    y += 13
                }
            }
            y += 6
            if y > rect.height - 160 { break }
        }

        // Upgrade Playbook
        if !eval.upgrades.isEmpty && y < rect.height - 90 {
            drawDivider(atY: y, margin: margin, width: contentWidth)
            y += 12
            NSString(string: String(format: "POINTS LEFT ON THE TABLE (+%.1f AVAILABLE)", eval.pointsLeftOnTable))
                .draw(at: CGPoint(x: margin, y: y), withAttributes: sectionAttrs)
            y += 18

            for upgrade in eval.upgrades.prefix(5) {
                if y > rect.height - 45 { break }
                let upgradeLine = String(
                    format: "+%.1f  [%@]  %@",
                    upgrade.potentialGain,
                    upgrade.category.displayName,
                    upgrade.title
                )
                NSString(string: upgradeLine)
                    .draw(in: CGRect(x: margin, y: y, width: contentWidth, height: 15), withAttributes: boldBodyAttrs)
                y += 15
            }
        }
    }

    private static func drawDivider(atY y: CGFloat, margin: CGFloat, width: CGFloat) {
        let path = UIBezierPath()
        path.move(to: CGPoint(x: margin, y: y))
        path.addLine(to: CGPoint(x: margin + width, y: y))
        UIColor.separator.setStroke()
        path.lineWidth = 0.75
        path.stroke()
    }
}

struct PDFShareSheet: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
