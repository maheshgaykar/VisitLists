//
//  VisitListsApp.swift
//  VisitLists
//
//  Created by mahesh gaykar on 21/12/26.
//

import SwiftUI
import CoreData

@main
struct VisitListsApp: App {
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
