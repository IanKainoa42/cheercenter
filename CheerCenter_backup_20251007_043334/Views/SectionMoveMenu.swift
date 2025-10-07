import SwiftUI

struct SectionMoveMenu: View {
    let skill: Skill
    let availableSections: [Int16]
    let onMove: (Skill, Int16) -> Void
    
    var body: some View {
        Menu("Move to Section") {
            ForEach(availableSections, id: \.self) { sectionNumber in
                if sectionNumber != skill.sectionOrder {
                    Button("Section \(sectionNumber)") {
                        onMove(skill, sectionNumber)
                    }
                }
            }
        }
    }
}
