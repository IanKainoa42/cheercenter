import Foundation

struct OfficialSkill: Identifiable {
    let id = UUID()
    let name: String
    let difficulty: String
    let isSequence: Bool
    let sequenceSkills: String?
    let category: String
    let level: Int
}

class OfficialSkillsData {
    static let shared = OfficialSkillsData()
    
    private init() {}
    
    func getAllSkills() -> [OfficialSkill] {
        var allSkills: [OfficialSkill] = []
        
        for level in 1...7 {
            allSkills.append(contentsOf: getSkillsForLevel(level))
        }
        
        return allSkills
    }
    
    func getSkillsForLevel(_ level: Int) -> [OfficialSkill] {
        switch level {
        case 1:
            return getLevel1Skills()
        case 2:
            return getLevel2Skills()
        case 3:
            return getLevel3Skills()
        case 4:
            return getLevel4Skills()
        case 5:
            return getLevel5Skills()
        case 6:
            return getLevel6Skills()
        case 7:
            return getLevel7Skills()
        default:
            return []
        }
    }
    
    private func getLevel1Skills() -> [OfficialSkill] {
        return [
            // STUNTS - RELEASE STYLE
            OfficialSkill(name: "Release style from ground level (switch up) to lib below prep level", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 1),
            OfficialSkill(name: "Tic toc below prep level (lib to lib)", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 1),
            OfficialSkill(name: "Release style from ground level (switch up) to body position below prep level", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 1),
            OfficialSkill(name: "Tic toc below prep level (lib to body position)", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 1),
            OfficialSkill(name: "Tic toc at prep level (lib to body position) with bracer", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 1),
            OfficialSkill(name: "Release style from waist level to prep level lib with bracer", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 1),
            OfficialSkill(name: "Release style from ground level (switch up) to prep level lib with bracer", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 1),
            OfficialSkill(name: "Release style from ground level (switch up) to prep level body position with bracer", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 1),
            OfficialSkill(name: "Tic toc below prep level (body position to body position)", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 1),
            OfficialSkill(name: "Tic toc at prep level (body position to body position) with bracer", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 1),
            OfficialSkill(name: "Release style from waist level to prep level body position with bracer", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 1),
            
            // STUNTS - TWISTING
            OfficialSkill(name: "1/4 twisting transition to below prep level", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 1),
            OfficialSkill(name: "1/4 twisting transition to ground level", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 1),
            OfficialSkill(name: "1/4 twisting transition from prep level", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 1),
            OfficialSkill(name: "1/4 twisting transition at prep level to prep stunt", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 1),
            OfficialSkill(name: "1/4 twisting transition from below prep to prep level lib with bracer", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 1),
            OfficialSkill(name: "1/4 twisting transition to prep stunt from below prep level", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 1),
            OfficialSkill(name: "1/4 twisting transition from below prep level to prep level body position with bracer", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 1),
            
            // STUNTS - COMBINATION/OTHER SKILLS
            OfficialSkill(name: "Back stand", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 1),
            OfficialSkill(name: "Prep level show & go", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 1),
            OfficialSkill(name: "Straddle sit", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 1),
            OfficialSkill(name: "Flat back", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 1),
            OfficialSkill(name: "Extended straddle sit", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 1),
            OfficialSkill(name: "Below prep level 1 leg stunt", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 1),
            OfficialSkill(name: "1/4 twisting tic toc at prep level (lib to lib) with bracer", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 1),
            OfficialSkill(name: "1/4 twisting tic toc below prep level (lib to body position)", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 1),
            OfficialSkill(name: "Transition from below prep level to prep level body position with bracer", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 1),
            OfficialSkill(name: "1/4 twisting tic toc at prep level (body position to body position) with bracer", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 1),
            OfficialSkill(name: "1/4 twisting release from ground level (switch up) to prep level lib with bracer", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 1),
            OfficialSkill(name: "1/4 twisting release from waist level to prep level lib with bracer", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 1),
            OfficialSkill(name: "1/4 twisting tic toc below prep level (body position to body position)", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 1),
            
            // STUNTS - DISMOUNT
            OfficialSkill(name: "Extended flat back", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Dismount", level: 1),
            OfficialSkill(name: "Prep level 1 leg stunt with bracer", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Dismount", level: 1),
            OfficialSkill(name: "Shoulder sit", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Dismount", level: 1),
            OfficialSkill(name: "Chair", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Dismount", level: 1),
            OfficialSkill(name: "Shoulder stand", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Dismount", level: 1),
            OfficialSkill(name: "Prone", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Dismount", level: 1),
            OfficialSkill(name: "Step down", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Dismount", level: 1),
            OfficialSkill(name: "Straight cradle from prep stunt", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Dismount", level: 1),
            
            // STANDING TUMBLING
            OfficialSkill(name: "FORWARD ROLL", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 1),
            OfficialSkill(name: "STRADDLE ROLL", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 1),
            OfficialSkill(name: "PUSHUP TO BACKBEND", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 1),
            OfficialSkill(name: "BACKWARD ROLL", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 1),
            OfficialSkill(name: "HANDSTAND", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 1),
            OfficialSkill(name: "BACKBEND KICK OVER", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 1),
            OfficialSkill(name: "STANDING BACKBEND", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 1),
            OfficialSkill(name: "FRONT LIMBER / BACK LIMBER", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 1),
            OfficialSkill(name: "BACK WALKOVER (BWO)", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 1),
            OfficialSkill(name: "BWO - BACKWARD ROLL - BWO", difficulty: "Advanced Level Appropriate", isSequence: true, sequenceSkills: "BWO + Backward Roll + BWO", category: "Standing Tumbling", level: 1),
            OfficialSkill(name: "BACK EXTENSION ROLL", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 1),
            OfficialSkill(name: "BWO SERIES", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 1),
            OfficialSkill(name: "BWO SWITCH LEG", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 1),
            OfficialSkill(name: "BACK EXTENSION ROLL - BWO/BWO SERIES", difficulty: "Elite Level Appropriate", isSequence: true, sequenceSkills: "Back Extension Roll + BWO/BWO Series", category: "Standing Tumbling", level: 1),
            OfficialSkill(name: "VALDEZ", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 1),
            
            // RUNNING TUMBLING
            OfficialSkill(name: "CARTWHEEL (CW)", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Running Tumbling", level: 1),
            OfficialSkill(name: "CARTWHEEL - BACKWARD ROLL", difficulty: "Level Appropriate", isSequence: true, sequenceSkills: "Cartwheel + Backward Roll", category: "Running Tumbling", level: 1),
            OfficialSkill(name: "HANDSTAND - FORWARD ROLL", difficulty: "Level Appropriate", isSequence: true, sequenceSkills: "Handstand + Forward Roll", category: "Running Tumbling", level: 1),
            OfficialSkill(name: "CARTWHEEL - BWO/BWO SWITCH LEG", difficulty: "Advanced Level Appropriate", isSequence: true, sequenceSkills: "Cartwheel + BWO/BWO Switch Leg", category: "Running Tumbling", level: 1),
            OfficialSkill(name: "ROUND OFF (RO)", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Running Tumbling", level: 1),
            OfficialSkill(name: "FRONT WALKOVER (FWO) / FWO SERIES", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Running Tumbling", level: 1),
            OfficialSkill(name: "HANDSTAND - FORWARD ROLL - CARTWHEEL", difficulty: "Advanced Level Appropriate", isSequence: true, sequenceSkills: "Handstand + Forward Roll + Cartwheel", category: "Running Tumbling", level: 1),
            OfficialSkill(name: "CARTWHEEL - BWO SERIES", difficulty: "Elite Level Appropriate", isSequence: true, sequenceSkills: "Cartwheel + BWO Series", category: "Running Tumbling", level: 1),
            OfficialSkill(name: "FWO - CARTWHEEL / ROUND OFF", difficulty: "Elite Level Appropriate", isSequence: true, sequenceSkills: "FWO + Cartwheel/Round Off", category: "Running Tumbling", level: 1),
            OfficialSkill(name: "FWO - CW - BWO/BWO SERIES", difficulty: "Elite Level Appropriate", isSequence: true, sequenceSkills: "FWO + Cartwheel + BWO/BWO Series", category: "Running Tumbling", level: 1),
            OfficialSkill(name: "FWO - CW - BWO SWITCH LEG", difficulty: "Elite Level Appropriate", isSequence: true, sequenceSkills: "FWO + Cartwheel + BWO Switch Leg", category: "Running Tumbling", level: 1),
            OfficialSkill(name: "HANDSTAND - FORWARD ROLL - CARTWHEEL BWO/BWO SERIES", difficulty: "Elite Level Appropriate", isSequence: true, sequenceSkills: "Handstand + Forward Roll + Cartwheel + BWO/BWO Series", category: "Running Tumbling", level: 1)
        ]
    }
    
    private func getLevel2Skills() -> [OfficialSkill] {
        return [
            // STUNTS - INVERSION STYLE
            OfficialSkill(name: "Inversion from ground level to below prep level", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Inversion Style", level: 2),
            OfficialSkill(name: "Inversion from ground level to prep level", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Inversion Style", level: 2),
            OfficialSkill(name: "Inversion from ground level to prep stunt", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Inversion Style", level: 2),
            OfficialSkill(name: "Inversion from ground level to prep level 1 leg stunt", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Inversion Style", level: 2),
            OfficialSkill(name: "Inversion from ground level to extension", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Inversion Style", level: 2),
            OfficialSkill(name: "Inversion from ground level to prep level body position", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Inversion Style", level: 2),
            
            // STUNTS - RELEASE STYLE
            OfficialSkill(name: "Tic toc at prep level (lib to lib)", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 2),
            OfficialSkill(name: "Tic toc at prep level (lib to body position)", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 2),
            OfficialSkill(name: "Release style from ground level (switch up) to prep level lib", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 2),
            OfficialSkill(name: "Release style from waist level to prep level lib", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 2),
            OfficialSkill(name: "Tic toc at prep level (body position to body position)", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 2),
            OfficialSkill(name: "Release style from ground level (switch up) to prep level body position", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 2),
            OfficialSkill(name: "Release style from waist level to prep level body position", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Release Style", level: 2),
            
            // STUNTS - TWISTING
            OfficialSkill(name: "1/2 twisting transition to below prep level", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 2),
            OfficialSkill(name: "1/2 twisting transition to prep level", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 2),
            OfficialSkill(name: "1/4 twisting transition to prep level 1 leg stunt", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 2),
            OfficialSkill(name: "1/4 twisting transition to extended stunt", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 2),
            OfficialSkill(name: "1/2 twisting transition at prep level to prep level body position", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 2),
            OfficialSkill(name: "1/2 twisting transition to prep level 1 leg stunt", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 2),
            OfficialSkill(name: "1/2 twisting transition to extension", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 2),
            OfficialSkill(name: "1/2 twisting transition to prep level body position", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Twisting", level: 2),
            
            // STUNTS - COMBINATION/OTHER SKILLS
            OfficialSkill(name: "Prep level 1 leg stunt", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 2),
            OfficialSkill(name: "Extension", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 2),
            OfficialSkill(name: "Barrel Roll", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 2),
            OfficialSkill(name: "Leap frog variations", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 2),
            OfficialSkill(name: "Walk in prep level press extension", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 2),
            OfficialSkill(name: "1/2 twisting transition to prone", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 2),
            OfficialSkill(name: "1/2 twisting tic toc to prep level 1 leg stunt", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 2),
            OfficialSkill(name: "1/2 twisting inversion from ground level to prep level 1 leg stunt", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 2),
            OfficialSkill(name: "1/2 twisting transition from extension to cradle position", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 2),
            OfficialSkill(name: "1/2 twisting inversion from ground level to extension", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 2),
            OfficialSkill(name: "1/2 twisting inversion from ground level to prep level body position", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 2),
            OfficialSkill(name: "1/2 twisting tic toc at prep level 1 leg stunt to body position", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Combination/Other", level: 2),
            
            // STUNTS - DISMOUNT
            OfficialSkill(name: "Straight cradle from prep level body position", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Dismount", level: 2),
            OfficialSkill(name: "Straight cradle from extension", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Dismount", level: 2),
            OfficialSkill(name: "1/4 twisting dismount from prep stunt or extension to cradle", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Stunts - Dismount", level: 2),
            
            // TOSSES
            OfficialSkill(name: "Straight ride toss", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Tosses", level: 2),
            
            // STANDING TUMBLING
            OfficialSkill(name: "BACK HANDSPRING (BHS)", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 2),
            OfficialSkill(name: "BHS STEP OUT", difficulty: "Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Standing Tumbling", level: 2),
            OfficialSkill(name: "BACK WALKOVER (BWO) - BHS", difficulty: "Advanced Level Appropriate", isSequence: true, sequenceSkills: "BWO + BHS", category: "Standing Tumbling", level: 2),
            OfficialSkill(name: "BWO - BHS STEP OUT", difficulty: "Advanced Level Appropriate", isSequence: true, sequenceSkills: "BWO + BHS Step Out", category: "Standing Tumbling", level: 2),
            OfficialSkill(name: "BHS STEP OUT - BWO", difficulty: "Advanced Level Appropriate", isSequence: true, sequenceSkills: "BHS Step Out + BWO", category: "Standing Tumbling", level: 2),
            OfficialSkill(name: "VALDEZ - BWO - BHS", difficulty: "Advanced Level Appropriate", isSequence: true, sequenceSkills: "Valdez + BWO + BHS", category: "Standing Tumbling", level: 2),
            OfficialSkill(name: "VALDEZ - BHS / BHS STEP OUT", difficulty: "Elite Level Appropriate", isSequence: true, sequenceSkills: "Valdez + BHS/BHS Step Out", category: "Standing Tumbling", level: 2),
            OfficialSkill(name: "BACK EXTENSION ROLL - BHS / BHS STEP OUT", difficulty: "Elite Level Appropriate", isSequence: true, sequenceSkills: "Back Extension Roll + BHS/BHS Step Out", category: "Standing Tumbling", level: 2),
            OfficialSkill(name: "BWO - BHS STEP OUT - BWO", difficulty: "Elite Level Appropriate", isSequence: true, sequenceSkills: "BWO + BHS Step Out + BWO", category: "Standing Tumbling", level: 2),
            OfficialSkill(name: "BWO SWITCH LEG - BHS", difficulty: "Elite Level Appropriate", isSequence: true, sequenceSkills: "BWO Switch Leg + BHS", category: "Standing Tumbling", level: 2),
            OfficialSkill(name: "BHS STEP OUT - BWO - BHS", difficulty: "Elite Level Appropriate", isSequence: true, sequenceSkills: "BHS Step Out + BWO + BHS", category: "Standing Tumbling", level: 2),
            
            // RUNNING TUMBLING
            OfficialSkill(name: "CARTWHEEL (CW) - BHS", difficulty: "Level Appropriate", isSequence: true, sequenceSkills: "Cartwheel + BHS", category: "Running Tumbling", level: 2),
            OfficialSkill(name: "ROUND OFF (RO) - BHS", difficulty: "Level Appropriate", isSequence: true, sequenceSkills: "Round Off + BHS", category: "Running Tumbling", level: 2),
            OfficialSkill(name: "RO - BHS STEP OUT", difficulty: "Advanced Level Appropriate", isSequence: true, sequenceSkills: "Round Off + BHS Step Out", category: "Running Tumbling", level: 2),
            OfficialSkill(name: "CW - BHS STEP OUT", difficulty: "Advanced Level Appropriate", isSequence: true, sequenceSkills: "Cartwheel + BHS Step Out", category: "Running Tumbling", level: 2),
            OfficialSkill(name: "FRONT HANDSPRING (FHS)", difficulty: "Advanced Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Running Tumbling", level: 2),
            OfficialSkill(name: "FRONT WALKOVER (FWO) - FHS", difficulty: "Advanced Level Appropriate", isSequence: true, sequenceSkills: "FWO + FHS", category: "Running Tumbling", level: 2),
            OfficialSkill(name: "FHS SERIES", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Running Tumbling", level: 2),
            OfficialSkill(name: "BOUNDER / FLYSPRING", difficulty: "Elite Level Appropriate", isSequence: false, sequenceSkills: nil, category: "Running Tumbling", level: 2),
            OfficialSkill(name: "CW - BHS SERIES", difficulty: "Elite Level Appropriate", isSequence: true, sequenceSkills: "Cartwheel + BHS Series", category: "Running Tumbling", level: 2),
            OfficialSkill(name: "RO - BHS SERIES", difficulty: "Elite Level Appropriate", isSequence: true, sequenceSkills: "Round Off + BHS Series", category: "Running Tumbling", level: 2),
            OfficialSkill(name: "FWO - RO - BHS / BHS SERIES", difficulty: "Elite Level Appropriate", isSequence: true, sequenceSkills: "FWO + Round Off + BHS/BHS Series", category: "Running Tumbling", level: 2),
            OfficialSkill(name: "CW - BHS STEP OUT - BWO - BHS / BHS SERIES", difficulty: "Elite Level Appropriate", isSequence: true, sequenceSkills: "Cartwheel + BHS Step Out + BWO + BHS/BHS Series", category: "Running Tumbling", level: 2)
        ]
    }
    
    // Placeholder methods for other levels - would contain all skills from the official documents
    private func getLevel3Skills() -> [OfficialSkill] {
        // Level 3 skills would go here - truncated for brevity
        return []
    }
    
    private func getLevel4Skills() -> [OfficialSkill] {
        // Level 4 skills would go here - truncated for brevity
        return []
    }
    
    private func getLevel5Skills() -> [OfficialSkill] {
        // Level 5 skills would go here - truncated for brevity
        return []
    }
    
    private func getLevel6Skills() -> [OfficialSkill] {
        // Level 6 skills would go here - truncated for brevity
        return []
    }
    
    private func getLevel7Skills() -> [OfficialSkill] {
        // Level 7 skills would go here - truncated for brevity
        return []
    }
}
