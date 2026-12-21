//
//  LogVisitView.swift
//  VisitLists
//
//  Created by mahesh gaykar on 21/12/26.
//

import SwiftUI
import Combine

struct LogVisitView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var syncEngine: SyncEngine
    
    @State private var shopName: String = ""
    @State private var selectedOutcome: VisitOutcome = .orderPlaced
    @State private var note: String = ""
    
    private var isFormValid: Bool {
        !shopName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Shop Details")) {
                    TextField("Shop Name (e.g., Sharma General Store)", text: $shopName)
                        .disableAutocorrection(true)
                }
                
                Section(header: Text("Visit Outcome")) {
                    Picker("Outcome", selection: $selectedOutcome) {
                        ForEach(VisitOutcome.allCases) { outcome in
                            Text(outcome.rawValue).tag(outcome)
                        }
                    }
                    .pickerStyle(.menu)
                }
                
                Section(header: Text("Field Note"), footer: Text("Saved immediately on device. Syncs automatically when network is available.")) {
                    TextEditor(text: $note)
                        .frame(minHeight: 90)
                }
            }
            .navigationTitle("Log Visit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        syncEngine.addVisit(
                            shopName: shopName,
                            outcome: selectedOutcome,
                            note: note
                        )
                        dismiss()
                    }
                    .disabled(!isFormValid)
                }
            }
        }
        .navigationViewStyle(.stack)
    }
}
