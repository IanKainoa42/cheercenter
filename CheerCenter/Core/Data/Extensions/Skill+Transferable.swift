//
//  Skill+Transferable.swift
//  CheerCenter
//
//  Adds drag-and-drop support for Skill objects
//

import CoreData
import SwiftUI
import UniformTypeIdentifiers

// MARK: - Custom UTType for Skill

extension UTType {
    /// Custom UTType for Skill objects, used for drag-and-drop within the app
    static let skill = UTType(exportedAs: "com.cheercenter.skill")
}

// MARK: - Transfer Data Model

/// Codable wrapper for Skill transfer data
/// Contains the Core Data object ID URI for resolving the skill on drop
public struct SkillTransferData: Codable, Transferable {
    let objectIDURI: URL

    public static var transferRepresentation: some TransferRepresentation {
        CodableRepresentation(contentType: .skill)
    }
}

// MARK: - Skill Extension

extension Skill {
    /// Create transfer data from this skill for drag-and-drop
    var transferData: SkillTransferData {
        SkillTransferData(objectIDURI: objectID.uriRepresentation())
    }
}

// MARK: - Skill Drag Provider

/// Helper view modifier to make skill rows draggable
struct SkillDraggable: ViewModifier {
    let skill: Skill

    func body(content: Content) -> some View {
        content
            .draggable(skill.transferData)
    }
}

extension View {
    /// Make a view draggable for a skill
    func skillDraggable(_ skill: Skill) -> some View {
        modifier(SkillDraggable(skill: skill))
    }
}
