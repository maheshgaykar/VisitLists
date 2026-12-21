//
//  VisitListsApp.swift
//  VisitLists
//
//  Created by mahesh gaykar on 21/12/26.
//

import SwiftUI
import CoreData
import Combine

@main
struct VisitListsApp: App {
    @Environment(\.scenePhase) private var scenePhase
    private let persistenceController = PersistenceController.shared
    @StateObject private var syncEngine: SyncEngine
    
    init() {
        let context = PersistenceController.shared.container.viewContext
        _syncEngine = StateObject(wrappedValue: SyncEngine(context: context))
    }
    
    var body: some Scene {
        WindowGroup {
            TodaysVisitsView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
                .environmentObject(syncEngine)
                .task {
                    await syncEngine.syncAllPending()
                }
                .onChange(of: scenePhase) { newPhase in
                    if newPhase == .active {
                        Task {
                            await syncEngine.syncAllPending()
                        }
                    }
                }
        }
    }
}
