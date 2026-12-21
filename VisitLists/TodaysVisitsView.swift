//
//  TodaysVisitsView.swift
//  VisitLists
//
//  Created by mahesh gaykar on 21/12/26.
//

import CoreData
import SwiftUI
import Combine

struct TodaysVisitsView: View {
    @EnvironmentObject private var syncEngine: SyncEngine
    
    @FetchRequest private var visits: FetchedResults<ShopVisit>
    @State private var showingLogSheet = false
    
    init() {
        let startOfDay = Calendar.current.startOfDay(for: Date())
        let endOfDay = Calendar.current.date(byAdding: .day, value: 1, to: startOfDay)!
        
        let predicate = NSPredicate(
            format: "timestamp >= %@ AND timestamp < %@",
            startOfDay as NSDate,
            endOfDay as NSDate
        )
        
        _visits = FetchRequest<ShopVisit>(
            entity: NSEntityDescription.entity(
                forEntityName: "ShopVisit",
                in: PersistenceController.shared.container.viewContext
            )!,
            sortDescriptors: [NSSortDescriptor(key: "timestamp", ascending: false)],
            predicate: predicate,
            animation: .default
        )
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                networkBanner
                
                if visits.isEmpty {
                    emptyStateView
                } else {
                    List {
                        ForEach(visits) { visit in
                            VisitRowView(visit: visit)
                        }
                    }
                    .listStyle(.insetGrouped)
                    .refreshable {
                        await syncEngine.syncAllPending()
                    }
                }
            }
            .navigationTitle("Today's Visits")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        Task { await syncEngine.syncAllPending() }
                    } label: {
                        Image(systemName: "arrow.triangle.2.circlepath")
                    }
                    .disabled(syncEngine.isSyncingQueue)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingLogSheet = true
                    } label: {
                        Label("Log Visit", systemImage: "plus.circle.fill")
                            .font(.headline)
                    }
                }
            }
            .sheet(isPresented: $showingLogSheet) {
                LogVisitView()
            }
        }
        .navigationViewStyle(.stack)
    }
    
    private var networkBanner: some View {
        HStack {
            Image(systemName: syncEngine.isOfflineSimulated ? "wifi.slash" : "antenna.radiowaves.left.and.right")
                .foregroundColor(syncEngine.isOfflineSimulated ? .red : .green)
            
            Text(syncEngine.isOfflineSimulated ? "Offline Mode (50% drop off)" : "Flaky Field Signal (50% drop)")
                .font(.caption)
                .fontWeight(.medium)
            
            Spacer()
            
            Toggle("Airplane Stub", isOn: $syncEngine.isOfflineSimulated)
                .labelsHidden()
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(Color(UIColor.secondarySystemBackground))
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 14) {
            Spacer()
            Image(systemName: "storefront")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
            Text("No Visits Logged Today")
                .font(.headline)
            Text("Tap + to log a shop visit. All entries save locally first and sync when signal returns.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Button("Log First Visit") {
                showingLogSheet = true
            }
            .buttonStyle(.borderedProminent)
            .padding(.top, 4)
            Spacer()
        }
    }
}

struct VisitRowView: View {
    @ObservedObject var visit: ShopVisit
    @EnvironmentObject private var syncEngine: SyncEngine
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(visit.shopName)
                    .font(.headline)
                Spacer()
                Text(visit.timestamp, style: .time)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Text(visit.outcome.rawValue)
                .font(.subheadline)
                .foregroundColor(.primary)
            
            if !visit.note.isEmpty {
                Text(visit.note)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }
            
            HStack {
                syncBadge
                Spacer()
                if visit.syncStatus == .failed {
                    Button("Retry Now") {
                        Task { await syncEngine.syncVisit(visit) }
                    }
                    .font(.caption2)
                    .buttonStyle(.bordered)
                }
            }
            .padding(.top, 2)
        }
        .padding(.vertical, 4)
    }
    
    @ViewBuilder
    private var syncBadge: some View {
        switch visit.syncStatus {
        case .synced:
            Label("Synced", systemImage: "checkmark.circle.fill")
                .font(.caption2)
                .foregroundColor(.green)
        case .syncing:
            HStack(spacing: 4) {
                ProgressView()
                    .scaleEffect(0.65)
                Text("Syncing...")
                    .font(.caption2)
                    .foregroundColor(.blue)
            }
        case .pending:
            Label("Saved Locally • Pending Sync", systemImage: "clock.fill")
                .font(.caption2)
                .foregroundColor(.orange)
        case .failed:
            Label("Sync Failed (Attempt \(visit.retryCount)) • Auto-retrying", systemImage: "exclamationmark.triangle.fill")
                .font(.caption2)
                .foregroundColor(.red)
        }
    }
}
