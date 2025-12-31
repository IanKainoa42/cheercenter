import Foundation

// MARK: - Tagging Service

/// Service responsible for analyzing skill data and generating semantic tags
/// This service is designed to be robust against ambiguous naming (e.g. "Toss Extension" is a stunt, not a toss)
public struct TaggingService {

    // Define keywords that strongly suggest a stunt context
    // Used for both identifying stunts and excluding them from toss categorization
    private static let stuntKeywords = [
        "extension", "lib", "stunt", "hands", "press", "chair",
        "shoulder", "walk in", "mount", "cupie", "platform", "thigh stand"
    ]

    // Strong Toss Indicators
    private static let tossKeywords = ["basket", "straight ride", "ball out", "x-out", "x out", "pretty girl"]

    /// Generates a set of tags for a given skill based on its metadata
    /// - Parameters:
    ///   - name: The raw name of the skill
    ///   - category: The category string (e.g. "Stunts", "Running Tumbling"). Optional/Hint.
    ///   - difficulty: The difficulty classification (e.g. "Elite", "Advanced")
    ///   - level: The numeric level (1-7)
    /// - Returns: A set of semantically relevant SkillTag objects
    public static func generateTags(
        for name: String, category: String, difficulty: String, level: Int
    ) -> Set<SkillTag> {
        var tags = Set<SkillTag>()
        let lowerName = name.lowercased()
        let lowerCategory = category.lowercased()

        // 1. Basic Level & Difficulty
        tags.insert(.level(level))

        if !difficulty.isEmpty {
            // Clean up difficulty string if needed
            let cleanDifficulty: String
            if difficulty.localizedCaseInsensitiveContains("Elite") {
                cleanDifficulty = "Elite"
            } else if difficulty.localizedCaseInsensitiveContains("Advanced") {
                cleanDifficulty = "Advanced"
            } else {
                cleanDifficulty = "Level Appropriate"
            }
            tags.insert(.difficulty(cleanDifficulty))
        }

        // 2. Structural Category - with Disambiguation Logic

        // Helper to check words
        func has(_ word: String, in text: String) -> Bool {
            return text.contains(word)
        }

        let isExplicitStunt = lowerCategory.contains("stunt")
        let isExplicitPyramid = lowerCategory.contains("pyramid")
        let isExplicitToss = lowerCategory.contains("toss")
        let isExplicitJump = lowerCategory.contains("jump")
        let isExplicitTumbling = lowerCategory.contains("tumbling")

        // --- STUNTS ---
        var isStunt = false
        if isExplicitStunt {
            isStunt = true
        } else if !isExplicitToss && !isExplicitJump && !isExplicitTumbling && !isExplicitPyramid {
            // Inference if category is unknown/empty
            if stuntKeywords.contains(where: { has($0, in: lowerName) }) {
                isStunt = true
            }
        }

        if isStunt {
            tags.insert(.stunt)
        }

        // --- PYRAMIDS ---
        if isExplicitPyramid || (!isExplicitStunt && has("pyramid", in: lowerName)) {
            tags.insert(.pyramid)
        }

        // --- TOSSES ---
        // Crucial disambiguation: "Toss Extension" (Stunt) vs "Basket Toss" (Toss)
        // If category explicitly says Toss, we trust it mostly, UNLESS it's clearly a stunt name that uses "toss" as a verb (e.g. "Toss Hands")
        // But usually explicit category from Markdown is reliable (e.g. comes from TOSSES section).
        // The problem is when we GUESS based on name.

        var isToss = false
        if isExplicitToss {
            isToss = true
        } else if !isExplicitStunt && !isExplicitPyramid && !isExplicitJump && !isExplicitTumbling {
            // Inference: Only count as toss if it looks like a basket toss

            if tossKeywords.contains(where: { has($0, in: lowerName) })
                || (has("kick", in: lowerName) && has("toss", in: lowerName))
            {
                isToss = true
            } else if has("toss", in: lowerName) {
                // Ambiguous "toss" keyword.
                // It could be a stunt ("Toss Hands") or a toss ("Pike Toss").

                // Exclude known stunt phrases using the stuntKeywords list
                if stuntKeywords.contains(where: { has($0, in: lowerName) }) {
                    isToss = false
                } else {
                    // Default to toss if "toss" is found and no stunt indicators are present
                    // This handles things like "Pike Toss", "Tuck Toss" where "Pike"/"Tuck" aren't specific to tosses but aren't stunts either.
                    isToss = true
                }
            }
        }

        if isToss {
            tags.insert(.toss)
        }

        // --- JUMPS ---
        // Disambiguation: "Pike" (Toss) vs "Pike Jump" (Jump)
        // We solved "Pike Jump" renaming, but let's be robust.
        var isJump = false
        if isExplicitJump {
            isJump = true
        } else if lowerName.contains("jump") || lowerName.contains("toe touch")
            || lowerName.contains("hurdler")
        {
            isJump = true
        }

        if isJump {
            tags.insert(.jump)
        }

        // --- TUMBLING ---
        var isTumbling = false
        if isExplicitTumbling {
            isTumbling = true
        } else if !isExplicitStunt && !isExplicitToss && !isExplicitJump && !isExplicitPyramid {
            if has("roll", in: lowerName) || has("handspring", in: lowerName)
                || has("walkover", in: lowerName) || has("cartwheel", in: lowerName)
                || has("round off", in: lowerName)
            {
                isTumbling = true
            }
        }

        if isTumbling {
            tags.insert(.tumbling)
            if lowerCategory.contains("standing") || has("standing", in: lowerName) {
                tags.insert(.standing)
            } else if lowerCategory.contains("running") || has("running", in: lowerName)
                || has("round off", in: lowerName)
            {
                tags.insert(.running)
            } else if has("back handspring", in: lowerName) && !has("round off", in: lowerName) {
                // heuristic: simple BHS often standing if not preceded by RO
                tags.insert(.standing)
            }
        }

        // SPECIAL CASE: Hybrid Skills (e.g. Jumps + Tumbling)
        // If we identified it as a jump above (e.g. has "Toe Touch"), but it also has tumbling keywords
        if isJump && (has("handspring", in: lowerName) || has("tuck", in: lowerName)) {
            tags.insert(.tumbling)
            tags.insert(.standing)  // Hybrid jumps are usually standing tumbling
        }

        // 3. Attribute Extraction (Stunts/Tosses mostly)

        func nameHas(_ word: String) -> Bool {
            return lowerName.contains(word)
        }

        // Heights
        if nameHas("ground level") || nameHas("ground") { tags.insert(.groundLevel) }
        if nameHas("waist level") { tags.insert(.waistLevel) }
        if nameHas("prep level") || nameHas("prep") { tags.insert(.prepLevel) }
        if nameHas("extended") || nameHas("extension") { tags.insert(.extendedLevel) }

        // Attributes
        if nameHas("bracer") || nameHas("assisted") { tags.insert(.assisted) }
        if nameHas("inversion") || nameHas("inverted") || nameHas("handstand") {
            tags.insert(.inversion)
        }
        if nameHas("release") || nameHas("switch up") || nameHas("tic toc") || nameHas("ball up") {
            tags.insert(.release)
        }
        if nameHas("dismount") || nameHas("cradle") || nameHas("pop off") { tags.insert(.dismount) }
        if nameHas("coed") { tags.insert(.coed) }

        // Specific Types
        if nameHas("tic toc") { tags.insert(.ticToc) }
        if nameHas("switch up") { tags.insert(.switchUp) }
        if nameHas("lib") { tags.insert(.lib) }
        if nameHas("body position") || nameHas("arabesque") || nameHas("scale")
            || nameHas("heel stretch")
            || nameHas("bow and arrow")
        {
            tags.insert(.bodyPosition)
        }

        // Rotations / Twists
        if nameHas("1/4") || nameHas("quarter") || nameHas("1/4 twist") {
            tags.insert(.twist(0.25))
        }
        if nameHas("1/2") || nameHas("half") || nameHas("1/2 twist") { tags.insert(.twist(0.5)) }
        // "Full" is tricky because "Full up" is a twist, "Full" tumbling is rotation. Context matters.
        if isStunt || isToss {
            if nameHas("full") || nameHas("360") { tags.insert(.twist(1.0)) }
            if nameHas("double") { tags.insert(.twist(2.0)) }
        } else if isTumbling {
            // Tumbling twists logic could be added here
        }

        return tags
    }
}
