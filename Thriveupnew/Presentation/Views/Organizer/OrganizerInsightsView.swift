//
//  OrganizerInsightsView.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import SwiftUI

struct OrganizerInsightsView: View {
    // Reusing the OrganizerRegistrationsView as requested by the user
    // "All features that are in People section in organizer side I want them in insights"
    
    var body: some View {
        OrganizerRegistrationsView(title: "Insights", showStats: true)
    }
}

#Preview {
    OrganizerInsightsView()
        .environmentObject(AuthViewModel())
}
