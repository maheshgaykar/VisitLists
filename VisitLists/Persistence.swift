//
//  Persistence.swift
//  VisitLists
//
//  Created by mahesh gaykar on 21/12/26.
//

import CoreData
import Foundation

enum VisitOutcome: String, CaseIterable, Identifiable {
    case orderPlaced = "Order Placed"
    case followUpNeeded = "Follow-Up Needed"
    case ownerUnavailable = "Owner Unavailable"
    case notInterested = "Not Interested"
    
    var id: String { rawValue }
}

enum SyncStatus: String {
    case pending = "Pending"
    case syncing = "Syncing..."
    case synced = "Synced"
    case failed = "Failed"
}

@objc(ShopVisit)
public class ShopVisit: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var shopName: String
    @NSManaged public var outcomeRaw: String
    @NSManaged public var note: String
    @NSManaged public var timestamp: Date
    @NSManaged public var syncStatusRaw: String
    @NSManaged public var retryCount: Int16
    
    var outcome: VisitOutcome {
        get { VisitOutcome(rawValue: outcomeRaw) ?? .followUpNeeded }
        set { outcomeRaw = newValue.rawValue }
    }
    
    var syncStatus: SyncStatus {
        get { SyncStatus(rawValue: syncStatusRaw) ?? .pending }
        set { syncStatusRaw = newValue.rawValue }
    }
}

final class PersistenceController {
    static let shared = PersistenceController()
    let container: NSPersistentContainer
    
    init(inMemory: Bool = false) {
        let model = Self.createManagedObjectModel()
        container = NSPersistentContainer(name: "FieldVisitsModel", managedObjectModel: model)
        
        if inMemory {
            container.persistentStoreDescriptions.first?.url = URL(fileURLWithPath: "/dev/null")
        }
        
        container.loadPersistentStores { _, error in
            if let error = error as NSError? {
                fatalError("Core Data failed to load: \(error), \(error.userInfo)")
            }
        }
        
        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }
    
    private static func createManagedObjectModel() -> NSManagedObjectModel {
        let model = NSManagedObjectModel()
        
        let entity = NSEntityDescription()
        entity.name = "ShopVisit"
        entity.managedObjectClassName = NSStringFromClass(ShopVisit.self)
        
        let idAttr = NSAttributeDescription()
        idAttr.name = "id"
        idAttr.attributeType = .UUIDAttributeType
        idAttr.isOptional = false
        
        let shopNameAttr = NSAttributeDescription()
        shopNameAttr.name = "shopName"
        shopNameAttr.attributeType = .stringAttributeType
        shopNameAttr.isOptional = false
        
        let outcomeAttr = NSAttributeDescription()
        outcomeAttr.name = "outcomeRaw"
        outcomeAttr.attributeType = .stringAttributeType
        outcomeAttr.isOptional = false
        
        let noteAttr = NSAttributeDescription()
        noteAttr.name = "note"
        noteAttr.attributeType = .stringAttributeType
        noteAttr.isOptional = false
        
        let timestampAttr = NSAttributeDescription()
        timestampAttr.name = "timestamp"
        timestampAttr.attributeType = .dateAttributeType
        timestampAttr.isOptional = false
        
        let syncStatusAttr = NSAttributeDescription()
        syncStatusAttr.name = "syncStatusRaw"
        syncStatusAttr.attributeType = .stringAttributeType
        syncStatusAttr.isOptional = false
        
        let retryCountAttr = NSAttributeDescription()
        retryCountAttr.name = "retryCount"
        retryCountAttr.attributeType = .integer16AttributeType
        retryCountAttr.defaultValue = 0
        retryCountAttr.isOptional = false
        
        entity.properties = [
            idAttr, shopNameAttr, outcomeAttr, noteAttr,
            timestampAttr, syncStatusAttr, retryCountAttr
        ]
        model.entities = [entity]
        return model
    }
}
