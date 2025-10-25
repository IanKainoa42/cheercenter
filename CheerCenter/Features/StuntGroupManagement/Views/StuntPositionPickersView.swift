//
//  StuntPositionPickersView.swift
//  CheerCenter
//
//  Created during refactoring on 10/18/25.
//

import CoreData
import SwiftUI

/// Displays interactive pickers that assign athletes to stunt group positions.
struct StuntPositionPickersView: View {
    let athletes: [NSManagedObject]
    @Binding var assignment: NSManagedObject?
    
    var body: some View {
    
    
    
        Menu("Select an athlete", content: {
            Text("None").tag(nil as NSManagedObject?)
            ForEach(athletes, id: \.objectID) { athlete in
                Text(athlete.value(forKey: "name") as? String ?? "Unknown Athlete").tag(athlete)
            }
        })
    }
}
