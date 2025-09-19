//
//  CheerCenterApp.swift
//  CheerCenter
//
//  Created by Ian Richardson on 9/5/25.
//

import SwiftUI
import CoreData

@main
struct CheerCenterApp: App {
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
                .onAppear {
                    print("🚀 App UI appeared at: \(Date())")
                }
        }
    }
}
