//
//  SkillTypeInfo.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import Foundation

// MARK: - Skill Type Info

/// Consolidated information about a skill's type and quantity
struct SkillTypeInfo {
    let type: SkillQuantityType
    let currentQuantity: Int
    let quantityLabel: String
    let quantityUnit: String
}
