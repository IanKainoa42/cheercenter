import Foundation

// MARK: - Jump Block Types

/// Represents the type of jump block configuration a coach can choose
public enum JumpBlockType: String, CaseIterable, Codable, Sendable {
    case triple = "Triple Jump"  // 3 connected jumps
    case doublePlusSingle = "Double + Single"  // 2 connected + 1 separate
    case doubleOnly = "Double Jump"  // 2 connected jumps (scores 1.5)

    var description: String {
        switch self {
        case .triple:
            return "3 connected jumps"
        case .doublePlusSingle:
            return "2 connected + 1 separate"
        case .doubleOnly:
            return "2 connected jumps"
        }
    }

    var totalJumps: Int {
        switch self {
        case .triple, .doublePlusSingle:
            return 3
        case .doubleOnly:
            return 2
        }
    }

    var maxPossibleScore: Double {
        switch self {
        case .triple, .doublePlusSingle:
            return 2.0  // Can achieve max if variety requirement met
        case .doubleOnly:
            return 1.5  // Max for 2 jumps
        }
    }
}

// MARK: - Jump Block Configuration

/// Represents a complete jump block configuration with selected jumps
public struct JumpBlockConfiguration: Codable, Equatable, Sendable {
    public var blockType: JumpBlockType
    public var jump1: String  // First jump (always required)
    public var jump2: String  // Second jump (always required)
    public var jump3: String?  // Third jump (only for triple or doublePlusSingle)

    public init(
        blockType: JumpBlockType = .triple,
        jump1: String = "",
        jump2: String = "",
        jump3: String? = nil
    ) {
        self.blockType = blockType
        self.jump1 = jump1
        self.jump2 = jump2
        self.jump3 = jump3
    }

    // MARK: - Computed Properties

    /// All selected jumps (non-empty)
    public var selectedJumps: [String] {
        [jump1, jump2, jump3]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
    }

    /// Number of unique jump types selected
    public var uniqueJumpTypes: Int {
        Set(selectedJumps.map { $0.lowercased() }).count
    }

    /// Whether the configuration meets the variety requirement (2+ different types)
    public var hasVariety: Bool {
        uniqueJumpTypes >= 2
    }

    /// Total number of jumps in this configuration
    public var totalJumps: Int {
        selectedJumps.count
    }

    /// Whether the configuration is complete (all required jumps selected)
    public var isComplete: Bool {
        switch blockType {
        case .triple, .doublePlusSingle:
            return !jump1.isEmpty && !jump2.isEmpty && (jump3 != nil && !jump3!.isEmpty)
        case .doubleOnly:
            return !jump1.isEmpty && !jump2.isEmpty
        }
    }

    /// Calculate the expected score for this configuration
    public var expectedScore: Double {
        guard isComplete else { return 0.5 }

        switch blockType {
        case .triple, .doublePlusSingle:
            return hasVariety ? 2.0 : 1.5
        case .doubleOnly:
            return 1.5
        }
    }

    /// Warning message if configuration has issues
    public var warningMessage: String? {
        guard isComplete else { return nil }

        if blockType != .doubleOnly && !hasVariety {
            return "All jumps are the same type. Add variety for +0.5 points!"
        }
        return nil
    }
}

// MARK: - Standard Jump Options

/// Standard jump options available for selection
public struct JumpOptions {
    public static let standardJumps: [String] = [
        "Toe Touch",
        "Pike Jump",
        "Left Hurdler",
        "Right Hurdler",
        "Tuck Jump",
        "Spread Eagle",
        "Double Nine",
        "Herkie",
    ]
}
