//
//  SyncEngine.swift
//  VisitLists
//
//  Created by mahesh gaykar on 21/12/26.
//

import CoreData
import Foundation
import Combine

enum NetworkError: LocalizedError {
    case offlineOrDroppedPacket
    
    var errorDescription: String? {
        "Signal dropped. Will retry automatically."
    }
}

/// Local stub simulating a flaky field network
actor FakeVisitAPI {
    var simulateOffline: Bool = false
    var failureRate: Double = 0.5 // 50% drop rate when online
    
    func setOffline(_ offline: Bool) {
        simulateOffline = offline
    }
    
    func uploadVisit(id: UUID, shopName: String, outcome: String, note: String, timestamp: Date) async throws {
        // Simulate network latency
        try await Task.sleep(nanoseconds: 700_000_000)
        
        if simulateOffline || Double.random(in: 0...1) < failureRate {
            throw NetworkError.offlineOrDroppedPacket
        }
    }
}

@MainActor
final class SyncEngine: ObservableObject {
    @Published var isOfflineSimulated: Bool = false {
        didSet {
            Task {
                await api.setOffline(isOfflineSimulated)
                if !isOfflineSimulated {
                    await syncAllPending()
                }
            }
        }
    }
    @Published var isSyncingQueue: Bool = false
    
    private let context: NSManagedObjectContext
    private let api = FakeVisitAPI()
    private var retryTask: Task<Void, Never>?
    
    init(context: NSManagedObjectContext) {
        self.context = context
        startBackgroundRetryLoop()
    }
    
    deinit {
        retryTask?.cancel()
    }
    
    func addVisit(shopName: String, outcome: VisitOutcome, note: String) {
        let visit = ShopVisit(context: context)
        visit.id = UUID()
        visit.shopName = shopName.trimmingCharacters(in: .whitespacesAndNewlines)
        visit.outcome = outcome
        visit.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        visit.timestamp = Date()
        visit.syncStatus = .pending
        visit.retryCount = 0
        
        saveContext()
        
        Task {
            await syncVisit(visit)
        }
    }
    
    func syncAllPending() async {
        let request = NSFetchRequest<ShopVisit>(entityName: "ShopVisit")
        request.predicate = NSPredicate(
            format: "syncStatusRaw == %@ OR syncStatusRaw == %@",
            SyncStatus.pending.rawValue,
            SyncStatus.failed.rawValue
        )
        request.sortDescriptors = [NSSortDescriptor(key: "timestamp", ascending: true)]
        
        guard let unsynced = try? context.fetch(request), !unsynced.isEmpty else { return }
        
        isSyncingQueue = true
        for visit in unsynced {
            await syncVisit(visit)
        }
        isSyncingQueue = false
    }
    
    func syncVisit(_ visit: ShopVisit) async {
        guard visit.syncStatus != .synced && visit.syncStatus != .syncing else { return }
        
        visit.syncStatus = .syncing
        saveContext()
        
        do {
            try await api.uploadVisit(
                id: visit.id,
                shopName: visit.shopName,
                outcome: visit.outcomeRaw,
                note: visit.note,
                timestamp: visit.timestamp
            )
            visit.syncStatus = .synced
            saveContext()
        } catch {
            visit.syncStatus = .failed
            visit.retryCount += 1
            saveContext()
        }
    }
    
    /// Periodically retries failed/pending items every 8 seconds
    private func startBackgroundRetryLoop() {
        retryTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 8_000_000_000)
                await syncAllPending()
            }
        }
    }
    
    private func saveContext() {
        guard context.hasChanges else { return }
        try? context.save()
    }
}
